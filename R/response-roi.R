channel_estimate <- function(object, channel) {
  term <- channel_term(channel)
  value <- object$coefficients$estimate[object$coefficients$term == term]
  if (length(value)) value[[1]] else 0
}

resolve_channel_costs <- function(object, costs = NULL) {
  names <- channel_names(object$spec)
  defaults <- stats::setNames(
    vapply(object$spec$channels, `[[`, numeric(1), "cost_per_exposure"),
    names
  )
  if (is.null(costs)) defaults else as_named_values(costs, names, arg = "costs")
}

#' Build channel response curves
#'
#' Curves show the modeled main-effect response for each channel. Explicit
#' interaction terms are held at zero, so interactions should be inspected
#' separately with [term_contributions()].
#'
#' @param object A `modular_mmm` object.
#' @param points Number of exposure grid points per channel.
#' @param max_exposure Optional scalar or named channel vector. By default the
#'   grid extends slightly past each observed 95th percentile.
#' @param steady_state If `TRUE`, interpret exposure as a repeated per-period
#'   level and apply its geometric steady state. If `FALSE`, show a one-period
#'   pulse.
#'
#' @return A tibble with raw exposure, transformed exposure, modeled
#'   incremental outcome, marginal outcome, and an extrapolation flag.
#' @export
response_curves <- function(object, points = 51L, max_exposure = NULL,
                            steady_state = TRUE) {
  if (!inherits(object, "modular_mmm")) mmm_abort("`object` must be a modular MMM fit.")
  assert_scalar_number(points, "points", 3, Inf)
  points <- as.integer(points)
  names <- channel_names(object$spec)
  if (is.null(max_exposure)) {
    maxima <- stats::setNames(vapply(object$spec$channels, function(channel) {
      raw <- numeric_mmm_column(object$prepared_data[[channel$variable]])
      positive <- raw[is.finite(raw) & raw > 0]
      value <- if (length(positive)) {
        as.numeric(stats::quantile(positive, 0.95, names = FALSE)) * 1.2
      } else {
        1
      }
      max(value, 1e-8)
    }, numeric(1)), names)
  } else {
    maxima <- as_named_values(max_exposure, names, arg = "max_exposure")
  }
  rows <- lapply(object$spec$channels, function(channel) {
    raw_training <- numeric_mmm_column(object$prepared_data[[channel$variable]])
    observed_max <- max(raw_training, na.rm = TRUE)
    exposure <- seq(0, maxima[[channel$name]], length.out = points)
    carried <- if (isTRUE(steady_state)) {
      exposure / (1 - channel$adstock)
    } else {
      exposure
    }
    transformed <- apply_saturation(carried, channel)
    outcome <- channel_estimate(object, channel) * transformed
    marginal <- c(NA_real_, diff(outcome) / diff(exposure))
    tibble::tibble(
      channel = channel$name,
      exposure = exposure,
      transformed_exposure = transformed,
      incremental_outcome = outcome,
      marginal_outcome = marginal,
      observed_max = observed_max,
      extrapolated = exposure > observed_max,
      curve = if (isTRUE(steady_state)) "steady_state" else "one_period_pulse"
    )
  })
  dplyr::bind_rows(rows)
}

#' Summarize modeled channel return on investment
#'
#' @param object A `modular_mmm` object.
#' @param unit_value Monetary or business value of one outcome unit.
#' @param costs Optional scalar or named vector of raw exposure costs. When
#'   omitted, costs stored in [mmm_channel()] are used.
#'
#' @return A channel-level ROI tibble. Missing costs remain explicit rather than
#'   being silently replaced.
#' @export
channel_roi <- function(object, unit_value = 1, costs = NULL) {
  if (!inherits(object, "modular_mmm")) mmm_abort("`object` must be a modular MMM fit.")
  assert_scalar_number(unit_value, "unit_value", 0, Inf)
  cost_values <- resolve_channel_costs(object, costs)
  contributions <- channel_contributions(object)
  rows <- lapply(object$spec$channels, function(channel) {
    contribution <- contributions$contribution[contributions$channel == channel$name]
    raw_exposure <- sum(
      numeric_mmm_column(object$prepared_data[[channel$variable]]),
      na.rm = TRUE
    )
    cost <- cost_values[[channel$name]]
    total_cost <- raw_exposure * cost
    gross_value <- contribution * unit_value
    tibble::tibble(
      channel = channel$name,
      raw_exposure = raw_exposure,
      modeled_outcome = contribution,
      unit_value = unit_value,
      gross_value = gross_value,
      cost_per_exposure = cost,
      total_cost = total_cost,
      roi_ratio = safe_divide(gross_value, total_cost),
      net_value = gross_value - total_cost,
      cost_available = is.finite(cost)
    )
  })
  dplyr::bind_rows(rows)
}

#' Exposure planning thresholds from response curves
#'
#' @param object A `modular_mmm` object.
#' @param marginal_fraction Fraction of peak marginal response used to mark the
#'   beginning of diminishing returns.
#' @param points Response-curve resolution.
#'
#' @return A channel-level planning tibble. Thresholds are diagnostics, not
#'   causal spending rules.
#' @export
frequency_recommendations <- function(object, marginal_fraction = 0.8,
                                      points = 101L) {
  assert_scalar_number(marginal_fraction, "marginal_fraction", 0, 1,
                       inclusive_lower = FALSE)
  curves <- response_curves(object, points = points)
  rows <- lapply(split(curves, curves$channel), function(curve) {
    positive_marginal <- curve$marginal_outcome[
      is.finite(curve$marginal_outcome) & curve$marginal_outcome > 0
    ]
    threshold <- if (length(positive_marginal)) {
      max(positive_marginal) * marginal_fraction
    } else {
      NA_real_
    }
    candidates <- which(
      is.finite(curve$marginal_outcome) &
        curve$marginal_outcome <= threshold &
        curve$exposure > 0
    )
    point <- if (length(candidates)) curve$exposure[candidates[[1]]] else NA_real_
    tibble::tibble(
      channel = curve$channel[[1]],
      observed_max = curve$observed_max[[1]],
      diminishing_return_exposure = point,
      threshold_fraction = marginal_fraction,
      within_observed_support = is.finite(point) && point <= curve$observed_max[[1]]
    )
  })
  dplyr::bind_rows(rows)
}
