# Getting started with modularmmm

`modularmmm` separates an MMM workflow into small pieces: synthetic
data, validation, transformation, rolling validation, model fitting,
channel evidence, and decision scenarios. This tutorial runs the
standard path with generated weekly panel data.

The estimates in this tutorial are associational. They demonstrate the
package workflow; they do not establish that changing a channel causes
the estimated change in the outcome.

## Generate a reproducible panel

``` r

library(modularmmm)

panel <- simulate_mmm_data(
  n_units = 8,
  n_weeks = 64,
  seed = 2026
)

head(panel)
#> # A tibble: 6 × 7
#>   unit_id  week       channel_a channel_b channel_c market_index outcome
#>   <chr>    <date>         <dbl>     <dbl>     <dbl>        <dbl>   <dbl>
#> 1 unit_001 2022-01-03         3         5         0       0.159     140.
#> 2 unit_001 2022-01-10         0         1         3       0.0665    131.
#> 3 unit_001 2022-01-17         0         0         1       0.189     132.
#> 4 unit_001 2022-01-24         2         0         0       0.156     134.
#> 5 unit_001 2022-01-31         0         0         0       0.390     139.
#> 6 unit_001 2022-02-07         0         0         0       0.417     122.
```

The synthetic panel has one row per `unit_id` and `week`, three
non-negative channel columns, an `outcome`, and a `market_index`
control. The same seed always produces the same data.

## Declare channel behavior

Each channel can have its own carryover and saturation assumptions.

``` r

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
  controls = "market_index",
  lambda = 0.1
)

spec
#> 
#> ── modularmmm specification ──
#> 
#> Outcome: outcome
#> Time: week
#> Panel unit: unit_id
#> Channels: channel_a, channel_b, channel_c
#> Controls: market_index
#> Penalty: lambda=0.1, alpha=0
```

`adstock` is the geometric decay from one week to the next. A value of
zero means no carryover. Hill saturation uses `half_saturation` and
`slope` to describe a bounded response shape; `log1p` is a simpler
diminishing-return transform.

## Validate and prepare explicitly

``` r

validate_mmm_data(panel, spec)
#> # A tibble: 9 × 3
#>   check                status detail                                     
#>   <chr>                <chr>  <chr>                                      
#> 1 required_columns     pass   7 required columns are present             
#> 2 valid_dates          pass   all dates are valid                        
#> 3 unique_panel_keys    pass   unit-period keys are unique                
#> 4 finite_outcome       pass   outcome is finite                          
#> 5 time_support         pass   64 distinct periods                        
#> 6 channel_channel_a    pass   channel_a: 0 missing/non-finite; 0 negative
#> 7 channel_channel_b    pass   channel_b: 0 missing/non-finite; 0 negative
#> 8 channel_channel_c    pass   channel_c: 0 missing/non-finite; 0 negative
#> 9 control_market_index pass   market_index has 0 missing values
#> 0 failures; 0 warnings

prepared <- prepare_mmm_data(panel, spec)
head(prepared)
#> # A tibble: 6 × 13
#>   unit_id  week       channel_a channel_b channel_c market_index outcome
#>   <chr>    <date>         <dbl>     <dbl>     <dbl>        <dbl>   <dbl>
#> 1 unit_001 2022-01-03         3         5         0       0.159     140.
#> 2 unit_001 2022-01-10         0         1         3       0.0665    131.
#> 3 unit_001 2022-01-17         0         0         1       0.189     132.
#> 4 unit_001 2022-01-24         2         0         0       0.156     134.
#> 5 unit_001 2022-01-31         0         0         0       0.390     139.
#> 6 unit_001 2022-02-07         0         0         0       0.417     122.
#> # ℹ 6 more variables: mmm_channel__channel_a <dbl>,
#> #   mmm_channel__channel_b <dbl>, mmm_channel__channel_c <dbl>,
#> #   mmm_trend <dbl>, mmm_month <fct>, mmm_id <fct>
```

Use
[`complete_mmm_panel()`](https://harrison4192.github.io/modularmmm/reference/complete_mmm_panel.md)
before fitting if unit-week combinations are missing. Columns explicitly
supplied through `fill` are set to zero on newly created rows, but the
function does not invent missing outcomes.
[`add_outcome_controls()`](https://harrison4192.github.io/modularmmm/reference/add_outcome_controls.md)
creates lagged-only outcome features when that assumption is appropriate
for the application.

## Fit with rolling-origin validation

``` r

fit <- fit_mmm(panel, spec, min_train = 36, assess = 8, skip = 8)
summary(fit)
#> 
#> ── modular MMM summary ──
#> 
#> 512 rows across 64 periods
#> # A tibble: 2 × 6
#>   sample              rmse   mae    r2 nrmse_mean     n
#>   <chr>              <dbl> <dbl> <dbl>      <dbl> <int>
#> 1 training            5.71  4.49 0.829     0.0490   512
#> 2 rolling validation  8.85  7.03 0.652     0.0771   192
```

Every assessment window follows its training window in time. That
ordering is important: future observations never train a model used to
predict the past.

``` r

fit_metrics <- model_metrics(panel$outcome, predict(fit))
fit_metrics
#> # A tibble: 1 × 5
#>    rmse   mae    r2 nrmse_mean     n
#>   <dbl> <dbl> <dbl>      <dbl> <int>
#> 1  5.71  4.49 0.829     0.0490   512

plot_mmm_fit(fit)
```

![](getting-started_files/figure-html/unnamed-chunk-5-1.png)

Training fit is useful for orientation, while the fold metrics in
`summary(fit)` are the stronger check of generalization.

## Build channel evidence

``` r

stability <- channel_stability(fit)
stability
#> # A tibble: 3 × 7
#>   channel final_estimate fold_mean fold_sd coefficient_cv sign_consistency folds
#>   <chr>            <dbl>     <dbl>   <dbl>          <dbl>            <dbl> <int>
#> 1 channe…          17.6      16.8   0.424          0.0253                1     3
#> 2 channe…           2.60      2.87  0.219          0.0763                1     3
#> 3 channe…           1.93      1.93  0.0767         0.0398                1     3

contributions <- channel_contributions(fit)
head(contributions)
#> # A tibble: 3 × 5
#>   channel   contribution share_of_net positive_contribution share_of_positive
#>   <chr>            <dbl>        <dbl>                 <dbl>             <dbl>
#> 1 channel_a        7344.       0.881                  7344.            0.881 
#> 2 channel_b         509.       0.0610                  509.            0.0610
#> 3 channel_c         480.       0.0577                  480.            0.0577

plot_mmm_contributions(fit)
```

![](getting-started_files/figure-html/unnamed-chunk-6-1.png)

Stability and contribution are complementary. A large contribution is
not a strong planning signal when estimates change sign or magnitude
across time folds. Review both before creating response or ROI
scenarios.

## What to validate next

A production analysis should add domain-specific checks:

- compare plausible transform settings rather than selecting only the
  best fit;
- inspect channel overlap and the amount of observed support behind each
  curve;
- stress-test costs, constraints, and uncertain coefficients;
- check whether important omitted events could explain the same outcome
  pattern;
- validate material recommendations with prospective experiments where
  feasible.

The [budget-planning
tutorial](https://harrison4192.github.io/modularmmm/articles/budget-planning.md)
continues from model evidence to constrained allocation scenarios.
