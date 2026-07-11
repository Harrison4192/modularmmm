small_mmm_panel <- function() {
  simulate_mmm_data(n_units = 6, n_weeks = 56, seed = 410)
}

small_mmm_spec <- function() {
  mmm_spec(
    outcome = "outcome",
    date = "week",
    id = "unit_id",
    channels = list(
      mmm_channel(
        "channel_a",
        adstock = 0.45,
        saturation = "hill",
        half_saturation = 0.45,
        slope = 1.2
      ),
      mmm_channel(
        "channel_b",
        adstock = 0.20,
        saturation = "log1p"
      ),
      mmm_channel("channel_c")
    ),
    controls = "market_index"
  )
}

small_mmm_fit <- local({
  cached <- NULL
  function() {
    if (is.null(cached)) {
      cached <<- fit_mmm(
        small_mmm_panel(),
        small_mmm_spec(),
        min_train = 32,
        assess = 8,
        skip = 8
      )
    }
    cached
  }
})
