# Package index

## Synthetic data and specifications

Create reproducible examples and declare a model.

- [`simulate_mmm_data()`](https://harrison4192.github.io/modularmmm/reference/simulate_mmm_data.md)
  : Simulate neutral marketing mix data
- [`mmm_channel()`](https://harrison4192.github.io/modularmmm/reference/mmm_channel.md)
  : Define a marketing channel
- [`mmm_spec()`](https://harrison4192.github.io/modularmmm/reference/mmm_spec.md)
  : Define a modular MMM specification

## Data preparation

Validate and prepare panel data without hidden mutations.

- [`validate_mmm_data()`](https://harrison4192.github.io/modularmmm/reference/validate_mmm_data.md)
  : Validate an MMM data contract
- [`complete_mmm_panel()`](https://harrison4192.github.io/modularmmm/reference/complete_mmm_panel.md)
  : Complete a panel across regular periods
- [`add_outcome_controls()`](https://harrison4192.github.io/modularmmm/reference/add_outcome_controls.md)
  : Add leakage-safe outcome history controls
- [`prepare_mmm_data()`](https://harrison4192.github.io/modularmmm/reference/prepare_mmm_data.md)
  : Prepare model-ready MMM data

## Transformations

Reusable carryover, saturation, lag, and rolling features.

- [`adstock_geometric()`](https://harrison4192.github.io/modularmmm/reference/adstock_geometric.md)
  : Geometric adstock
- [`saturation_hill()`](https://harrison4192.github.io/modularmmm/reference/saturation_hill.md)
  : Hill saturation transformation
- [`saturation_log1p()`](https://harrison4192.github.io/modularmmm/reference/saturation_log1p.md)
  : Logarithmic saturation transformation
- [`lagged_rolling_mean()`](https://harrison4192.github.io/modularmmm/reference/lagged_rolling_mean.md)
  : Lagged rolling mean

## Validation and modeling

Rolling folds, model fitting, prediction, and performance metrics.

- [`rolling_origin_folds()`](https://harrison4192.github.io/modularmmm/reference/rolling_origin_folds.md)
  : Rolling-origin time folds
- [`fit_mmm()`](https://harrison4192.github.io/modularmmm/reference/fit_mmm.md)
  : Fit a modular marketing mix model
- [`predict(`*`<modular_mmm>`*`)`](https://harrison4192.github.io/modularmmm/reference/predict.modular_mmm.md)
  : Predict from a modular MMM fit
- [`summary(`*`<modular_mmm>`*`)`](https://harrison4192.github.io/modularmmm/reference/summary.modular_mmm.md)
  : Summarize a modular MMM fit
- [`model_metrics()`](https://harrison4192.github.io/modularmmm/reference/model_metrics.md)
  : Regression metrics
- [`collect_metrics()`](https://harrison4192.github.io/modularmmm/reference/collect_metrics.md)
  : Collect training and validation metrics
- [`compare_mmm_specs()`](https://harrison4192.github.io/modularmmm/reference/compare_mmm_specs.md)
  : Compare alternative model specifications

## Channel evidence

Stability, contribution, response, and return diagnostics.

- [`channel_stability()`](https://harrison4192.github.io/modularmmm/reference/channel_stability.md)
  : Channel coefficient stability across rolling folds
- [`channel_contributions()`](https://harrison4192.github.io/modularmmm/reference/channel_contributions.md)
  : Channel contribution summary
- [`decompose_mmm()`](https://harrison4192.github.io/modularmmm/reference/decompose_mmm.md)
  : Decompose fitted values into model-matrix contributions
- [`term_contributions()`](https://harrison4192.github.io/modularmmm/reference/term_contributions.md)
  : Aggregate contribution by model term
- [`response_curves()`](https://harrison4192.github.io/modularmmm/reference/response_curves.md)
  : Build channel response curves
- [`channel_roi()`](https://harrison4192.github.io/modularmmm/reference/channel_roi.md)
  : Summarize modeled channel return on investment
- [`frequency_recommendations()`](https://harrison4192.github.io/modularmmm/reference/frequency_recommendations.md)
  : Exposure planning thresholds from response curves

## Budget planning

Allocate a scenario budget under explicit constraints.

- [`optimize_mmm_budget()`](https://harrison4192.github.io/modularmmm/reference/optimize_mmm_budget.md)
  : Optimize a budget with sequential marginal-return tranches
- [`budget_summary()`](https://harrison4192.github.io/modularmmm/reference/budget_summary.md)
  : Extract budget-plan summary

## Visualization

- [`plot_mmm_fit()`](https://harrison4192.github.io/modularmmm/reference/plot_mmm_fit.md)
  : Plot observed and fitted outcome over time
- [`plot_mmm_contributions()`](https://harrison4192.github.io/modularmmm/reference/plot_mmm_contributions.md)
  : Plot modeled channel contributions
- [`plot_mmm_response()`](https://harrison4192.github.io/modularmmm/reference/plot_mmm_response.md)
  : Plot modeled channel response curves

## Workflow

Run the standard modules together.

- [`run_mmm()`](https://harrison4192.github.io/modularmmm/reference/run_mmm.md)
  : Run the standard MMM workflow
