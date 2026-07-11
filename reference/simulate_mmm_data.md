# Simulate neutral marketing mix data

Generates a balanced weekly panel with three generic channels, a shared
market control, unit effects, seasonality, carryover, saturation, and
noise. The generator is deterministic for a given seed and does not
modify the caller's random-number state.

## Usage

``` r
simulate_mmm_data(
  n_units = 40L,
  n_weeks = 104L,
  start_date = as.Date("2022-01-03"),
  seed = 123,
  noise_sd = 6
)
```

## Arguments

- n_units:

  Number of synthetic units.

- n_weeks:

  Number of weekly periods.

- start_date:

  First week.

- seed:

  Random seed.

- noise_sd:

  Outcome noise standard deviation.

## Value

A tibble with `unit_id`, `week`, `channel_a`, `channel_b`, `channel_c`,
`market_index`, and `outcome`.

## Examples

``` r
synthetic <- simulate_mmm_data(n_units = 10, n_weeks = 40, seed = 42)
head(synthetic)
#> # A tibble: 6 × 7
#>   unit_id  week       channel_a channel_b channel_c market_index outcome
#>   <chr>    <date>         <dbl>     <dbl>     <dbl>        <dbl>   <dbl>
#> 1 unit_001 2022-01-03         0         0         0        0.576    124.
#> 2 unit_001 2022-01-10         0         0         0        1.03     134.
#> 3 unit_001 2022-01-17         1         0         1       -0.155    149.
#> 4 unit_001 2022-01-24         1         0         1        0.314    141.
#> 5 unit_001 2022-01-31         0         0         0        0.421    133.
#> 6 unit_001 2022-02-07         4         3         0        0.719    154.
```
