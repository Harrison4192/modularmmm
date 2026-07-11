# Channel contribution summary

Channel contribution summary

## Usage

``` r
channel_contributions(object, newdata = NULL, by = NULL)
```

## Arguments

- object:

  A `modular_mmm` object.

- newdata:

  Optional new data.

- by:

  Optional grouping columns in the prepared data.

## Value

A tibble with signed and positive-only contribution shares. Explicit
interaction terms remain available through
[`term_contributions()`](https://harrison4192.github.io/modularmmm/reference/term_contributions.md)
and are not arbitrarily split between channels.
