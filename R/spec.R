#' Define a marketing channel
#'
#' A channel specification separates the source column from the transformations
#' used by the model. This makes it possible to compare alternative carryover,
#' lag, and saturation assumptions without rewriting the model pipeline.
#'
#' @param name Stable, human-readable channel name.
#' @param variable Source column containing exposure. Defaults to `name`.
#' @param adstock Geometric carryover rate in `[0, 1)`.
#' @param saturation One of `"none"`, `"log1p"`, or `"hill"`.
#' @param half_saturation Positive Hill half-saturation value. When omitted for
#'   a Hill channel, [fit_mmm()] estimates a reproducible starting value from
#'   the observed positive exposure distribution.
#' @param slope Positive Hill slope.
#' @param lag Non-negative number of periods to lag exposure before carryover.
#' @param cost_per_exposure Optional planning cost for one raw exposure unit.
#'
#' @return An object of class `mmm_channel`.
#' @export
#'
#' @examples
#' mmm_channel("channel_a", adstock = 0.4, saturation = "log1p")
mmm_channel <- function(name, variable = name, adstock = 0,
                        saturation = c("none", "log1p", "hill"),
                        half_saturation = NULL, slope = 1, lag = 0L,
                        cost_per_exposure = NA_real_) {
  assert_scalar_string(name, "name")
  assert_scalar_string(variable, "variable")
  assert_scalar_number(adstock, "adstock", 0, 1, inclusive_upper = FALSE)
  saturation <- match.arg(saturation)
  if (!is.null(half_saturation)) {
    assert_scalar_number(half_saturation, "half_saturation", 0, Inf,
                         inclusive_lower = FALSE)
  }
  assert_scalar_number(slope, "slope", 0, Inf, inclusive_lower = FALSE)
  assert_scalar_number(lag, "lag", 0, Inf)
  if (lag != as.integer(lag)) {
    mmm_abort("`lag` must be a whole number.")
  }
  if (length(cost_per_exposure) != 1L ||
      (!is.na(cost_per_exposure) &&
       (!is.numeric(cost_per_exposure) || cost_per_exposure < 0))) {
    mmm_abort("`cost_per_exposure` must be missing or a non-negative number.")
  }

  structure(
    list(
      name = name,
      variable = variable,
      adstock = as.numeric(adstock),
      saturation = saturation,
      half_saturation = half_saturation,
      slope = as.numeric(slope),
      lag = as.integer(lag),
      cost_per_exposure = as.numeric(cost_per_exposure)
    ),
    class = "mmm_channel"
  )
}

#' @export
print.mmm_channel <- function(x, ...) {
  detail <- paste0(
    "variable=", x$variable,
    ", lag=", x$lag,
    ", adstock=", format(x$adstock, trim = TRUE),
    ", saturation=", x$saturation
  )
  cli::cli_text("<mmm_channel> {.strong {x$name}} ({detail})")
  invisible(x)
}

#' Define a modular MMM specification
#'
#' @param outcome Numeric outcome column.
#' @param date Date or period column.
#' @param channels A [mmm_channel()] object or list of channel objects.
#' @param id Optional panel-unit column. Leave `NULL` for an aggregate time
#'   series.
#' @param controls Additional model columns that are known before the outcome.
#' @param fixed_effects Include unit fixed effects when `id` is supplied.
#' @param trend Include a linear time trend.
#' @param group_trend Include unit-specific linear trends. Requires `id`.
#' @param seasonality Either monthly indicators or no automatic seasonality.
#' @param interactions Optional list of two-element character vectors. Each
#'   element may name a channel or control; for example
#'   `list(c("channel_a", "segment"))`.
#' @param lambda Positive `glmnet` penalty value.
#' @param alpha Elastic-net mixing value. `0` is ridge and `1` is lasso.
#'
#' @return An object of class `mmm_spec`.
#' @export
#'
#' @examples
#' spec <- mmm_spec(
#'   outcome = "outcome",
#'   date = "week",
#'   id = "unit_id",
#'   channels = list(
#'     mmm_channel("channel_a", adstock = 0.5, saturation = "log1p"),
#'     mmm_channel("channel_b", adstock = 0.2)
#'   ),
#'   controls = "market_index"
#' )
mmm_spec <- function(outcome, date, channels, id = NULL,
                     controls = character(), fixed_effects = !is.null(id),
                     trend = TRUE, group_trend = FALSE,
                     seasonality = c("month", "none"), interactions = list(),
                     lambda = 0.1, alpha = 0) {
  assert_scalar_string(outcome, "outcome")
  assert_scalar_string(date, "date")
  if (!is.null(id)) {
    assert_scalar_string(id, "id")
  }
  if (inherits(channels, "mmm_channel")) {
    channels <- list(channels)
  }
  if (!is.list(channels) || !length(channels) ||
      any(!vapply(channels, inherits, logical(1), "mmm_channel"))) {
    mmm_abort("`channels` must be one `mmm_channel` or a non-empty list of them.")
  }
  names_seen <- vapply(channels, `[[`, character(1), "name")
  if (anyDuplicated(names_seen)) {
    mmm_abort("Channel names must be unique.")
  }
  variables_seen <- vapply(channels, `[[`, character(1), "variable")
  if (anyDuplicated(variables_seen)) {
    mmm_abort("Channel source variables must be unique.")
  }
  if (!is.character(controls) || anyNA(controls)) {
    mmm_abort("`controls` must be a character vector of column names.")
  }
  controls <- unique(controls)
  if (!is.logical(fixed_effects) || length(fixed_effects) != 1L ||
      !is.logical(trend) || length(trend) != 1L ||
      !is.logical(group_trend) || length(group_trend) != 1L) {
    mmm_abort("`fixed_effects`, `trend`, and `group_trend` must be logical scalars.")
  }
  if (isTRUE(group_trend) && is.null(id)) {
    mmm_abort("`group_trend = TRUE` requires an `id` column.")
  }
  if (isTRUE(fixed_effects) && is.null(id)) {
    mmm_abort("`fixed_effects = TRUE` requires an `id` column.")
  }
  seasonality <- match.arg(seasonality)
  if (is.null(interactions)) {
    interactions <- list()
  }
  if (!is.list(interactions) ||
      any(!vapply(interactions, function(x) is.character(x) && length(x) == 2L,
                  logical(1)))) {
    mmm_abort("`interactions` must be a list of two-element character vectors.")
  }
  allowed_interaction_names <- c(names_seen, controls)
  referenced <- unique(unlist(interactions, use.names = FALSE))
  if (length(referenced) && any(!referenced %in% allowed_interaction_names)) {
    mmm_abort("Unknown interaction term(s): ",
              paste(setdiff(referenced, allowed_interaction_names), collapse = ", "),
              ".")
  }
  assert_scalar_number(lambda, "lambda", 0, Inf, inclusive_lower = FALSE)
  assert_scalar_number(alpha, "alpha", 0, 1)

  structure(
    list(
      outcome = outcome,
      date = date,
      id = id,
      channels = channels,
      controls = controls,
      fixed_effects = fixed_effects,
      trend = trend,
      group_trend = group_trend,
      seasonality = seasonality,
      interactions = interactions,
      lambda = as.numeric(lambda),
      alpha = as.numeric(alpha)
    ),
    class = "mmm_spec"
  )
}

#' @export
print.mmm_spec <- function(x, ...) {
  cli::cli_h2("modularmmm specification")
  cli::cli_dl(c(
    "Outcome" = x$outcome,
    "Time" = x$date,
    "Panel unit" = x$id %||% "aggregate series",
    "Channels" = paste(channel_names(x), collapse = ", "),
    "Controls" = if (length(x$controls)) paste(x$controls, collapse = ", ") else "none",
    "Penalty" = paste0("lambda=", x$lambda, ", alpha=", x$alpha)
  ))
  invisible(x)
}

resolve_mmm_spec <- function(data, spec) {
  resolved <- spec
  group <- if (is.null(spec$id)) rep(".aggregate", nrow(data)) else data[[spec$id]]
  for (i in seq_along(resolved$channels)) {
    channel <- resolved$channels[[i]]
    if (channel$saturation == "hill" && is.null(channel$half_saturation)) {
      raw <- as.numeric(data[[channel$variable]])
      raw[!is.finite(raw)] <- 0
      lagged <- group_lag_numeric(raw, group, channel$lag, fill = 0)
      carried <- group_apply_numeric(
        lagged,
        group,
        function(x) adstock_geometric(x, channel$adstock)
      )
      positive <- carried[is.finite(carried) & carried > 0]
      channel$half_saturation <- if (length(positive)) stats::median(positive) else 1
      resolved$channels[[i]] <- channel
    }
  }
  resolved
}

model_term_name <- function(name, spec) {
  idx <- match(name, channel_names(spec))
  if (!is.na(idx)) channel_term(spec$channels[[idx]]) else quote_name(name)
}

build_model_terms <- function(spec) {
  terms <- c(channel_terms(spec), quote_name(spec$controls))
  if (isTRUE(spec$trend)) {
    terms <- c(terms, "mmm_trend")
  }
  if (spec$seasonality == "month") {
    terms <- c(terms, "mmm_month")
  }
  if (isTRUE(spec$fixed_effects)) {
    terms <- c(terms, "mmm_id")
  }
  if (isTRUE(spec$group_trend)) {
    terms <- c(terms, "mmm_id:mmm_trend")
  }
  if (length(spec$interactions)) {
    interaction_terms <- vapply(spec$interactions, function(pair) {
      paste(model_term_name(pair[[1]], spec),
            model_term_name(pair[[2]], spec), sep = ":")
    }, character(1))
    terms <- c(terms, interaction_terms)
  }
  unique(terms)
}

build_model_formula <- function(spec) {
  stats::as.formula(paste("~", paste(build_model_terms(spec), collapse = " + "), "- 1"))
}
