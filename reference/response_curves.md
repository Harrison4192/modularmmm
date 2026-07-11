# Build channel response curves

Curves show the modeled main-effect response for each channel. Explicit
interaction terms are held at zero, so interactions should be inspected
separately with
[`term_contributions()`](https://harrison4192.github.io/modularmmm/reference/term_contributions.md).

## Usage

``` r
response_curves(object, points = 51L, max_exposure = NULL, steady_state = TRUE)
```

## Arguments

- object:

  A `modular_mmm` object.

- points:

  Number of exposure grid points per channel.

- max_exposure:

  Optional scalar or named channel vector. By default the grid extends
  slightly past each observed 95th percentile.

- steady_state:

  If `TRUE`, interpret exposure as a repeated per-period level and apply
  its geometric steady state. If `FALSE`, show a one-period pulse.

## Value

A tibble with raw exposure, transformed exposure, modeled incremental
outcome, marginal outcome, and an extrapolation flag.
