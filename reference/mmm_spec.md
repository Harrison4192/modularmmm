# Define a modular MMM specification

Define a modular MMM specification

## Usage

``` r
mmm_spec(
  outcome,
  date,
  channels,
  id = NULL,
  controls = character(),
  fixed_effects = !is.null(id),
  trend = TRUE,
  group_trend = FALSE,
  seasonality = c("month", "none"),
  interactions = list(),
  lambda = 0.1,
  alpha = 0
)
```

## Arguments

- outcome:

  Numeric outcome column.

- date:

  Date or period column.

- channels:

  A
  [`mmm_channel()`](https://harrison4192.github.io/modularmmm/reference/mmm_channel.md)
  object or list of channel objects.

- id:

  Optional panel-unit column. Leave `NULL` for an aggregate time series.

- controls:

  Additional model columns that are known before the outcome.

- fixed_effects:

  Include unit fixed effects when `id` is supplied.

- trend:

  Include a linear time trend.

- group_trend:

  Include unit-specific linear trends. Requires `id`.

- seasonality:

  Either monthly indicators or no automatic seasonality.

- interactions:

  Optional list of two-element character vectors. Each element may name
  a channel or control; for example `list(c("channel_a", "segment"))`.

- lambda:

  Positive `glmnet` penalty value.

- alpha:

  Elastic-net mixing value. `0` is ridge and `1` is lasso.

## Value

An object of class `mmm_spec`.

## Examples

``` r
spec <- mmm_spec(
  outcome = "outcome",
  date = "week",
  id = "unit_id",
  channels = list(
    mmm_channel("channel_a", adstock = 0.5, saturation = "log1p"),
    mmm_channel("channel_b", adstock = 0.2)
  ),
  controls = "market_index"
)
```
