# Fit a modular marketing mix model

Fits a regularized Gaussian model and evaluates it with rolling-origin
splits. The final object stores the exact model-matrix columns used for
training, which protects predictions from factor-level and column-order
drift.

## Usage

``` r
fit_mmm(
  data,
  spec,
  min_train = 32L,
  assess = 4L,
  skip = 4L,
  folds = NULL,
  standardize = TRUE
)
```

## Arguments

- data:

  A data frame satisfying `spec`.

- spec:

  A
  [`mmm_spec()`](https://harrison4192.github.io/modularmmm/reference/mmm_spec.md)
  object.

- min_train:

  Minimum number of periods in the first training window.

- assess:

  Number of future periods per assessment window.

- skip:

  Number of periods between successive training endpoints.

- folds:

  Optional folds from
  [`rolling_origin_folds()`](https://harrison4192.github.io/modularmmm/reference/rolling_origin_folds.md).
  Use `FALSE` to fit without cross-validation.

- standardize:

  Passed to
  [`glmnet::glmnet()`](https://glmnet.stanford.edu/reference/glmnet.html).

## Value

A `modular_mmm` object.

## Examples

``` r
data <- simulate_mmm_data(n_units = 8, n_weeks = 48)
spec <- mmm_spec(
  outcome = "outcome", date = "week", id = "unit_id",
  channels = list(
    mmm_channel("channel_a", adstock = 0.4, saturation = "log1p"),
    mmm_channel("channel_b", adstock = 0.2)
  ),
  controls = "market_index"
)
fit <- fit_mmm(data, spec, min_train = 28, assess = 4, skip = 8)
```
