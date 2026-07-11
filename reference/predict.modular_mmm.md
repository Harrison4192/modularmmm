# Predict from a modular MMM fit

Predict from a modular MMM fit

## Usage

``` r
# S3 method for class 'modular_mmm'
predict(
  object,
  newdata = NULL,
  type = c("response", "channel_contributions"),
  ...
)
```

## Arguments

- object:

  A `modular_mmm` object.

- newdata:

  Optional data frame. Include enough prior periods for carryover
  features to be meaningful.

- type:

  `"response"` for fitted outcome or `"channel_contributions"` for
  row-level channel terms.

- ...:

  Unused.

## Value

A numeric vector or contribution tibble.
