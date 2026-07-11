# Optimize a budget with sequential marginal-return tranches

Allocates the next available exposure tranche to the channel with the
highest modeled marginal return, while preserving within-channel tranche
order. A final tranche may be partially filled so spending never exceeds
the requested budget.

## Usage

``` r
optimize_mmm_budget(
  object,
  budget,
  costs = NULL,
  unit_value = 1,
  audience = 1,
  min_mroi = 0,
  points = 51L,
  max_exposure = NULL
)
```

## Arguments

- object:

  A `modular_mmm` object.

- budget:

  Positive total budget.

- costs:

  Optional scalar or named channel cost per raw exposure.

- unit_value:

  Value of one modeled outcome unit.

- audience:

  Scalar or named channel vector giving the number of units to receive
  each exposure level.

- min_mroi:

  Minimum modeled marginal value divided by marginal cost.

- points:

  Number of response-curve points per channel.

- max_exposure:

  Optional scalar or named maximum exposure per unit.

## Value

An `mmm_budget_plan` with `summary`, `allocations`, `steps`, and the
underlying candidate `tranches`.
