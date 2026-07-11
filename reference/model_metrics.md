# Regression metrics

Regression metrics

## Usage

``` r
model_metrics(actual, predicted)
```

## Arguments

- actual:

  Observed numeric outcome.

- predicted:

  Predicted numeric outcome.

## Value

A one-row tibble containing RMSE, MAE, R-squared, mean-normalized RMSE,
and the number of complete pairs.

## Examples

``` r
model_metrics(c(1, 2, 3), c(1.1, 1.9, 3.2))
#> # A tibble: 1 × 5
#>    rmse   mae    r2 nrmse_mean     n
#>   <dbl> <dbl> <dbl>      <dbl> <int>
#> 1 0.141 0.133  0.97     0.0707     3
```
