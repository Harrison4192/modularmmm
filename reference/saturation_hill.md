# Hill saturation transformation

Hill saturation transformation

## Usage

``` r
saturation_hill(x, half_saturation, slope = 1)
```

## Arguments

- x:

  Numeric exposure vector.

- half_saturation:

  Exposure at which the transformed value is `0.5`.

- slope:

  Positive shape parameter.

## Value

A numeric vector bounded by zero and one.

## Examples

``` r
saturation_hill(c(0, 1, 2, 4), half_saturation = 2)
#> [1] 0.0000000 0.3333333 0.5000000 0.6666667
```
