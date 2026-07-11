# Complete a panel across regular periods

Complete a panel across regular periods

## Usage

``` r
complete_mmm_panel(
  data,
  id,
  date,
  fill = character(),
  outcome = NULL,
  outcome_fill = NA_real_,
  by = "week"
)
```

## Arguments

- data:

  A data frame with unique unit-period rows.

- id:

  Unit identifier column, or `NULL` for an aggregate series.

- date:

  Date column.

- fill:

  Columns to fill with zero for newly created rows.

- outcome:

  Optional outcome column.

- outcome_fill:

  Fill for the outcome on newly created rows. The default is `NA`,
  because assuming no observed row means zero outcome is a modeling
  decision that should be explicit.

- by:

  Increment accepted by
  [`seq.Date()`](https://rdrr.io/r/base/seq.Date.html), such as `"week"`
  or `"month"`.

## Value

A tibble sorted by unit and date.
