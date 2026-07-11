test_that("plotting helpers return ggplot objects", {
  fit <- small_mmm_fit()
  expect_s3_class(plot_mmm_fit(fit), "ggplot")
  expect_s3_class(plot_mmm_contributions(fit), "ggplot")
  expect_s3_class(plot_mmm_response(fit, points = 10), "ggplot")
})

test_that("the standard workflow composes core evidence modules", {
  fit <- run_mmm(
    small_mmm_panel(),
    small_mmm_spec(),
    min_train = 32,
    assess = 8,
    skip = 8
  )

  expect_s3_class(fit, "modular_mmm")
  expect_s3_class(collect_metrics(fit), "data.frame")
  expect_s3_class(channel_stability(fit), "data.frame")
  expect_s3_class(channel_contributions(fit), "data.frame")
})
