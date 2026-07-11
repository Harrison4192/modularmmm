# Add leakage-safe outcome history controls

Add leakage-safe outcome history controls

## Usage

``` r
add_outcome_controls(
  data,
  outcome,
  date,
  id = NULL,
  windows = 4L,
  lags = 52L,
  fill = 0
)
```

## Arguments

- data:

  A data frame.

- outcome:

  Numeric outcome column.

- date:

  Date column.

- id:

  Optional panel-unit column.

- windows:

  Trailing-mean window sizes. The current outcome is excluded.

- lags:

  Exact outcome lags.

- fill:

  Fill used before enough history is available.

## Value

A tibble with columns such as `outcome_roll_4` and `outcome_lag_52`.
Added column names are also stored in the `outcome_controls` attribute.
