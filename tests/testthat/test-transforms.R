test_that("geometric adstock has transparent carryover", {
  x <- c(1, 2, 0, 4)

  expect_equal(adstock_geometric(x, decay = 0), x)
  expect_equal(
    adstock_geometric(x, decay = 0.5),
    c(1, 2.5, 1.25, 4.625)
  )
  expect_length(adstock_geometric(x, decay = 0.5), length(x))
})

test_that("geometric adstock validates decay and exposures", {
  expect_error(adstock_geometric(1:3, decay = -0.01))
  expect_error(adstock_geometric(1:3, decay = 1.01))
})

test_that("saturation functions are monotone and bounded where expected", {
  x <- c(0, 0.5, 1, 2, 10)
  hill <- saturation_hill(x, half_saturation = 1, slope = 1)

  expect_equal(hill, x / (1 + x))
  expect_true(all(diff(hill) >= 0))
  expect_true(all(hill >= 0 & hill <= 1))
  expect_equal(saturation_log1p(x), log1p(x))

  expect_error(saturation_hill(x, half_saturation = 0))
  expect_error(saturation_hill(x, half_saturation = 1, slope = 0))
  expect_equal(saturation_log1p(c(1, -1)), c(log(2), 0))
})

test_that("rolling outcome features do not use the current or future value", {
  x <- c(2, 4, 6, 8, 10, 12)
  baseline <- lagged_rolling_mean(x, window = 3, fill = NA_real_)
  changed <- lagged_rolling_mean(
    c(x[-length(x)], 999),
    window = 3,
    fill = NA_real_
  )

  expect_true(is.na(baseline[[1]]))
  expect_equal(baseline[-length(baseline)], changed[-length(changed)])
  expect_equal(tail(baseline, 1), mean(c(6, 8, 10)))
  expect_error(lagged_rolling_mean(x, window = 0))
})
