test_that("synthetic panels are reproducible and well formed", {
  first <- simulate_mmm_data(n_units = 4, n_weeks = 20, seed = 99)
  second <- simulate_mmm_data(n_units = 4, n_weeks = 20, seed = 99)
  changed <- simulate_mmm_data(n_units = 4, n_weeks = 20, seed = 100)

  expect_s3_class(first, "data.frame")
  expect_identical(first, second)
  expect_false(identical(first, changed))
  expect_equal(nrow(first), 80)
  expect_named(
    first,
    c(
      "unit_id", "week", "channel_a", "channel_b", "channel_c",
      "outcome", "market_index"
    ),
    ignore.order = TRUE
  )
  expect_s3_class(first$week, "Date")
  expect_true(all(first$channel_a >= 0))
  expect_true(all(first$channel_b >= 0))
  expect_true(all(first$channel_c >= 0))
  expect_true(all(is.finite(first$outcome)))

  ordering <- order(first$unit_id, first$week)
  expect_identical(ordering, seq_len(nrow(first)))
})

test_that("simulation preserves the caller's random-number state", {
  set.seed(731)
  before <- .Random.seed

  invisible(simulate_mmm_data(n_units = 2, n_weeks = 12, seed = 55))

  expect_identical(.Random.seed, before)
})

test_that("synthetic panel dimensions are validated", {
  expect_error(simulate_mmm_data(n_units = 0, n_weeks = 20))
  expect_error(simulate_mmm_data(n_units = 2, n_weeks = 1))
  expect_error(simulate_mmm_data(n_units = 2.5, n_weeks = 20))
})

test_that("channel and model specifications expose assumptions", {
  channel <- mmm_channel(
    "channel_a",
    adstock = 0.5,
    saturation = "hill",
    half_saturation = 0.4,
    slope = 1.5
  )
  expect_s3_class(channel, "mmm_channel")

  spec <- mmm_spec(
    outcome = "outcome",
    date = "week",
    id = "unit_id",
    channels = list(channel),
    controls = "market_index",
    lambda = 0.2
  )
  expect_s3_class(spec, "mmm_spec")
  expect_equal(spec$outcome, "outcome")
  expect_equal(spec$id, "unit_id")
  expect_equal(spec$date, "week")
})

test_that("invalid channel assumptions fail early", {
  expect_error(mmm_channel("channel_a", adstock = -0.1))
  expect_error(mmm_channel("channel_a", adstock = 1.1))
  expect_error(mmm_channel("channel_a", saturation = "unknown"))
  expect_error(
    mmm_channel("channel_a", saturation = "hill", half_saturation = 0)
  )
})
