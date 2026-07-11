#' Decompose fitted values into model-matrix contributions
#'
#' The decomposition is an exact linear identity: intercept plus every model
#' matrix cell multiplied by its fitted coefficient equals the prediction.
#' This is useful for auditability, but the terms remain model-based
#' associations rather than causal effects.
#'
#' @param object A `modular_mmm` object.
#' @param newdata Optional new data.
#'
#' @return A wide tibble containing identifiers, `.prediction`, `.intercept`,
#'   and one contribution column per model-matrix column.
#' @export
decompose_mmm <- function(object, newdata = NULL) {
  if (!inherits(object, "modular_mmm")) mmm_abort("`object` must be a modular MMM fit.")
  if (is.null(newdata)) {
    prepared <- object$prepared_data
    x <- object$training_matrix
  } else {
    prepared <- prepare_mmm_data_internal(newdata, object$spec, require_outcome = FALSE)
    prepared <- apply_factor_blueprint(prepared, object$prepared_data)
    x <- align_sparse_matrix(
      make_sparse_matrix(prepared, object$formula), object$matrix_columns
    )
  }
  estimates <- stats::setNames(object$coefficients$estimate, object$coefficients$term)
  beta <- estimates[object$matrix_columns]
  beta[is.na(beta)] <- 0
  contribution_matrix <- sweep(as.matrix(x), 2, beta, `*`)
  out <- tibble::as_tibble(contribution_matrix, .name_repair = "minimal")
  intercept <- estimates["(Intercept)"]
  if (!length(intercept) || is.na(intercept)) intercept <- 0
  out <- dplyr::mutate(
    out,
    .intercept = as.numeric(intercept),
    .prediction = .data$.intercept + rowSums(contribution_matrix),
    .before = 1
  )
  out[[object$spec$date]] <- prepared[[object$spec$date]]
  if (!is.null(object$spec$id)) out[[object$spec$id]] <- prepared[[object$spec$id]]
  out
}

#' Aggregate contribution by model term
#'
#' @param object A `modular_mmm` object.
#'
#' @return A tibble with term, estimate, total contribution, and a broad term
#'   role.
#' @export
term_contributions <- function(object) {
  decomposition <- decompose_mmm(object)
  totals <- colSums(as.data.frame(decomposition[, object$matrix_columns, drop = FALSE]))
  estimates <- stats::setNames(object$coefficients$estimate, object$coefficients$term)
  channel_map <- stats::setNames(channel_names(object$spec), channel_terms(object$spec))
  tibble::tibble(
    term = object$matrix_columns,
    estimate = as.numeric(estimates[object$matrix_columns]),
    contribution = as.numeric(totals),
    role = dplyr::case_when(
      object$matrix_columns %in% names(channel_map) ~ "channel",
      grepl(":", object$matrix_columns, fixed = TRUE) ~ "interaction",
      grepl("^mmm_id", object$matrix_columns) ~ "unit_effect",
      grepl("^mmm_month", object$matrix_columns) ~ "seasonality",
      object$matrix_columns == "mmm_trend" ~ "trend",
      TRUE ~ "control"
    ),
    channel = unname(channel_map[object$matrix_columns])
  )
}

#' Channel contribution summary
#'
#' @param object A `modular_mmm` object.
#' @param newdata Optional new data.
#' @param by Optional grouping columns in the prepared data.
#'
#' @return A tibble with signed and positive-only contribution shares. Explicit
#'   interaction terms remain available through [term_contributions()] and are
#'   not arbitrarily split between channels.
#' @export
channel_contributions <- function(object, newdata = NULL, by = NULL) {
  if (!inherits(object, "modular_mmm")) mmm_abort("`object` must be a modular MMM fit.")
  rows <- stats::predict(object, newdata = newdata, type = "channel_contributions")
  names_to_keep <- c(object$spec$id, object$spec$date, channel_names(object$spec))
  names_to_keep <- names_to_keep[!is.null(names_to_keep)]
  rows <- rows[, intersect(names_to_keep, names(rows)), drop = FALSE]
  if (!is.null(by)) {
    if (!is.character(by) || any(!by %in% names(rows))) {
      mmm_abort("`by` must name identifier/date columns available in the contribution rows.")
    }
  } else {
    by <- character()
  }
  long <- tidyr::pivot_longer(
    rows,
    cols = dplyr::all_of(channel_names(object$spec)),
    names_to = "channel",
    values_to = "contribution"
  )
  if (length(by)) {
    summary <- long |>
      dplyr::group_by(dplyr::across(dplyr::all_of(c(by, "channel")))) |>
      dplyr::summarise(contribution = sum(.data$contribution), .groups = "drop_last") |>
      dplyr::mutate(
        share_of_net = safe_divide(.data$contribution, sum(.data$contribution)),
        positive_contribution = pmax(.data$contribution, 0),
        share_of_positive = safe_divide(
          .data$positive_contribution,
          sum(.data$positive_contribution)
        )
      ) |>
      dplyr::ungroup()
  } else {
    summary <- long |>
      dplyr::group_by(.data$channel) |>
      dplyr::summarise(contribution = sum(.data$contribution), .groups = "drop") |>
      dplyr::mutate(
        share_of_net = safe_divide(.data$contribution, sum(.data$contribution)),
        positive_contribution = pmax(.data$contribution, 0),
        share_of_positive = safe_divide(
          .data$positive_contribution,
          sum(.data$positive_contribution)
        )
      )
  }
  summary
}

#' Channel coefficient stability across rolling folds
#'
#' @param object A `modular_mmm` object.
#'
#' @return A tibble with final and fold-average coefficients, variability, and
#'   sign consistency.
#' @export
channel_stability <- function(object) {
  if (!inherits(object, "modular_mmm")) mmm_abort("`object` must be a modular MMM fit.")
  final <- stats::setNames(object$coefficients$estimate, object$coefficients$term)
  rows <- lapply(object$spec$channels, function(channel) {
    term <- channel_term(channel)
    values <- object$fold_coefficients$estimate[object$fold_coefficients$term == term]
    values <- values[is.finite(values)]
    mean_value <- if (length(values)) mean(values) else NA_real_
    positive_rate <- if (length(values)) mean(values > 0) else NA_real_
    negative_rate <- if (length(values)) mean(values < 0) else NA_real_
    tibble::tibble(
      channel = channel$name,
      final_estimate = as.numeric(final[term]),
      fold_mean = mean_value,
      fold_sd = if (length(values) > 1L) stats::sd(values) else NA_real_,
      coefficient_cv = if (length(values) > 1L && abs(mean_value) > 1e-12) {
        stats::sd(values) / abs(mean_value)
      } else {
        NA_real_
      },
      sign_consistency = if (length(values)) max(positive_rate, negative_rate) else NA_real_,
      folds = length(values)
    )
  })
  dplyr::bind_rows(rows)
}
