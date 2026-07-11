# Rolling-origin time folds

Creates cumulative training windows followed strictly by future
assessment windows. Rows sharing a period always stay in the same side
of a split.

## Usage

``` r
rolling_origin_folds(data, date, min_train = 32L, assess = 4L, skip = 4L)
```

## Arguments

- data:

  A data frame.

- date:

  Date or ordered period column.

- min_train:

  Minimum number of distinct periods in the first training window.

- assess:

  Number of periods in each assessment window.

- skip:

  Number of periods between successive training endpoints.

## Value

A list of fold objects with row indices and date boundaries, classed as
`modular_mmm_folds`.

## Examples

``` r
data <- simulate_mmm_data(n_units = 3, n_weeks = 24)
folds <- rolling_origin_folds(data, "week", min_train = 12, assess = 4, skip = 4)
folds[[1]]$train_end < folds[[1]]$test_start
#> [1] TRUE
```
