# Validate an MMM data contract

Performs structural checks before any model is fitted. Failures identify
conditions that would invalidate the workflow; warnings identify
repairable issues such as missing exposure values, which are treated as
zero during preparation.

## Usage

``` r
validate_mmm_data(data, spec)
```

## Arguments

- data:

  A data frame.

- spec:

  A
  [`mmm_spec()`](https://harrison4192.github.io/modularmmm/reference/mmm_spec.md)
  object.

## Value

A `mmm_validation` tibble with `check`, `status`, and `detail`.

## Examples

``` r
data <- simulate_mmm_data(n_units = 5, n_weeks = 20)
spec <- mmm_spec(
  outcome = "outcome", date = "week", id = "unit_id",
  channels = mmm_channel("channel_a")
)
validate_mmm_data(data, spec)
#> # A tibble: 6 × 3
#>   check             status detail                                     
#>   <chr>             <chr>  <chr>                                      
#> 1 required_columns  pass   4 required columns are present             
#> 2 valid_dates       pass   all dates are valid                        
#> 3 unique_panel_keys pass   unit-period keys are unique                
#> 4 finite_outcome    pass   outcome is finite                          
#> 5 time_support      pass   20 distinct periods                        
#> 6 channel_channel_a pass   channel_a: 0 missing/non-finite; 0 negative
#> 0 failures; 0 warnings
```
