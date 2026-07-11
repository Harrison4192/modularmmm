test_that("rolling-origin folds keep assessment periods in the future", {
  panel <- simulate_mmm_data(n_units = 2, n_weeks = 32, seed = 201)
  folds <- rolling_origin_folds(
    panel,
    date = "week",
    min_train = 16,
    assess = 4,
    skip = 4
  )

  expect_s3_class(folds, "modular_mmm_folds")
  expect_gt(length(folds), 1)

  for (fold in folds) {
    expect_lt(fold$train_end, fold$test_start)
    expect_false(any(fold$train %in% fold$test))
    expect_true(all(panel$week[fold$train] <= fold$train_end))
    expect_true(all(panel$week[fold$test] >= fold$test_start))
  }
})

test_that("model metrics are correct for known predictions", {
  metrics <- model_metrics(c(1, 2, 4, 8), c(1, 2, 4, 8))

  expect_named(metrics, c("rmse", "mae", "r2", "nrmse_mean", "n"))
  expect_equal(metrics$rmse, 0)
  expect_equal(metrics$mae, 0)
  expect_equal(metrics$r2, 1)
  expect_equal(metrics$n, 4)

  partial <- model_metrics(c(1, 2, NA, 4), c(1, 3, 9, NA))
  expect_equal(partial$n, 2)
})

test_that("fitted models predict new and training rows", {
  panel <- small_mmm_panel()
  fit <- small_mmm_fit()

  expect_s3_class(fit, "modular_mmm")

  fitted <- predict(fit)
  held <- predict(fit, newdata = panel[1:12, ])

  expect_type(fitted, "double")
  expect_length(fitted, nrow(panel))
  expect_true(all(is.finite(fitted)))
  expect_length(held, 12)
  expect_true(all(is.finite(held)))

  summary_fit <- summary(fit)
  expect_s3_class(summary_fit, "summary.modular_mmm")
})
