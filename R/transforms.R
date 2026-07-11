#' Geometric adstock
#'
#' Applies a recursive carryover transformation where current adstock equals
#' current exposure plus `decay` times the previous adstock value.
#'
#' @param x Numeric exposure vector in time order. Missing values are treated as
#'   zero.
#' @param decay Carryover rate in `[0, 1)`.
#' @param initial Adstock value immediately before the first observation.
#'
#' @return A numeric vector with the same length as `x`.
#' @export
#'
#' @examples
#' adstock_geometric(c(1, 0, 0), decay = 0.5)
adstock_geometric <- function(x, decay = 0.5, initial = 0) {
  assert_scalar_number(decay, "decay", 0, 1, inclusive_upper = FALSE)
  assert_scalar_number(initial, "initial")
  x <- as.numeric(x)
  x[!is.finite(x)] <- 0
  out <- numeric(length(x))
  previous <- initial
  for (i in seq_along(x)) {
    previous <- x[[i]] + decay * previous
    out[[i]] <- previous
  }
  out
}

#' Hill saturation transformation
#'
#' @param x Numeric exposure vector.
#' @param half_saturation Exposure at which the transformed value is `0.5`.
#' @param slope Positive shape parameter.
#'
#' @return A numeric vector bounded by zero and one.
#' @export
#'
#' @examples
#' saturation_hill(c(0, 1, 2, 4), half_saturation = 2)
saturation_hill <- function(x, half_saturation, slope = 1) {
  assert_scalar_number(half_saturation, "half_saturation", 0, Inf,
                       inclusive_lower = FALSE)
  assert_scalar_number(slope, "slope", 0, Inf, inclusive_lower = FALSE)
  x <- pmax(as.numeric(x), 0)
  numerator <- x^slope
  numerator / (half_saturation^slope + numerator)
}

#' Logarithmic saturation transformation
#'
#' @param x Numeric exposure vector.
#'
#' @return `log(1 + x)` after clipping negative values to zero.
#' @export
#'
#' @examples
#' saturation_log1p(c(0, 1, 3))
saturation_log1p <- function(x) {
  log1p(pmax(as.numeric(x), 0))
}

#' Lagged rolling mean
#'
#' Computes a trailing mean using only observations before the current row. It
#' is useful for outcome-history controls without leaking the current outcome.
#'
#' @param x Numeric vector in time order.
#' @param window Number of prior observations to include.
#' @param fill Value used when no prior observation is available.
#'
#' @return A numeric vector with the same length as `x`.
#' @export
#'
#' @examples
#' lagged_rolling_mean(c(10, 20, 30, 40), window = 2)
lagged_rolling_mean <- function(x, window = 4L, fill = 0) {
  assert_scalar_number(window, "window", 1, Inf)
  window <- as.integer(window)
  x <- as.numeric(x)
  out <- rep(as.numeric(fill), length(x))
  if (length(x) <= 1L) {
    return(out)
  }
  for (i in 2:length(x)) {
    idx <- seq.int(max(1L, i - window), i - 1L)
    values <- x[idx]
    values <- values[is.finite(values)]
    out[[i]] <- if (length(values)) mean(values) else fill
  }
  out
}

apply_saturation <- function(x, channel) {
  switch(
    channel$saturation,
    none = x,
    log1p = saturation_log1p(x),
    hill = saturation_hill(
      x,
      half_saturation = channel$half_saturation,
      slope = channel$slope
    ),
    mmm_abort("Unknown saturation transformation: ", channel$saturation)
  )
}
