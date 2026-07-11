#' Rolling-origin time folds
#'
#' Creates cumulative training windows followed strictly by future assessment
#' windows. Rows sharing a period always stay in the same side of a split.
#'
#' @param data A data frame.
#' @param date Date or ordered period column.
#' @param min_train Minimum number of distinct periods in the first training
#'   window.
#' @param assess Number of periods in each assessment window.
#' @param skip Number of periods between successive training endpoints.
#'
#' @return A list of fold objects with row indices and date boundaries, classed
#'   as `modular_mmm_folds`.
#' @export
#'
#' @examples
#' data <- simulate_mmm_data(n_units = 3, n_weeks = 24)
#' folds <- rolling_origin_folds(data, "week", min_train = 12, assess = 4, skip = 4)
#' folds[[1]]$train_end < folds[[1]]$test_start
rolling_origin_folds <- function(data, date, min_train = 32L,
                                 assess = 4L, skip = 4L) {
  if (!is.data.frame(data)) mmm_abort("`data` must be a data frame.")
  assert_scalar_string(date, "date")
  if (!date %in% names(data)) mmm_abort("Date column `", date, "` is missing.")
  assert_scalar_number(min_train, "min_train", 2, Inf)
  assert_scalar_number(assess, "assess", 1, Inf)
  assert_scalar_number(skip, "skip", 1, Inf)
  min_train <- as.integer(min_train)
  assess <- as.integer(assess)
  skip <- as.integer(skip)
  dates <- parse_mmm_date(data[[date]])
  if (all(is.na(dates))) {
    dates <- data[[date]]
  } else if (anyNA(dates)) {
    mmm_abort("Date column contains unparseable values.")
  }
  periods <- sort(unique(dates))
  if (length(periods) < min_train + assess) {
    mmm_abort(
      "Need at least ", min_train + assess, " periods for rolling validation; found ",
      length(periods), "."
    )
  }
  endpoints <- seq.int(min_train, length(periods) - assess, by = skip)
  folds <- lapply(seq_along(endpoints), function(i) {
    endpoint <- endpoints[[i]]
    train_periods <- periods[seq_len(endpoint)]
    test_periods <- periods[seq.int(endpoint + 1L, endpoint + assess)]
    list(
      fold = i,
      train = which(dates %in% train_periods),
      test = which(dates %in% test_periods),
      train_start = min(train_periods),
      train_end = max(train_periods),
      test_start = min(test_periods),
      test_end = max(test_periods)
    )
  })
  class(folds) <- c("modular_mmm_folds", "list")
  attr(folds, "date") <- date
  attr(folds, "periods") <- periods
  folds
}

#' @export
print.modular_mmm_folds <- function(x, ...) {
  cli::cli_text("<modular_mmm_folds> {length(x)} rolling-origin split{?s}")
  if (length(x)) {
    cli::cli_text(
      "First: {x[[1]]$train_start} to {x[[1]]$train_end}; assess through {x[[1]]$test_end}"
    )
  }
  invisible(x)
}

#' Regression metrics
#'
#' @param actual Observed numeric outcome.
#' @param predicted Predicted numeric outcome.
#'
#' @return A one-row tibble containing RMSE, MAE, R-squared, mean-normalized
#'   RMSE, and the number of complete pairs.
#' @export
#'
#' @examples
#' model_metrics(c(1, 2, 3), c(1.1, 1.9, 3.2))
model_metrics <- function(actual, predicted) {
  actual <- as.numeric(actual)
  predicted <- as.numeric(predicted)
  keep <- is.finite(actual) & is.finite(predicted)
  actual <- actual[keep]
  predicted <- predicted[keep]
  if (!length(actual)) mmm_abort("No finite actual/predicted pairs are available.")
  residual <- actual - predicted
  sse <- sum(residual^2)
  sst <- sum((actual - mean(actual))^2)
  rmse <- sqrt(mean(residual^2))
  tibble::tibble(
    rmse = rmse,
    mae = mean(abs(residual)),
    r2 = if (sst > 0) 1 - sse / sst else NA_real_,
    nrmse_mean = safe_divide(rmse, mean(abs(actual))),
    n = length(actual)
  )
}
