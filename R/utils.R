`%||%` <- function(x, y) {
  if (is.null(x)) y else x
}

mmm_abort <- function(...) {
  stop(..., call. = FALSE)
}

is_scalar_string <- function(x) {
  is.character(x) && length(x) == 1L && !is.na(x) && nzchar(x)
}

assert_scalar_string <- function(x, arg) {
  if (!is_scalar_string(x)) {
    mmm_abort("`", arg, "` must be one non-empty string.")
  }
  invisible(x)
}

assert_scalar_number <- function(x, arg, lower = -Inf, upper = Inf,
                                 inclusive_lower = TRUE,
                                 inclusive_upper = TRUE) {
  ok <- is.numeric(x) && length(x) == 1L && is.finite(x)
  if (ok) {
    ok <- if (inclusive_lower) x >= lower else x > lower
  }
  if (ok) {
    ok <- if (inclusive_upper) x <= upper else x < upper
  }
  if (!ok) {
    mmm_abort("`", arg, "` is outside its allowed range.")
  }
  invisible(x)
}

quote_name <- function(x) {
  ifelse(make.names(x) == x, x, paste0("`", gsub("`", "", x), "`"))
}

channel_term <- function(channel) {
  paste0("mmm_channel__", make.names(channel$name))
}

channel_names <- function(spec) {
  vapply(spec$channels, `[[`, character(1), "name")
}

channel_variables <- function(spec) {
  vapply(spec$channels, `[[`, character(1), "variable")
}

channel_terms <- function(spec) {
  vapply(spec$channels, channel_term, character(1))
}

group_apply_numeric <- function(x, group, fn) {
  out <- rep(NA_real_, length(x))
  indices <- split(seq_along(x), group, drop = TRUE)
  for (idx in indices) {
    out[idx] <- fn(x[idx])
  }
  out
}

group_lag_numeric <- function(x, group, lag, fill = 0) {
  if (lag == 0L) {
    return(x)
  }
  group_apply_numeric(x, group, function(values) {
    if (lag >= length(values)) {
      rep(fill, length(values))
    } else {
      c(rep(fill, lag), utils::head(values, -lag))
    }
  })
}

safe_divide <- function(numerator, denominator) {
  size <- max(length(numerator), length(denominator))
  numerator <- rep_len(as.numeric(numerator), size)
  denominator <- rep_len(as.numeric(denominator), size)
  out <- rep(NA_real_, size)
  valid <- is.finite(numerator) & is.finite(denominator) & denominator != 0
  out[valid] <- numerator[valid] / denominator[valid]
  out
}

as_named_values <- function(x, names, fallback = NA_real_, arg = "values") {
  if (is.null(x)) {
    return(stats::setNames(rep(fallback, length(names)), names))
  }
  if (length(x) == 1L && is.null(names(x))) {
    return(stats::setNames(rep(as.numeric(x), length(names)), names))
  }
  if (is.null(names(x)) || any(!names %in% names(x))) {
    mmm_abort("`", arg, "` must be a scalar or a named vector covering: ",
              paste(names, collapse = ", "), ".")
  }
  stats::setNames(as.numeric(x[names]), names)
}

restore_seed <- function(seed, had_seed, old_seed) {
  if (had_seed) {
    assign(".Random.seed", old_seed, envir = .GlobalEnv)
  } else if (exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)) {
    rm(".Random.seed", envir = .GlobalEnv)
  }
  invisible(seed)
}
