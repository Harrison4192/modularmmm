# Decompose fitted values into model-matrix contributions

The decomposition is an exact linear identity: intercept plus every
model matrix cell multiplied by its fitted coefficient equals the
prediction. This is useful for auditability, but the terms remain
model-based associations rather than causal effects.

## Usage

``` r
decompose_mmm(object, newdata = NULL)
```

## Arguments

- object:

  A `modular_mmm` object.

- newdata:

  Optional new data.

## Value

A wide tibble containing identifiers, `.prediction`, `.intercept`, and
one contribution column per model-matrix column.
