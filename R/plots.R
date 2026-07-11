#' Plot observed and fitted outcome over time
#'
#' @param object A `modular_mmm` object.
#'
#' @return A `ggplot` object.
#' @export
plot_mmm_fit <- function(object) {
  if (!inherits(object, "modular_mmm")) mmm_abort("`object` must be a modular MMM fit.")
  frame <- tibble::tibble(
    week = object$prepared_data[[object$spec$date]],
    actual = object$prepared_data[[object$spec$outcome]],
    fitted = object$fitted
  ) |>
    dplyr::group_by(.data$week) |>
    dplyr::summarise(
      actual = sum(.data$actual),
      fitted = sum(.data$fitted),
      .groups = "drop"
    ) |>
    tidyr::pivot_longer(
      cols = c("actual", "fitted"),
      names_to = "series",
      values_to = "value"
    )
  ggplot2::ggplot(frame, ggplot2::aes(
    x = .data$week, y = .data$value, color = .data$series
  )) +
    ggplot2::geom_line(linewidth = 0.8) +
    ggplot2::scale_color_manual(values = c(actual = "#2F6F9F", fitted = "#E76F51")) +
    ggplot2::labs(x = NULL, y = "Outcome", color = NULL,
                  title = "Observed and fitted outcome") +
    ggplot2::theme_minimal(base_size = 11)
}

#' Plot modeled channel contributions
#'
#' @param object A `modular_mmm` object.
#'
#' @return A `ggplot` object.
#' @export
plot_mmm_contributions <- function(object) {
  contributions <- channel_contributions(object)
  ggplot2::ggplot(contributions, ggplot2::aes(
    x = stats::reorder(.data$channel, .data$contribution),
    y = .data$contribution,
    fill = .data$contribution > 0
  )) +
    ggplot2::geom_col(width = 0.72, show.legend = FALSE) +
    ggplot2::coord_flip() +
    ggplot2::scale_fill_manual(values = c(`TRUE` = "#2A9D8F", `FALSE` = "#E76F51")) +
    ggplot2::labs(x = NULL, y = "Modeled contribution",
                  title = "Channel contribution") +
    ggplot2::theme_minimal(base_size = 11)
}

#' Plot modeled channel response curves
#'
#' @param object A `modular_mmm` object.
#' @param ... Arguments forwarded to [response_curves()].
#'
#' @return A faceted `ggplot` object.
#' @export
plot_mmm_response <- function(object, ...) {
  curves <- response_curves(object, ...)
  ggplot2::ggplot(curves, ggplot2::aes(
    x = .data$exposure, y = .data$incremental_outcome,
    linetype = .data$extrapolated
  )) +
    ggplot2::geom_line(color = "#2F6F9F", linewidth = 0.85) +
    ggplot2::facet_wrap(ggplot2::vars(.data$channel), scales = "free") +
    ggplot2::scale_linetype_manual(
      values = c(`FALSE` = "solid", `TRUE` = "dashed"),
      labels = c(`FALSE` = "Observed support", `TRUE` = "Extrapolated")
    ) +
    ggplot2::labs(
      x = "Exposure per period", y = "Modeled incremental outcome",
      linetype = NULL, title = "Channel response curves"
    ) +
    ggplot2::theme_minimal(base_size = 11)
}

