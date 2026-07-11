# modularmmm

[![R-CMD-check](https://github.com/harrison4192/modularmmm/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/harrison4192/modularmmm/actions/workflows/R-CMD-check.yaml)
[![pkgdown](https://github.com/harrison4192/modularmmm/actions/workflows/pkgdown.yaml/badge.svg)](https://github.com/harrison4192/modularmmm/actions/workflows/pkgdown.yaml)

`modularmmm` is a public, generic R toolkit for building modular media
mix models from panel or time-series data. It keeps data preparation,
carryover and saturation transforms, rolling validation, model
diagnostics, contribution analysis, response curves, ROI scenarios, and
constrained budget planning in separate components that can be inspected
and replaced.

The package is decision-oriented, but its outputs are **associational
planning evidence, not causal proof**. Budget plans should be
stress-tested and validated with experiments or other credible
identification strategies before material decisions are made.

Every example and tutorial uses generated data with neutral field names.
No external datasets are required.

## What is included

- Reproducible synthetic panel data for examples and tests.
- Explicit channel specifications for geometric adstock and saturation.
- Panel completion, outcome controls, lags, and rolling features.
- Rolling-origin validation and out-of-sample model metrics.
- Channel stability, contribution, response, and ROI diagnostics.
- Budget optimization with explicit costs, support caps, and an
  auditable allocation trail.
- Plotting helpers and an end-to-end workflow for a useful first pass.

## Installation

Install the development version from GitHub:

``` r

# install.packages("pak")
pak::pak("harrison4192/modularmmm")
```

## A complete synthetic example

``` r

library(modularmmm)

panel <- simulate_mmm_data(
  n_units = 12,
  n_weeks = 80,
  seed = 2026
)

channels <- list(
  mmm_channel(
    "channel_a",
    adstock = 0.55,
    saturation = "hill",
    half_saturation = 0.45,
    slope = 1.4
  ),
  mmm_channel(
    "channel_b",
    adstock = 0.25,
    saturation = "log1p"
  ),
  mmm_channel(
    "channel_c",
    adstock = 0,
    saturation = "none"
  )
)

spec <- mmm_spec(
  outcome = "outcome",
  id = "unit_id",
  date = "week",
  channels = channels,
  controls = "market_index"
)

fit <- run_mmm(
  panel,
  spec,
  min_train = 48,
  assess = 8,
  skip = 8
)

costs <- c(channel_a = 1.0, channel_b = 1.2, channel_c = 0.8)

collect_metrics(fit)
channel_stability(fit)
channel_roi(fit, costs = costs)

plan <- optimize_mmm_budget(
  fit,
  budget = 250,
  costs = costs,
  audience = 12,
  min_mroi = 0
)
budget_summary(plan)
```

The same modules can be used independently when a project needs a custom
data pipeline, model, validation design, or decision rule.

## A responsible workflow

1.  Define the decision and acceptable uncertainty before fitting a
    model.
2.  Validate panel keys, time coverage, missingness, and spend support.
3.  Choose transforms from domain knowledge and test reasonable
    alternatives.
4.  Prefer rolling out-of-sample evidence over training fit alone.
5.  Inspect stability, signs, support, and sensitivity before reading
    ROI.
6.  Treat optimization as a scenario under stated assumptions and
    constraints.
7.  Validate important recommendations prospectively.

See the [getting-started
tutorial](https://harrison4192.github.io/modularmmm/articles/getting-started.html)
and the [budget-planning
tutorial](https://harrison4192.github.io/modularmmm/articles/budget-planning.html)
for reproducible examples.

## Development

Contributions are welcome. Please read
[CONTRIBUTING.md](https://harrison4192.github.io/modularmmm/CONTRIBUTING.md)
and run the public-content check before opening a pull request:

``` r

source("tools/check-public-content.R", echo = TRUE)
```

## License

MIT.
