test_that("validation returns an inspectable report", {
  panel <- simulate_mmm_data(n_units = 3, n_weeks = 24, seed = 11)
  spec <- mmm_spec(
    outcome = "outcome",
    date = "week",
    id = "unit_id",
    channels = list(mmm_channel("channel_a"))
  )

  result <- validate_mmm_data(panel, spec)
  expect_s3_class(result, "mmm_validation")
  expect_named(result, c("check", "status", "detail"))
  expect_false(any(result$status == "fail"))
})

test_that("validation reports missing fields and duplicate panel keys", {
  panel <- simulate_mmm_data(n_units = 3, n_weeks = 24, seed = 12)
  spec <- mmm_spec(
    outcome = "outcome",
    date = "week",
    id = "unit_id",
    channels = list(mmm_channel("channel_a"))
  )

  missing <- validate_mmm_data(
    panel[, setdiff(names(panel), "channel_a")],
    spec
  )
  duplicate <- validate_mmm_data(rbind(panel, panel[1, ]), spec)

  expect_true(any(missing$status == "fail"))
  expect_match(
    missing$detail[missing$check == "required_columns"],
    "channel_a"
  )
  expect_equal(
    duplicate$status[duplicate$check == "unique_panel_keys"],
    "fail"
  )
})

test_that("panel completion is explicit and preserves missing outcomes", {
  panel <- data.frame(
    unit_id = c("unit_1", "unit_1", "unit_2", "unit_2"),
    week = as.Date("2025-01-06") + 7 * c(0, 2, 0, 1),
    channel_a = c(2, 4, 1, 3),
    outcome = c(10, 12, 8, 9)
  )

  completed <- complete_mmm_panel(
    panel,
    id = "unit_id",
    date = "week",
    fill = "channel_a",
    outcome = "outcome"
  )

  expect_equal(nrow(completed), 6)
  expect_identical(order(completed$unit_id, completed$week), seq_len(6))

  inserted <- !paste(completed$unit_id, completed$week) %in%
    paste(panel$unit_id, panel$week)
  expect_true(all(completed$channel_a[inserted] == 0))
  expect_true(all(is.na(completed$outcome[inserted])))
})

test_that("outcome controls are lagged within unit", {
  panel <- data.frame(
    unit_id = rep(c("unit_1", "unit_2"), each = 6),
    week = rep(as.Date("2025-01-06") + 7 * 0:5, 2),
    outcome = c(1:6, 11:16)
  )

  enriched <- add_outcome_controls(
    panel,
    outcome = "outcome",
    date = "week",
    id = "unit_id",
    windows = c(2, 3),
    lags = 1,
    fill = NA_real_
  )

  expect_true(all(c("outcome_lag_1", "outcome_roll_2", "outcome_roll_3") %in%
    names(enriched)))
  expect_true(is.na(enriched$outcome_lag_1[[1]]))
  expect_equal(enriched$outcome_lag_1[2:6], 1:5)
  expect_true(is.na(enriched$outcome_lag_1[[7]]))
  expect_equal(enriched$outcome_lag_1[8:12], 11:15)
})

test_that("channel carryover resets at panel-unit boundaries", {
  panel <- data.frame(
    unit_id = rep(c("unit_1", "unit_2"), each = 2),
    week = rep(as.Date("2025-01-06") + 7 * 0:1, 2),
    channel_a = c(1, 0, 2, 0),
    outcome = c(5, 5, 7, 7)
  )
  spec <- mmm_spec(
    outcome = "outcome",
    date = "week",
    id = "unit_id",
    channels = mmm_channel("channel_a", adstock = 0.5),
    fixed_effects = FALSE,
    trend = FALSE,
    seasonality = "none"
  )

  prepared <- prepare_mmm_data(panel, spec)

  expect_equal(prepared$mmm_channel__channel_a, c(1, 0.5, 2, 1))
})
