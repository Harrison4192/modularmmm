# Geometric adstock

Applies a recursive carryover transformation where current adstock
equals current exposure plus `decay` times the previous adstock value.

## Usage

``` r
adstock_geometric(x, decay = 0.5, initial = 0)
```

## Arguments

- x:

  Numeric exposure vector in time order. Missing values are treated as
  zero.

- decay:

  Carryover rate in `[0, 1)`.

- initial:

  Adstock value immediately before the first observation.

## Value

A numeric vector with the same length as `x`.

## Examples

``` r
adstock_geometric(c(1, 0, 0), decay = 0.5)
#> [1] 1.00 0.50 0.25
```
