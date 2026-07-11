# Compare alternative model specifications

Compare alternative model specifications

## Usage

``` r
compare_mmm_specs(data, specs, ...)
```

## Arguments

- data:

  Shared input data.

- specs:

  Named list of
  [`mmm_spec()`](https://harrison4192.github.io/modularmmm/reference/mmm_spec.md)
  objects.

- ...:

  Arguments forwarded to
  [`fit_mmm()`](https://harrison4192.github.io/modularmmm/reference/fit_mmm.md).

## Value

An `mmm_spec_comparison` containing `ranking` and `fits`.
