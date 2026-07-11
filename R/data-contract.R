parse_mmm_date <- function(x) {
  if (inherits(x, "Date")) {
    return(x)
  }
  if (inherits(x, c("POSIXct", "POSIXlt"))) {
    return(as.Date(x))
  }
  if (is.character(x)) {
    return(suppressWarnings(as.Date(x)))
  }
  rep(as.Date(NA), length(x))
}

numeric_mmm_column <- function(x) {
  if (is.factor(x)) x <- as.character(x)
  suppressWarnings(as.numeric(x))
}

validation_row <- function(check, status, detail) {
  tibble::tibble(check = check, status = status, detail = detail)
}

#' Validate an MMM data contract
#'
#' Performs structural checks before any model is fitted. Failures identify
#' conditions that would invalidate the workflow; warnings identify repairable
#' issues such as missing exposure values, which are treated as zero during
#' preparation.
#'
#' @param data A data frame.
#' @param spec A [mmm_spec()] object.
#'
#' @return A `mmm_validation` tibble with `check`, `status`, and `detail`.
#' @export
#'
#' @examples
#' data <- simulate_mmm_data(n_units = 5, n_weeks = 20)
#' spec <- mmm_spec(
#'   outcome = "outcome", date = "week", id = "unit_id",
#'   channels = mmm_channel("channel_a")
#' )
#' validate_mmm_data(data, spec)
validate_mmm_data <- function(data, spec) {
  if (!inherits(spec, "mmm_spec")) {
    mmm_abort("`spec` must be created with `mmm_spec()`.")
  }
  if (!is.data.frame(data)) {
    mmm_abort("`data` must be a data frame.")
  }
  required <- unique(c(
    spec$outcome, spec$date, spec$id,
    channel_variables(spec), spec$controls
  ))
  missing_columns <- setdiff(required, names(data))
  rows <- list(validation_row(
    "required_columns",
    if (length(missing_columns)) "fail" else "pass",
    if (length(missing_columns)) {
      paste("Missing:", paste(missing_columns, collapse = ", "))
    } else {
      paste(length(required), "required columns are present")
    }
  ))
  if (length(missing_columns)) {
    out <- dplyr::bind_rows(rows)
    class(out) <- c("mmm_validation", class(out))
    return(out)
  }

  parsed_date <- parse_mmm_date(data[[spec$date]])
  bad_dates <- sum(is.na(parsed_date))
  rows[[length(rows) + 1L]] <- validation_row(
    "valid_dates",
    if (bad_dates) "fail" else "pass",
    if (bad_dates) paste(bad_dates, "date values could not be parsed") else "all dates are valid"
  )

  key <- if (is.null(spec$id)) {
    as.character(parsed_date)
  } else {
    paste(data[[spec$id]], parsed_date, sep = "\r")
  }
  duplicate_rows <- sum(duplicated(key))
  rows[[length(rows) + 1L]] <- validation_row(
    "unique_panel_keys",
    if (duplicate_rows) "fail" else "pass",
    if (duplicate_rows) paste(duplicate_rows, "duplicate unit-period rows") else "unit-period keys are unique"
  )

  outcome <- numeric_mmm_column(data[[spec$outcome]])
  bad_outcome <- sum(!is.finite(outcome))
  rows[[length(rows) + 1L]] <- validation_row(
    "finite_outcome",
    if (bad_outcome) "fail" else "pass",
    if (bad_outcome) paste(bad_outcome, "outcome values are missing or non-finite") else "outcome is finite"
  )

  period_count <- length(unique(parsed_date[!is.na(parsed_date)]))
  rows[[length(rows) + 1L]] <- validation_row(
    "time_support",
    if (period_count < 8L) "warn" else "pass",
    paste(period_count, "distinct periods")
  )

  for (channel in spec$channels) {
    values <- numeric_mmm_column(data[[channel$variable]])
    missing_values <- sum(!is.finite(values))
    negative_values <- sum(values < 0, na.rm = TRUE)
    rows[[length(rows) + 1L]] <- validation_row(
      paste0("channel_", channel$name),
      if (negative_values) "fail" else if (missing_values) "warn" else "pass",
      paste0(
        channel$variable, ": ", missing_values, " missing/non-finite; ",
        negative_values, " negative"
      )
    )
  }

  for (control in spec$controls) {
    missing_control <- sum(is.na(data[[control]]))
    rows[[length(rows) + 1L]] <- validation_row(
      paste0("control_", make.names(control)),
      if (missing_control) "fail" else "pass",
      paste(control, "has", missing_control, "missing values")
    )
  }

  out <- dplyr::bind_rows(rows)
  class(out) <- c("mmm_validation", class(out))
  out
}

#' @export
print.mmm_validation <- function(x, ...) {
  print(tibble::as_tibble(x), n = Inf)
  failures <- sum(x$status == "fail")
  warnings <- sum(x$status == "warn")
  cli::cli_text("{failures} failure{?s}; {warnings} warning{?s}")
  invisible(x)
}

assert_valid_mmm_data <- function(data, spec) {
  result <- validate_mmm_data(data, spec)
  failures <- result[result$status == "fail", , drop = FALSE]
  if (nrow(failures)) {
    mmm_abort(
      "MMM data validation failed: ",
      paste(paste0(failures$check, " (", failures$detail, ")"), collapse = "; "),
      "."
    )
  }
  result
}

#' Complete a panel across regular periods
#'
#' @param data A data frame with unique unit-period rows.
#' @param id Unit identifier column, or `NULL` for an aggregate series.
#' @param date Date column.
#' @param fill Columns to fill with zero for newly created rows.
#' @param outcome Optional outcome column.
#' @param outcome_fill Fill for the outcome on newly created rows. The default
#'   is `NA`, because assuming no observed row means zero outcome is a modeling
#'   decision that should be explicit.
#' @param by Increment accepted by [seq.Date()], such as `"week"` or `"month"`.
#'
#' @return A tibble sorted by unit and date.
#' @export
complete_mmm_panel <- function(data, id, date, fill = character(),
                               outcome = NULL, outcome_fill = NA_real_,
                               by = "week") {
  if (!is.data.frame(data)) mmm_abort("`data` must be a data frame.")
  if (!is.null(id)) assert_scalar_string(id, "id")
  assert_scalar_string(date, "date")
  required <- c(id, date, fill, outcome)
  missing_columns <- setdiff(required, names(data))
  if (length(missing_columns)) {
    mmm_abort("Missing column(s): ", paste(missing_columns, collapse = ", "), ".")
  }
  dates <- parse_mmm_date(data[[date]])
  if (anyNA(dates)) mmm_abort("`", date, "` contains unparseable dates.")
  keyed <- data
  keyed[[date]] <- dates
  key <- if (is.null(id)) as.character(dates) else paste(keyed[[id]], dates, sep = "\r")
  if (anyDuplicated(key)) mmm_abort("Panel keys must be unique before completion.")
  all_dates <- seq(min(dates), max(dates), by = by)
  if (is.null(id)) {
    grid <- data.frame(all_dates)
    names(grid) <- date
    result <- merge(grid, keyed, by = date, all.x = TRUE, sort = TRUE)
  } else {
    grid <- expand.grid(
      .id = sort(unique(as.character(keyed[[id]]))),
      .date = all_dates,
      stringsAsFactors = FALSE
    )
    names(grid) <- c(id, date)
    keyed[[id]] <- as.character(keyed[[id]])
    result <- merge(grid, keyed, by = c(id, date), all.x = TRUE, sort = TRUE)
  }
  for (column in fill) {
    result[[column]][is.na(result[[column]])] <- 0
  }
  if (!is.null(outcome) && !is.na(outcome_fill)) {
    result[[outcome]][is.na(result[[outcome]])] <- outcome_fill
  }
  tibble::as_tibble(result)
}

#' Add leakage-safe outcome history controls
#'
#' @param data A data frame.
#' @param outcome Numeric outcome column.
#' @param date Date column.
#' @param id Optional panel-unit column.
#' @param windows Trailing-mean window sizes. The current outcome is excluded.
#' @param lags Exact outcome lags.
#' @param fill Fill used before enough history is available.
#'
#' @return A tibble with columns such as `outcome_roll_4` and
#'   `outcome_lag_52`. Added column names are also stored in the
#'   `outcome_controls` attribute.
#' @export
add_outcome_controls <- function(data, outcome, date, id = NULL,
                                 windows = 4L, lags = 52L, fill = 0) {
  required <- c(outcome, date, id)
  missing_columns <- setdiff(required, names(data))
  if (length(missing_columns)) {
    mmm_abort("Missing column(s): ", paste(missing_columns, collapse = ", "), ".")
  }
  result <- tibble::as_tibble(data)
  result[[date]] <- parse_mmm_date(result[[date]])
  order_columns <- if (is.null(id)) list(result[[date]]) else list(result[[id]], result[[date]])
  result <- result[do.call(order, order_columns), , drop = FALSE]
  group <- if (is.null(id)) rep(".aggregate", nrow(result)) else result[[id]]
  values <- numeric_mmm_column(result[[outcome]])
  added <- character()
  for (window in unique(as.integer(windows))) {
    assert_scalar_number(window, "windows", 1, Inf)
    name <- paste0(outcome, "_roll_", window)
    result[[name]] <- group_apply_numeric(
      values, group,
      function(x) lagged_rolling_mean(x, window = window, fill = fill)
    )
    added <- c(added, name)
  }
  for (lag in unique(as.integer(lags))) {
    assert_scalar_number(lag, "lags", 1, Inf)
    name <- paste0(outcome, "_lag_", lag)
    result[[name]] <- group_lag_numeric(values, group, lag, fill = fill)
    added <- c(added, name)
  }
  attr(result, "outcome_controls") <- added
  result
}

#' Prepare model-ready MMM data
#'
#' Applies each channel's lag, adstock, and saturation settings within panel
#' units and creates the internal trend, seasonality, and fixed-effect columns.
#'
#' @param data A data frame.
#' @param spec A [mmm_spec()] object.
#'
#' @return A tibble with transformed channel terms. The resolved specification
#'   is stored in the `mmm_spec` attribute.
#' @export
prepare_mmm_data <- function(data, spec) {
  prepare_mmm_data_internal(data, spec, require_outcome = TRUE)
}

prepare_mmm_data_internal <- function(data, spec, require_outcome = TRUE) {
  if (!inherits(spec, "mmm_spec")) mmm_abort("`spec` must be an `mmm_spec`.")
  required <- unique(c(
    if (require_outcome) spec$outcome else character(),
    spec$date, spec$id, channel_variables(spec), spec$controls
  ))
  missing_columns <- setdiff(required, names(data))
  if (length(missing_columns)) {
    mmm_abort("Missing column(s): ", paste(missing_columns, collapse = ", "), ".")
  }
  result <- tibble::as_tibble(data)
  result[[spec$date]] <- parse_mmm_date(result[[spec$date]])
  if (anyNA(result[[spec$date]])) mmm_abort("Date column contains unparseable values.")
  order_columns <- if (is.null(spec$id)) {
    list(result[[spec$date]])
  } else {
    list(result[[spec$id]], result[[spec$date]])
  }
  result <- result[do.call(order, order_columns), , drop = FALSE]
  group <- if (is.null(spec$id)) rep(".aggregate", nrow(result)) else result[[spec$id]]

  resolved <- resolve_mmm_spec(result, spec)
  if (require_outcome) {
    result[[spec$outcome]] <- numeric_mmm_column(result[[spec$outcome]])
    if (any(!is.finite(result[[spec$outcome]]))) {
      mmm_abort("Outcome must contain only finite numeric values.")
    }
  }
  for (channel in resolved$channels) {
    raw <- numeric_mmm_column(result[[channel$variable]])
    raw[!is.finite(raw)] <- 0
    if (any(raw < 0)) mmm_abort("Channel `", channel$name, "` contains negative exposure.")
    lagged <- group_lag_numeric(raw, group, channel$lag, fill = 0)
    carried <- group_apply_numeric(
      lagged, group,
      function(x) adstock_geometric(x, decay = channel$adstock)
    )
    result[[channel_term(channel)]] <- apply_saturation(carried, channel)
  }
  for (control in resolved$controls) {
    if (anyNA(result[[control]])) mmm_abort("Control `", control, "` contains missing values.")
  }
  unique_dates <- sort(unique(result[[resolved$date]]))
  result$mmm_trend <- match(result[[resolved$date]], unique_dates) - 1
  result$mmm_month <- factor(format(result[[resolved$date]], "%m"),
                             levels = sprintf("%02d", 1:12))
  if (!is.null(resolved$id)) {
    result$mmm_id <- factor(as.character(result[[resolved$id]]))
  }
  attr(result, "mmm_spec") <- resolved
  result
}
