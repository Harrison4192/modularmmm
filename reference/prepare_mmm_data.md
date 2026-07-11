# Prepare model-ready MMM data

Applies each channel's lag, adstock, and saturation settings within
panel units and creates the internal trend, seasonality, and
fixed-effect columns.

## Usage

``` r
prepare_mmm_data(data, spec)
```

## Arguments

- data:

  A data frame.

- spec:

  A
  [`mmm_spec()`](https://harrison4192.github.io/modularmmm/reference/mmm_spec.md)
  object.

## Value

A tibble with transformed channel terms. The resolved specification is
stored in the `mmm_spec` attribute.
