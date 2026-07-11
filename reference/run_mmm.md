# Run the standard MMM workflow

A convenience wrapper that optionally completes the panel, validates it,
and calls
[`fit_mmm()`](https://harrison4192.github.io/modularmmm/reference/fit_mmm.md).
Every underlying component remains available separately for custom
workflows.

## Usage

``` r
run_mmm(
  data,
  spec,
  complete_panel = FALSE,
  outcome_fill = NA_real_,
  panel_by = "week",
  ...
)
```

## Arguments

- data:

  A data frame.

- spec:

  A
  [`mmm_spec()`](https://harrison4192.github.io/modularmmm/reference/mmm_spec.md)
  object.

- complete_panel:

  Whether to create missing unit-period rows.

- outcome_fill:

  Explicit outcome fill used only when completing a panel. Keep `NA`
  unless a missing row is known to mean zero outcome.

- panel_by:

  Increment passed to
  [`complete_mmm_panel()`](https://harrison4192.github.io/modularmmm/reference/complete_mmm_panel.md).

- ...:

  Arguments forwarded to
  [`fit_mmm()`](https://harrison4192.github.io/modularmmm/reference/fit_mmm.md).

## Value

A `modular_mmm` object.
