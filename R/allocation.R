#' Optimize a budget with sequential marginal-return tranches
#'
#' Allocates the next available exposure tranche to the channel with the
#' highest modeled marginal return, while preserving within-channel tranche
#' order. A final tranche may be partially filled so spending never exceeds the
#' requested budget.
#'
#' @param object A `modular_mmm` object.
#' @param budget Positive total budget.
#' @param costs Optional scalar or named channel cost per raw exposure.
#' @param unit_value Value of one modeled outcome unit.
#' @param audience Scalar or named channel vector giving the number of units to
#'   receive each exposure level.
#' @param min_mroi Minimum modeled marginal value divided by marginal cost.
#' @param points Number of response-curve points per channel.
#' @param max_exposure Optional scalar or named maximum exposure per unit.
#'
#' @return An `mmm_budget_plan` with `summary`, `allocations`, `steps`, and the
#'   underlying candidate `tranches`.
#' @export
optimize_mmm_budget <- function(object, budget, costs = NULL, unit_value = 1,
                                audience = 1, min_mroi = 0, points = 51L,
                                max_exposure = NULL) {
  if (!inherits(object, "modular_mmm")) mmm_abort("`object` must be a modular MMM fit.")
  assert_scalar_number(budget, "budget", 0, Inf, inclusive_lower = FALSE)
  assert_scalar_number(unit_value, "unit_value", 0, Inf)
  assert_scalar_number(min_mroi, "min_mroi", 0, Inf)
  names <- channel_names(object$spec)
  cost_values <- resolve_channel_costs(object, costs)
  if (any(!is.finite(cost_values) | cost_values <= 0)) {
    mmm_abort("Every channel needs a finite, positive cost for budget optimization.")
  }
  audience_values <- as_named_values(audience, names, fallback = 1, arg = "audience")
  if (any(!is.finite(audience_values) | audience_values <= 0)) {
    mmm_abort("Every audience value must be finite and positive.")
  }
  curves <- response_curves(
    object,
    points = points,
    max_exposure = max_exposure,
    steady_state = TRUE
  )
  tranche_rows <- lapply(split(curves, curves$channel), function(curve) {
    channel <- curve$channel[[1]]
    audience_value <- audience_values[[channel]]
    cost_value <- cost_values[[channel]]
    delta_exposure_per_unit <- diff(curve$exposure)
    delta_outcome_per_unit <- diff(curve$incremental_outcome)
    total_exposure <- delta_exposure_per_unit * audience_value
    total_outcome <- delta_outcome_per_unit * audience_value
    cost <- total_exposure * cost_value
    value <- total_outcome * unit_value
    tibble::tibble(
      channel = channel,
      tranche = seq_along(delta_exposure_per_unit),
      exposure_start = utils::head(curve$exposure, -1L),
      exposure_end = utils::tail(curve$exposure, -1L),
      exposure_per_unit = delta_exposure_per_unit,
      audience = audience_value,
      total_exposure = total_exposure,
      expected_outcome = total_outcome,
      expected_value = value,
      cost = cost,
      mroi = safe_divide(value, cost),
      extrapolated = utils::tail(curve$extrapolated, -1L)
    )
  })
  tranches <- dplyr::bind_rows(tranche_rows)
  pointers <- stats::setNames(rep(1L, length(names)), names)
  remaining <- budget
  steps <- list()
  step_number <- 0L

  while (remaining > max(1e-8, budget * 1e-12)) {
    candidate_indices <- integer()
    for (channel in names) {
      channel_rows <- which(tranches$channel == channel)
      pointer <- pointers[[channel]]
      if (pointer <= length(channel_rows)) {
        candidate_indices <- c(candidate_indices, channel_rows[[pointer]])
      }
    }
    if (!length(candidate_indices)) break
    candidates <- tranches[candidate_indices, , drop = FALSE]
    candidates <- candidates[
      is.finite(candidates$mroi) & candidates$mroi >= min_mroi &
        candidates$expected_outcome > 0,
      , drop = FALSE
    ]
    if (!nrow(candidates)) break
    candidates <- candidates[order(-candidates$mroi, candidates$channel), , drop = FALSE]
    chosen <- candidates[1, , drop = FALSE]
    fraction <- min(1, remaining / chosen$cost)
    spend <- chosen$cost * fraction
    step_number <- step_number + 1L
    steps[[step_number]] <- dplyr::mutate(
      chosen,
      step = step_number,
      fraction = fraction,
      allocated_exposure_per_unit = .data$exposure_per_unit * fraction,
      allocated_total_exposure = .data$total_exposure * fraction,
      allocated_outcome = .data$expected_outcome * fraction,
      allocated_value = .data$expected_value * fraction,
      spend = spend,
      remaining_budget = max(0, remaining - spend),
      .before = 1
    )
    remaining <- max(0, remaining - spend)
    if (fraction >= 1 - 1e-12) {
      pointers[[chosen$channel[[1]]]] <- pointers[[chosen$channel[[1]]]] + 1L
    } else {
      break
    }
  }

  step_table <- dplyr::bind_rows(steps)
  allocations <- dplyr::bind_rows(lapply(names, function(channel) {
    selected <- if (nrow(step_table)) {
      step_table[step_table$channel == channel, , drop = FALSE]
    } else {
      step_table
    }
    tibble::tibble(
      channel = channel,
      exposure_per_unit = if (nrow(selected)) sum(selected$allocated_exposure_per_unit) else 0,
      total_exposure = if (nrow(selected)) sum(selected$allocated_total_exposure) else 0,
      expected_outcome = if (nrow(selected)) sum(selected$allocated_outcome) else 0,
      expected_value = if (nrow(selected)) sum(selected$allocated_value) else 0,
      spend = if (nrow(selected)) sum(selected$spend) else 0,
      average_roi = if (nrow(selected)) {
        safe_divide(sum(selected$allocated_value), sum(selected$spend))
      } else {
        NA_real_
      }
    )
  }))
  spent <- sum(allocations$spend)
  summary <- tibble::tibble(
    budget = budget,
    spent = spent,
    unused_budget = max(0, budget - spent),
    expected_outcome = sum(allocations$expected_outcome),
    expected_value = sum(allocations$expected_value),
    portfolio_roi = safe_divide(sum(allocations$expected_value), spent),
    min_mroi = min_mroi
  )
  structure(
    list(
      summary = summary,
      allocations = allocations,
      steps = step_table,
      tranches = tranches,
      curves = curves
    ),
    class = "mmm_budget_plan"
  )
}

#' @export
print.mmm_budget_plan <- function(x, ...) {
  cli::cli_h2("MMM budget plan")
  print(x$summary, n = Inf)
  active <- x$allocations[x$allocations$spend > 0, , drop = FALSE]
  if (nrow(active)) print(active, n = Inf)
  invisible(x)
}

#' Extract budget-plan summary
#'
#' @param object An `mmm_budget_plan`.
#'
#' @return A one-row summary tibble.
#' @export
budget_summary <- function(object) {
  if (!inherits(object, "mmm_budget_plan")) {
    mmm_abort("`object` must be returned by `optimize_mmm_budget()`.")
  }
  object$summary
}
