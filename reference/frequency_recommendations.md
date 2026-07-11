# Exposure planning thresholds from response curves

Exposure planning thresholds from response curves

## Usage

``` r
frequency_recommendations(object, marginal_fraction = 0.8, points = 101L)
```

## Arguments

- object:

  A `modular_mmm` object.

- marginal_fraction:

  Fraction of peak marginal response used to mark the beginning of
  diminishing returns.

- points:

  Response-curve resolution.

## Value

A channel-level planning tibble. Thresholds are diagnostics, not causal
spending rules.
