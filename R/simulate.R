#' Simulate neutral marketing mix data
#'
#' Generates a balanced weekly panel with three generic channels, a shared
#' market control, unit effects, seasonality, carryover, saturation, and noise.
#' The generator is deterministic for a given seed and does not modify the
#' caller's random-number state.
#'
#' @param n_units Number of synthetic units.
#' @param n_weeks Number of weekly periods.
#' @param start_date First week.
#' @param seed Random seed.
#' @param noise_sd Outcome noise standard deviation.
#'
#' @return A tibble with `unit_id`, `week`, `channel_a`, `channel_b`,
#'   `channel_c`, `market_index`, and `outcome`.
#' @export
#'
#' @examples
#' synthetic <- simulate_mmm_data(n_units = 10, n_weeks = 40, seed = 42)
#' head(synthetic)
simulate_mmm_data <- function(n_units = 40L, n_weeks = 104L,
                              start_date = as.Date("2022-01-03"), seed = 123,
                              noise_sd = 6) {
  assert_scalar_number(n_units, "n_units", 1, Inf)
  assert_scalar_number(n_weeks, "n_weeks", 8, Inf)
  assert_scalar_number(seed, "seed", -Inf, Inf)
  assert_scalar_number(noise_sd, "noise_sd", 0, Inf)
  if (n_units != as.integer(n_units) || n_weeks != as.integer(n_weeks)) {
    mmm_abort("`n_units` and `n_weeks` must be whole numbers.")
  }
  n_units <- as.integer(n_units)
  n_weeks <- as.integer(n_weeks)
  start_date <- parse_mmm_date(start_date)
  if (length(start_date) != 1L || is.na(start_date)) {
    mmm_abort("`start_date` must be one valid date.")
  }
  had_seed <- exists(".Random.seed", envir = .GlobalEnv, inherits = FALSE)
  old_seed <- if (had_seed) get(".Random.seed", envir = .GlobalEnv) else NULL
  on.exit(restore_seed(seed, had_seed, old_seed), add = TRUE)
  set.seed(as.integer(seed))

  units <- sprintf("unit_%03d", seq_len(n_units))
  weeks <- seq(start_date, by = "week", length.out = n_weeks)
  data <- expand.grid(
    unit_id = units,
    week = weeks,
    KEEP.OUT.ATTRS = FALSE,
    stringsAsFactors = FALSE
  )
  data <- data[order(data$unit_id, data$week), , drop = FALSE]
  n <- nrow(data)
  week_number <- match(data$week, weeks)
  unit_number <- match(data$unit_id, units)
  unit_effects <- stats::rnorm(n_units, sd = 12)
  market_week <- 0.5 * sin(seq_len(n_weeks) * 2 * pi / 26) +
    stats::rnorm(n_weeks, sd = 0.35)

  channel_a <- stats::rpois(n, lambda = 1.4 + 0.2 * (unit_number %% 4))
  channel_a[stats::runif(n) < 0.38] <- 0
  channel_b <- stats::rpois(n, lambda = 0.8 + 0.15 * (week_number %% 5))
  channel_b[stats::runif(n) < 0.52] <- 0
  channel_c <- stats::rbinom(n, size = 3, prob = 0.22 + 0.04 * (unit_number %% 3))
  channel_c[stats::runif(n) < 0.42] <- 0

  group <- data$unit_id
  a_signal <- group_apply_numeric(
    channel_a, group,
    function(x) saturation_log1p(adstock_geometric(x, 0.55))
  )
  b_signal <- group_apply_numeric(
    channel_b, group,
    function(x) saturation_hill(adstock_geometric(x, 0.30), 1.8, 1.2)
  )
  c_signal <- group_apply_numeric(
    channel_c, group,
    function(x) saturation_log1p(adstock_geometric(x, 0.15))
  )
  seasonality <- 7 * sin(week_number * 2 * pi / 52) +
    3 * cos(week_number * 2 * pi / 26)
  market_index <- market_week[week_number]
  outcome <- 110 + unit_effects[unit_number] + 0.06 * week_number + seasonality +
    8.5 * a_signal + 6.5 * b_signal + 3.5 * c_signal +
    5 * market_index + stats::rnorm(n, sd = noise_sd)

  tibble::tibble(
    unit_id = data$unit_id,
    week = as.Date(data$week),
    channel_a = as.numeric(channel_a),
    channel_b = as.numeric(channel_b),
    channel_c = as.numeric(channel_c),
    market_index = as.numeric(market_index),
    outcome = as.numeric(outcome)
  )
}
