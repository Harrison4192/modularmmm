#' Run the standard MMM workflow
#'
#' A convenience wrapper that optionally completes the panel, validates it,
#' and calls [fit_mmm()]. Every underlying component remains available
#' separately for custom workflows.
#'
#' @param data A data frame.
#' @param spec A [mmm_spec()] object.
#' @param complete_panel Whether to create missing unit-period rows.
#' @param outcome_fill Explicit outcome fill used only when completing a panel.
#'   Keep `NA` unless a missing row is known to mean zero outcome.
#' @param panel_by Increment passed to [complete_mmm_panel()].
#' @param ... Arguments forwarded to [fit_mmm()].
#'
#' @return A `modular_mmm` object.
#' @export
run_mmm <- function(data, spec, complete_panel = FALSE,
                    outcome_fill = NA_real_, panel_by = "week", ...) {
  if (!inherits(spec, "mmm_spec")) mmm_abort("`spec` must be an MMM specification.")
  if (isTRUE(complete_panel)) {
    data <- complete_mmm_panel(
      data,
      id = spec$id,
      date = spec$date,
      fill = channel_variables(spec),
      outcome = spec$outcome,
      outcome_fill = outcome_fill,
      by = panel_by
    )
  }
  fit_mmm(data, spec, ...)
}
