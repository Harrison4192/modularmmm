test_that("channel stability covers every modeled channel", {
  stability <- channel_stability(small_mmm_fit())

  expect_named(
    stability,
    c(
      "channel", "final_estimate", "fold_mean", "fold_sd",
      "coefficient_cv", "sign_consistency", "folds"
    )
  )
  expect_setequal(
    stability$channel,
    c("channel_a", "channel_b", "channel_c")
  )
  expect_true(all(stability$sign_consistency >= 0 &
    stability$sign_consistency <= 1))
  expect_true(all(stability$folds > 0))
})

test_that("channel contributions retain panel keys", {
  contributions <- channel_contributions(
    small_mmm_fit(),
    by = c("unit_id", "week")
  )

  expect_true(all(c(
    "unit_id", "week", "channel", "contribution"
  ) %in% names(contributions)))
  expect_setequal(
    unique(contributions$channel),
    c("channel_a", "channel_b", "channel_c")
  )
  expect_true(all(is.finite(contributions$contribution)))
})

test_that("model decomposition reconciles exactly to prediction", {
  fit <- small_mmm_fit()
  decomposition <- decompose_mmm(fit)
  recomposed <- decomposition$.intercept + rowSums(as.data.frame(
    decomposition[, fit$matrix_columns, drop = FALSE]
  ))

  expect_equal(
    as.numeric(decomposition$.prediction),
    as.numeric(recomposed),
    tolerance = 1e-10
  )
  expect_equal(
    as.numeric(decomposition$.prediction),
    as.numeric(predict(fit)),
    tolerance = 1e-10
  )
})

test_that("response and ROI tables remain channel explicit", {
  curves <- response_curves(small_mmm_fit(), points = 15)

  expect_true(all(c(
    "channel", "exposure", "transformed_exposure", "incremental_outcome",
    "marginal_outcome", "observed_max", "extrapolated", "curve"
  ) %in% names(curves)))
  expect_equal(nrow(curves), 45)
  expect_setequal(
    unique(curves$channel),
    c("channel_a", "channel_b", "channel_c")
  )

  roi <- channel_roi(
    small_mmm_fit(),
    costs = c(channel_a = 1.0, channel_b = 1.2, channel_c = 0.8)
  )
  expect_true(all(c(
    "channel", "raw_exposure", "modeled_outcome", "unit_value",
    "gross_value", "cost_per_exposure", "total_cost", "roi_ratio",
    "net_value", "cost_available"
  ) %in% names(roi)))
  expect_true(all(roi$total_cost >= 0))

  missing_costs <- channel_roi(small_mmm_fit())
  expect_false(any(missing_costs$cost_available))

  zero_cost <- channel_roi(
    small_mmm_fit(),
    costs = c(channel_a = 0, channel_b = 1, channel_c = 1)
  )
  expect_equal(zero_cost$total_cost[zero_cost$channel == "channel_a"], 0)
  expect_true(is.na(zero_cost$roi_ratio[zero_cost$channel == "channel_a"]))
})

test_that("budget plans conserve the scenario budget", {
  costs <- c(channel_a = 1.0, channel_b = 1.2, channel_c = 0.8)

  plan <- optimize_mmm_budget(
    small_mmm_fit(),
    budget = 100,
    costs = costs,
    audience = 6,
    min_mroi = 0,
    points = 20
  )
  summary <- budget_summary(plan)

  expect_s3_class(plan, "mmm_budget_plan")
  expect_named(
    summary,
    c(
      "budget", "spent", "unused_budget", "expected_outcome",
      "expected_value", "portfolio_roi", "min_mroi"
    )
  )
  expect_equal(
    summary$spent + summary$unused_budget,
    summary$budget,
    tolerance = 1e-8
  )
  expect_true(all(plan$allocations$spend >= 0))
  expect_lte(sum(plan$allocations$spend), 100 + 1e-8)

  partial <- optimize_mmm_budget(
    small_mmm_fit(),
    budget = 0.001,
    costs = costs,
    audience = 6,
    min_mroi = 0,
    points = 20
  )
  expect_equal(nrow(partial$steps), 1)
  expect_gt(partial$steps$fraction, 0)
  expect_lt(partial$steps$fraction, 1)
  expect_equal(partial$summary$spent, 0.001, tolerance = 1e-10)

  capped <- optimize_mmm_budget(
    small_mmm_fit(),
    budget = 100,
    costs = costs,
    audience = 6,
    min_mroi = 0,
    points = 20,
    max_exposure = c(channel_a = 0.5, channel_b = 0.4, channel_c = 0.3)
  )
  caps <- c(channel_a = 0.5, channel_b = 0.4, channel_c = 0.3)
  expect_true(all(capped$allocations$exposure_per_unit <=
    caps[capped$allocations$channel] + 1e-10))

  expect_error(
    optimize_mmm_budget(
      small_mmm_fit(),
      budget = 10,
      costs = c(channel_a = 0, channel_b = 1, channel_c = 1)
    ),
    "positive cost"
  )
})
