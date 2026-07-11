make_sparse_matrix <- function(data, formula) {
  Matrix::sparse.model.matrix(formula, data = data)
}

align_sparse_matrix <- function(x, target_columns) {
  missing_columns <- setdiff(target_columns, colnames(x))
  if (length(missing_columns)) {
    zero <- Matrix::Matrix(
      0,
      nrow = nrow(x),
      ncol = length(missing_columns),
      sparse = TRUE,
      dimnames = list(NULL, missing_columns)
    )
    x <- cbind(x, zero)
  }
  x[, target_columns, drop = FALSE]
}

apply_factor_blueprint <- function(data, training_data) {
  shared <- intersect(names(data), names(training_data))
  for (column in shared) {
    if (is.factor(training_data[[column]])) {
      observed <- unique(as.character(data[[column]]))
      data[[column]] <- factor(
        as.character(data[[column]]),
        levels = union(levels(training_data[[column]]), observed),
        ordered = is.ordered(training_data[[column]])
      )
    }
  }
  data
}

fit_glmnet_matrix <- function(x, y, spec, standardize = TRUE) {
  glmnet::glmnet(
    x = x,
    y = y,
    family = "gaussian",
    alpha = spec$alpha,
    lambda = spec$lambda,
    standardize = standardize
  )
}

coefficient_table <- function(fit, lambda) {
  matrix <- as.matrix(stats::coef(fit, s = lambda))
  tibble::tibble(
    term = rownames(matrix),
    estimate = as.numeric(matrix[, 1])
  )
}

#' Fit a modular marketing mix model
#'
#' Fits a regularized Gaussian model and evaluates it with rolling-origin
#' splits. The final object stores the exact model-matrix columns used for
#' training, which protects predictions from factor-level and column-order
#' drift.
#'
#' @param data A data frame satisfying `spec`.
#' @param spec A [mmm_spec()] object.
#' @param min_train Minimum number of periods in the first training window.
#' @param assess Number of future periods per assessment window.
#' @param skip Number of periods between successive training endpoints.
#' @param folds Optional folds from [rolling_origin_folds()]. Use `FALSE` to fit
#'   without cross-validation.
#' @param standardize Passed to [glmnet::glmnet()].
#'
#' @return A `modular_mmm` object.
#' @export
#'
#' @examples
#' data <- simulate_mmm_data(n_units = 8, n_weeks = 48)
#' spec <- mmm_spec(
#'   outcome = "outcome", date = "week", id = "unit_id",
#'   channels = list(
#'     mmm_channel("channel_a", adstock = 0.4, saturation = "log1p"),
#'     mmm_channel("channel_b", adstock = 0.2)
#'   ),
#'   controls = "market_index"
#' )
#' fit <- fit_mmm(data, spec, min_train = 28, assess = 4, skip = 8)
fit_mmm <- function(data, spec, min_train = 32L, assess = 4L, skip = 4L,
                    folds = NULL, standardize = TRUE) {
  validation <- assert_valid_mmm_data(data, spec)
  prepared <- prepare_mmm_data_internal(data, spec, require_outcome = TRUE)
  resolved_spec <- attr(prepared, "mmm_spec")
  formula <- build_model_formula(resolved_spec)

  if (is.null(folds)) {
    folds <- rolling_origin_folds(
      prepared,
      date = resolved_spec$date,
      min_train = min_train,
      assess = assess,
      skip = skip
    )
  }
  if (!identical(folds, FALSE) && !inherits(folds, "modular_mmm_folds")) {
    mmm_abort("`folds` must be `FALSE` or the output of `rolling_origin_folds()`.")
  }

  cv_predictions <- list()
  cv_coefficients <- list()
  cv_metrics <- list()
  if (!identical(folds, FALSE)) {
    for (i in seq_along(folds)) {
      fold <- folds[[i]]
      train <- prepared[fold$train, , drop = FALSE]
      test <- prepared[fold$test, , drop = FALSE]
      x_train <- make_sparse_matrix(train, formula)
      x_test <- align_sparse_matrix(
        make_sparse_matrix(test, formula),
        colnames(x_train)
      )
      fold_fit <- fit_glmnet_matrix(
        x_train,
        train[[resolved_spec$outcome]],
        resolved_spec,
        standardize = standardize
      )
      prediction <- as.numeric(stats::predict(
        fold_fit,
        newx = x_test,
        s = resolved_spec$lambda
      ))
      metrics <- model_metrics(test[[resolved_spec$outcome]], prediction)
      metrics$fold <- fold$fold
      metrics$train_start <- fold$train_start
      metrics$train_end <- fold$train_end
      metrics$test_start <- fold$test_start
      metrics$test_end <- fold$test_end
      cv_metrics[[i]] <- metrics

      fold_id <- fold$fold
      test_rows <- fold$test
      prediction_frame <- tibble::tibble(
        fold = fold_id,
        row = test_rows,
        actual = test[[resolved_spec$outcome]],
        predicted = prediction
      )
      prediction_frame[[resolved_spec$date]] <- test[[resolved_spec$date]]
      if (!is.null(resolved_spec$id)) {
        prediction_frame[[resolved_spec$id]] <- test[[resolved_spec$id]]
      }
      cv_predictions[[i]] <- prediction_frame
      fold_coef <- coefficient_table(fold_fit, resolved_spec$lambda)
      fold_coef$fold <- fold$fold
      cv_coefficients[[i]] <- fold_coef
    }
  }

  x <- make_sparse_matrix(prepared, formula)
  final_fit <- fit_glmnet_matrix(
    x,
    prepared[[resolved_spec$outcome]],
    resolved_spec,
    standardize = standardize
  )
  fitted_values <- as.numeric(stats::predict(
    final_fit,
    newx = x,
    s = resolved_spec$lambda
  ))
  coefficients <- coefficient_table(final_fit, resolved_spec$lambda)

  structure(
    list(
      model = final_fit,
      spec = resolved_spec,
      formula = formula,
      matrix_columns = colnames(x),
      prepared_data = prepared,
      training_matrix = x,
      fitted = fitted_values,
      residuals = prepared[[resolved_spec$outcome]] - fitted_values,
      coefficients = coefficients,
      training_metrics = model_metrics(
        prepared[[resolved_spec$outcome]], fitted_values
      ),
      folds = folds,
      cv_metrics = dplyr::bind_rows(cv_metrics),
      cv_predictions = dplyr::bind_rows(cv_predictions),
      fold_coefficients = dplyr::bind_rows(cv_coefficients),
      validation = validation,
      standardize = standardize
    ),
    class = "modular_mmm"
  )
}

#' @export
print.modular_mmm <- function(x, ...) {
  periods <- length(unique(x$prepared_data[[x$spec$date]]))
  cli::cli_h2("modular marketing mix model")
  cli::cli_dl(c(
    "Rows" = format(nrow(x$prepared_data), big.mark = ","),
    "Periods" = periods,
    "Channels" = paste(channel_names(x$spec), collapse = ", "),
    "Penalty" = paste0("lambda=", x$spec$lambda, ", alpha=", x$spec$alpha),
    "Validation folds" = if (identical(x$folds, FALSE)) 0 else length(x$folds)
  ))
  invisible(x)
}

#' Summarize a modular MMM fit
#'
#' @param object A `modular_mmm` object.
#' @param ... Unused.
#'
#' @return A `summary.modular_mmm` object.
#' @export
summary.modular_mmm <- function(object, ...) {
  cv_overall <- if (nrow(object$cv_predictions)) {
    model_metrics(object$cv_predictions$actual, object$cv_predictions$predicted)
  } else {
    tibble::tibble(
      rmse = NA_real_, mae = NA_real_, r2 = NA_real_,
      nrmse_mean = NA_real_, n = 0L
    )
  }
  structure(
    list(
      rows = nrow(object$prepared_data),
      periods = length(unique(object$prepared_data[[object$spec$date]])),
      channels = channel_names(object$spec),
      training = object$training_metrics,
      validation = cv_overall,
      stability = channel_stability(object)
    ),
    class = "summary.modular_mmm"
  )
}

#' @export
print.summary.modular_mmm <- function(x, ...) {
  cli::cli_h2("modular MMM summary")
  cli::cli_text("{x$rows} rows across {x$periods} periods")
  metrics <- dplyr::bind_rows(
    dplyr::mutate(x$training, sample = "training", .before = 1),
    dplyr::mutate(x$validation, sample = "rolling validation", .before = 1)
  )
  print(metrics, n = Inf)
  invisible(x)
}

#' Predict from a modular MMM fit
#'
#' @param object A `modular_mmm` object.
#' @param newdata Optional data frame. Include enough prior periods for
#'   carryover features to be meaningful.
#' @param type `"response"` for fitted outcome or `"channel_contributions"`
#'   for row-level channel terms.
#' @param ... Unused.
#'
#' @return A numeric vector or contribution tibble.
#' @export
predict.modular_mmm <- function(object, newdata = NULL,
                                type = c("response", "channel_contributions"),
                                ...) {
  type <- match.arg(type)
  if (is.null(newdata)) {
    prepared <- object$prepared_data
    x <- object$training_matrix
  } else {
    prepared <- prepare_mmm_data_internal(
      newdata,
      object$spec,
      require_outcome = FALSE
    )
    prepared <- apply_factor_blueprint(prepared, object$prepared_data)
    x <- align_sparse_matrix(
      make_sparse_matrix(prepared, object$formula),
      object$matrix_columns
    )
  }
  prediction <- as.numeric(stats::predict(
    object$model,
    newx = x,
    s = object$spec$lambda
  ))
  if (type == "response") {
    return(prediction)
  }
  estimates <- stats::setNames(
    object$coefficients$estimate,
    object$coefficients$term
  )
  out <- tibble::tibble(.prediction = prediction)
  if (!is.null(object$spec$id)) out[[object$spec$id]] <- prepared[[object$spec$id]]
  out[[object$spec$date]] <- prepared[[object$spec$date]]
  for (channel in object$spec$channels) {
    term <- channel_term(channel)
    coefficient <- estimates[[term]] %||% 0
    out[[channel$name]] <- as.numeric(x[, term, drop = FALSE]) * coefficient
  }
  out
}

#' @export
coef.modular_mmm <- function(object, ...) {
  object$coefficients
}

#' @export
fitted.modular_mmm <- function(object, ...) {
  object$fitted
}

#' @export
residuals.modular_mmm <- function(object, ...) {
  object$residuals
}

#' Collect training and validation metrics
#'
#' @param object A `modular_mmm` object.
#'
#' @return A two-row tibble.
#' @export
collect_metrics <- function(object) {
  if (!inherits(object, "modular_mmm")) mmm_abort("`object` must be a modular MMM fit.")
  validation <- if (nrow(object$cv_predictions)) {
    model_metrics(object$cv_predictions$actual, object$cv_predictions$predicted)
  } else {
    tibble::tibble(
      rmse = NA_real_, mae = NA_real_, r2 = NA_real_,
      nrmse_mean = NA_real_, n = 0L
    )
  }
  dplyr::bind_rows(
    dplyr::mutate(object$training_metrics, sample = "training", .before = 1),
    dplyr::mutate(validation, sample = "rolling_validation", .before = 1)
  )
}

#' Compare alternative model specifications
#'
#' @param data Shared input data.
#' @param specs Named list of [mmm_spec()] objects.
#' @param ... Arguments forwarded to [fit_mmm()].
#'
#' @return An `mmm_spec_comparison` containing `ranking` and `fits`.
#' @export
compare_mmm_specs <- function(data, specs, ...) {
  if (inherits(specs, "mmm_spec")) specs <- list(model_1 = specs)
  if (!is.list(specs) || !length(specs) ||
      any(!vapply(specs, inherits, logical(1), "mmm_spec"))) {
    mmm_abort("`specs` must be a non-empty list of MMM specifications.")
  }
  if (is.null(names(specs)) || any(!nzchar(names(specs)))) {
    names(specs) <- paste0("model_", seq_along(specs))
  }
  fits <- lapply(specs, function(spec) fit_mmm(data, spec, ...))
  ranking <- dplyr::bind_rows(lapply(names(fits), function(name) {
    metrics <- collect_metrics(fits[[name]])
    row <- metrics[metrics$sample == "rolling_validation", , drop = FALSE]
    row$model <- name
    row
  }))
  ranking <- ranking[order(ranking$rmse, ranking$mae),
                     c("model", "rmse", "mae", "r2", "nrmse_mean", "n")]
  rownames(ranking) <- NULL
  structure(list(ranking = ranking, fits = fits), class = "mmm_spec_comparison")
}

#' @export
print.mmm_spec_comparison <- function(x, ...) {
  cli::cli_h2("MMM specification comparison")
  print(x$ranking, n = Inf)
  invisible(x)
}
