# Logarithmic saturation transformation

Logarithmic saturation transformation

## Usage

``` r
saturation_log1p(x)
```

## Arguments

- x:

  Numeric exposure vector.

## Value

`log(1 + x)` after clipping negative values to zero.

## Examples

``` r
saturation_log1p(c(0, 1, 3))
#> [1] 0.0000000 0.6931472 1.3862944
```
