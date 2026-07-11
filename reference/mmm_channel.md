# Define a marketing channel

A channel specification separates the source column from the
transformations used by the model. This makes it possible to compare
alternative carryover, lag, and saturation assumptions without rewriting
the model pipeline.

## Usage

``` r
mmm_channel(
  name,
  variable = name,
  adstock = 0,
  saturation = c("none", "log1p", "hill"),
  half_saturation = NULL,
  slope = 1,
  lag = 0L,
  cost_per_exposure = NA_real_
)
```

## Arguments

- name:

  Stable, human-readable channel name.

- variable:

  Source column containing exposure. Defaults to `name`.

- adstock:

  Geometric carryover rate in `[0, 1)`.

- saturation:

  One of `"none"`, `"log1p"`, or `"hill"`.

- half_saturation:

  Positive Hill half-saturation value. When omitted for a Hill channel,
  [`fit_mmm()`](https://harrison4192.github.io/modularmmm/reference/fit_mmm.md)
  estimates a reproducible starting value from the observed positive
  exposure distribution.

- slope:

  Positive Hill slope.

- lag:

  Non-negative number of periods to lag exposure before carryover.

- cost_per_exposure:

  Optional planning cost for one raw exposure unit.

## Value

An object of class `mmm_channel`.

## Examples

``` r
mmm_channel("channel_a", adstock = 0.4, saturation = "log1p")
#> <mmm_channel> channel_a (variable=channel_a, lag=0, adstock=0.4,
#> saturation=log1p)
```
