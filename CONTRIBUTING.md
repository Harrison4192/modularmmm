# Contributing to modularmmm

Thank you for helping improve `modularmmm`.

## Development setup

Clone the repository, open it as an R package, and install its
development dependencies:

``` r

install.packages("pak")
pak::pak(c("devtools", "pkgdown", "rcmdcheck"))
pak::local_install_dev_deps()
```

Before submitting a change, run:

``` r

devtools::document()
devtools::test()
rcmdcheck::rcmdcheck(args = c("--no-manual", "--as-cran"))
pkgdown::build_site()
source("tools/check-public-content.R", echo = TRUE)
```

## Design principles

- Keep components small and composable. A transformation should be
  usable without running the full workflow.
- Validate inputs at module boundaries and return actionable error
  messages.
- Preserve panel ordering and never silently impute or discard
  observations.
- Make assumptions visible in function arguments and returned objects.
- Keep stochastic behavior reproducible with an explicit seed.
- Add focused tests for happy paths, boundary values, and failure modes.
- Prefer rolling out-of-sample evidence to in-sample fit claims.
- Describe model output as associational unless a separate
  identification design supports a causal interpretation.

## Public-data policy

This is a public repository. Examples, tests, issues, and documentation
must use only generated data with neutral names such as `unit_id`,
`week`, `channel_a`, `channel_b`, `channel_c`, `outcome`, and
`market_index`.

Do not commit:

- proprietary, client, employee, or customer data;
- real identifiers, business labels, file names, dates, prices, or
  budgets;
- local absolute paths, database files, office documents, or rendered
  reports;
- credentials, tokens, keys, environment files, or copied configuration
  values;
- results derived from restricted data, even when the raw rows are
  omitted.

Use
[`simulate_mmm_data()`](https://harrison4192.github.io/modularmmm/reference/simulate_mmm_data.md)
for reproducible examples. Run `tools/check-public-content.R` before
every push. The scanner is a guardrail, not a substitute for manual
review.

## Pull requests

Keep pull requests focused and include:

- the user-facing reason for the change;
- tests that would fail without it;
- documentation for new or changed arguments and return values;
- a note about compatibility or migration when behavior changes;
- confirmation that the package check, site build, and public-content
  scan pass.

By contributing, you agree that your contribution is licensed under the
package’s MIT license.

## Publishing the documentation site

The repository URL and pkgdown canonical URL assume the GitHub
repository is `harrison4192/modularmmm`. A push to `main` or `master`
runs the pkgdown workflow, builds the site from the package source, and
deploys the generated `docs` directory to the `gh-pages` branch.

For the first deployment, open the repository’s GitHub Pages settings
and choose the `gh-pages` branch at `/ (root)` as the publishing source.
Later documentation updates deploy automatically after the workflow
succeeds. Generated `docs` files do not need to be committed to the
source branch.
