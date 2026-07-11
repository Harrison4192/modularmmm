# Lagged rolling mean

Computes a trailing mean using only observations before the current row.
It is useful for outcome-history controls without leaking the current
outcome.

## Usage

``` r
lagged_rolling_mean(x, window = 4L, fill = 0)
```

## Arguments

- x:

  Numeric vector in time order.

- window:

  Number of prior observations to include.

- fill:

  Value used when no prior observation is available.

## Value

A numeric vector with the same length as `x`.

## Examples

``` r
lagged_rolling_mean(c(10, 20, 30, 40), window = 2)
#> [1]  0 10 15 25
```
