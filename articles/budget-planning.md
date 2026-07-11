# Response, ROI, and budget planning

This tutorial turns a fitted model into an auditable planning scenario.
The sequence matters: validate stability first, create response curves
only within observed support, apply explicit costs, and then optimize
under constraints.

Optimization does not convert an associational model into causal
evidence. The result is a scenario conditional on the fitted model,
response transformations, cost assumptions, and available support.

## Fit a compact synthetic example

``` r

library(modularmmm)

panel <- simulate_mmm_data(n_units = 8, n_weeks = 64, seed = 2027)

spec <- mmm_spec(
  outcome = "outcome",
  date = "week",
  id = "unit_id",
  channels = list(
    mmm_channel(
      "channel_a",
      adstock = 0.50,
      saturation = "hill",
      half_saturation = 0.45,
      slope = 1.3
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

fit <- fit_mmm(panel, spec, min_train = 36, assess = 8, skip = 8)
channel_stability(fit)
#> # A tibble: 3 × 7
#>   channel final_estimate fold_mean fold_sd coefficient_cv sign_consistency folds
#>   <chr>            <dbl>     <dbl>   <dbl>          <dbl>            <dbl> <int>
#> 1 channe…          17.8      18.8    0.759         0.0404                1     3
#> 2 channe…           3.55      3.36   0.292         0.0869                1     3
#> 3 channe…           1.92      2.47   0.109         0.0444                1     3
```

If a channel is unstable, investigate it before using its curve in a
budget decision. Sensible options include widening uncertainty, imposing
a conservative cap, holding the channel constant, or excluding it from
allocation.

## Generate response curves

``` r

curves <- response_curves(fit, points = 30)
head(curves)
#> # A tibble: 6 × 8
#>   channel   exposure transformed_exposure incremental_outcome marginal_outcome
#>   <chr>        <dbl>                <dbl>               <dbl>            <dbl>
#> 1 channel_a    0                    0                    0               NA   
#> 2 channel_a    0.166                0.402                7.16            43.3 
#> 3 channel_a    0.331                0.623               11.1             23.9 
#> 4 channel_a    0.497                0.737               13.1             12.3 
#> 5 channel_a    0.662                0.803               14.3              7.10
#> 6 channel_a    0.828                0.845               15.1              4.52
#> # ℹ 3 more variables: observed_max <dbl>, extrapolated <lgl>, curve <chr>

plot_mmm_response(fit, points = 30)
```

![](budget-planning_files/figure-html/unnamed-chunk-2-1.png)

The `extrapolated` flag separates curve points beyond the observed
maximum from points backed by observed exposure. Extrapolated points can
be useful for sensitivity analysis but should not be treated as equally
credible.

## Add transparent cost assumptions

``` r

costs <- c(
  channel_a = 1.0,
  channel_b = 1.2,
  channel_c = 0.8
)

roi <- channel_roi(fit, costs = costs)
head(roi)
#> # A tibble: 3 × 10
#>   channel  raw_exposure modeled_outcome unit_value gross_value cost_per_exposure
#>   <chr>           <dbl>           <dbl>      <dbl>       <dbl>             <dbl>
#> 1 channel…          578           7191.          1       7191.               1  
#> 2 channel…          258            657.          1        657.               1.2
#> 3 channel…          217            417.          1        417.               0.8
#> # ℹ 4 more variables: total_cost <dbl>, roi_ratio <dbl>, net_value <dbl>,
#> #   cost_available <lgl>
```

ROI depends directly on these costs. Use ranges when unit costs are
uncertain, and keep outcome units consistent with the cost units.

## Allocate a scenario budget

``` r

exposure_caps <- vapply(
  c("channel_a", "channel_b", "channel_c"),
  function(channel) as.numeric(stats::quantile(panel[[channel]], 0.9)),
  numeric(1)
)

plan <- optimize_mmm_budget(
  fit,
  budget = 60,
  costs = costs,
  audience = 8,
  min_mroi = 0,
  points = 30,
  max_exposure = exposure_caps
)

budget_summary(plan)
#> # A tibble: 1 × 7
#>   budget spent unused_budget expected_outcome expected_value portfolio_roi
#>    <dbl> <dbl>         <dbl>            <dbl>          <dbl>         <dbl>
#> 1     60  49.6          10.4             189.           189.          3.81
#> # ℹ 1 more variable: min_mroi <dbl>
plan$allocations
#> # A tibble: 3 × 7
#>   channel exposure_per_unit total_exposure expected_outcome expected_value spend
#>   <chr>               <dbl>          <dbl>            <dbl>          <dbl> <dbl>
#> 1 channe…                 3             24            138.           138.   24  
#> 2 channe…                 2             16             35.5           35.5  19.2
#> 3 channe…                 1              8             15.4           15.4   6.4
#> # ℹ 1 more variable: average_roi <dbl>
```

The plan retains allocation steps so a recommendation can be audited.
Budget conservation, exposure caps, marginal-return thresholds, and
unused budget should be checked before any recommendation is used.

``` r

with(
  budget_summary(plan),
  spent + unused_budget - budget
)
#> [1] 0
```

The result should be zero apart from normal floating-point tolerance.

## Stress-test the decision

Repeat the scenario across:

- lower and upper cost estimates;
- conservative and optimistic response assumptions;
- channel caps that reflect operational capacity;
- alternative minimum marginal ROI thresholds;
- models fitted to different rolling windows.

A robust recommendation is one that remains directionally useful across
reasonable assumptions. A fragile optimum is a prompt for more evidence,
not a precise instruction.
