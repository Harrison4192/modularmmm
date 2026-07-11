# Summarize modeled channel return on investment

Summarize modeled channel return on investment

## Usage

``` r
channel_roi(object, unit_value = 1, costs = NULL)
```

## Arguments

- object:

  A `modular_mmm` object.

- unit_value:

  Monetary or business value of one outcome unit.

- costs:

  Optional scalar or named vector of raw exposure costs. When omitted,
  costs stored in
  [`mmm_channel()`](https://harrison4192.github.io/modularmmm/reference/mmm_channel.md)
  are used.

## Value

A channel-level ROI tibble. Missing costs remain explicit rather than
being silently replaced.
