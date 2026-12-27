
<!-- README.md is generated from README.Rmd. Please edit that file -->

# greenbook

[![CRAN
status](https://www.r-pkg.org/badges/version/greenbook)](https://CRAN.R-project.org/package=greenbook)
[![CRAN
downloads](https://cranlogs.r-pkg.org/badges/greenbook)](https://cran.r-project.org/package=greenbook)
[![Total
Downloads](https://cranlogs.r-pkg.org/badges/grand-total/greenbook)](https://CRAN.R-project.org/package=greenbook)
[![Lifecycle:
stable](https://img.shields.io/badge/lifecycle-stable-brightgreen.svg)](https://lifecycle.r-lib.org/articles/stages.html#stable)
[![License:
MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)

Cost-benefit analysis primitives from the HM Treasury Green Book, in R.

## What is the Green Book?

The [Green
Book](https://www.gov.uk/government/publications/the-green-book--2) is
HM Treasury’s guidance on how to appraise proposals that use public
money. UK government departments and arm’s length bodies must follow it
when they develop proposals involving significant public money, and the
devolved governments in Scotland, Wales and Northern Ireland have
adopted it. The current edition is from 2026.

This package covers five areas:

- **Discounting**: the kinked Social Time Preference Rate (STPR): 3.00
  percent for years 1 to 30, 2.50 percent for years 31 to 75 and 2.25
  percent for years 76 to 125, as set by HM Treasury on 28 October 2026.
  The earlier 3.5 percent schedule remains available as
  `vintage = "2003"`.
- **Real-terms appraisal**: rebasing nominal cashflows using the GDP
  deflator at market prices.
- **Optimism bias**: upper and lower bounds for capital cost and works
  duration by project type, and for operating cost on outsourcing
  projects (HM Treasury 2003, from Mott MacDonald 2002).
- **Distributional analysis**: iso-elastic weights on net benefits
  accruing to different income groups.
- **Monetised valuation**: WELLBYs for wellbeing, Value of Preventing a
  Fatality (VPF) for life-safety, Quality-Adjusted Life Years (QALYs)
  for health (with the 2 percent a year uplift to future health values
  that replaced the health discount rate), and DESNZ carbon values for
  emissions.

The Green Book is supplemented by topic-specific guidance from HMT,
DESNZ and DfT.

## How is it used?

An appraisal of a public-spending option typically:

1.  Builds a profile of costs and benefits in real terms, by year, in a
    fixed price base.
2.  Adjusts for optimism bias at the outset. The Green Book asks for
    your organisation’s own record of past errors first, and offers HM
    Treasury’s percentages, which are for capital costs, where there is
    none.
3.  Discounts each year’s cash flow under the kinked STPR to compute net
    present value (NPV) and benefit-cost ratio (BCR).
4.  Where redistribution is an objective, or the effects on income
    groups are highly significant, applies distributional weights and
    shows the result next to the unweighted one.
5.  Runs sensitivity tests on the largest assumptions and works out
    switching values. `greenbook` has a sensitivity test for optimism
    bias. It has no function for switching values.

`greenbook` puts these steps in R, so that an appraisal is code that can
be tested, reviewed and run again.

## Why this package?

We know of no other package on CRAN or PyPI that implements the Green
Book (searched December 2026). The arithmetic is simple, but the
parameters change. In 2026 alone HM Treasury cut and flattened the STPR
and replaced the health discount rate with a 2 percent a year uplift to
health values (October), DESNZ put its carbon values in 2025 prices
(November), and NICE raised its cost-effectiveness range (March).

- **Reproducibility**: every `gb_appraisal` records its discounting
  vintage, and the discount rates in force before October 2026 are still
  here. `gb_data_versions()` gives the source and date of every bundled
  table.
- **Auditability**: the bundled values are tested against the published
  documents, and the calculations against HM Treasury’s and DESNZ’s
  worked examples and all 552 discount factors in the published tables.
- **Maintenance**: when the guidance changes, the new values arrive in a
  package update and your results change with them. To reproduce an old
  appraisal, set `vintage` and use the package version it was made with.

The package is pure computation: no network calls, no API keys.

## Installation

``` r
install.packages("greenbook")

# Development version:
devtools::install_github("charlescoverdale/greenbook")
```

## Quick start

A building that costs GBP 40m, then GBP 1m a year to run for 60 years,
with benefits of GBP 3m a year. HM Treasury’s optimism bias percentage
applies to the building, not to the running costs, so they are given
separately:

``` r
library(greenbook)

capital  <- c(40, rep(0, 60)) * 1e6
running  <- c(0, rep(1, 60)) * 1e6
benefits <- c(0, rep(3, 60)) * 1e6

app <- gb_appraise(
  capital, benefits,
  other_costs = running,
  ob = "standard_buildings", ob_mitigation = 0.5,
  base_year = 2026
)
summary(app)
#> Green Book appraisal
#> --------------------
#> NPV          : GBP 11.65m
#> BCR          : 1.16
#> Schedule     : standard
#> Horizon      : 60 years (year 0 to 60)
#> Base year    : 2026
#> Vintage      : Green Book 2026-10
#> PV costs     : GBP 73.02m
#> PV benefits  : GBP 84.67m
#> Optimism bias: 12.0 percent uplift on costs, except other_costs
```

How much depends on the optimism bias adjustment:

``` r
gb_sensitivity_ob(capital, benefits, ob = "standard_buildings", other_costs = running)
#> 
#> -- Optimism bias sensitivity ---------------------------------------------------
#> 
#>  mitigation      npv      bcr pv_costs
#>        0.00  6846890 1.087980 77823445
#>        0.25  9246890 1.122600 75423445
#>        0.50 11646890 1.159495 73023445
#>        0.75 14046890 1.198898 70623445
#>        1.00 16446890 1.241074 68223445
```

Distributional weights, for a benefit of GBP 30 a year to people on GBP
15,000. The Green Book asks for the weighted and unweighted figures
together:

``` r
gb_dist_weighted_npv(
  cashflow = rep(30, 5),
  recipient_income = rep(15000, 5),
  income_data = seq(10000, 100000, length.out = 10)
)
#> 
#> -- Green Book appraisal --------------------------------------------------------
#> NPV, distributionally weighted (eta 1.25, standard schedule): "GBP 718.0"
#> NPV, unweighted: "GBP 141.5"
#> Horizon: 4 years (year 0 to 4)
#> Vintage: Green Book "2026-10"
```

100 tonnes of CO2e a year, and a one-point rise in life satisfaction for
100 people for a year, both in 2026 prices:

``` r
gb_carbon_npv(rep(100, 7), 2026:2032, base_year = 2026)
#> 
#> -- Green Book appraisal --------------------------------------------------------
#> NPV (real, standard schedule): "GBP -218.8k"
#> Horizon: 6 years (year 0 to 6)
#> Base year: 2026
#> Vintage: Green Book "2026-10"
gb_wellby(1, persons = 100, base_year = 2026)
#> [1] 1708525
```

The bundled tables and the date of each:

``` r
gb_data_versions()[, c("dataset", "last_updated")]
#>         dataset last_updated
#> 1 stpr_schedule   2026-12-15
#> 2  gdp_deflator   2026-10-31
#> 3 optimism_bias   2026-12-15
#> 4        wellby   2026-04-26
#> 5           vpf   2026-12-18
#> 6          qaly   2026-12-15
#> 7 carbon_values   2026-11-22
```

## Function inventory

| Family | Functions |
|----|----|
| Discounting | `gb_stpr()`, `gb_discount_factor()`, `gb_discount()`, `gb_npv()`, `gb_eanc()` |
| Real / nominal | `gb_deflator()`, `gb_real()`, `gb_rebase()` |
| Optimism bias | `gb_optimism_bias()`, `gb_apply_ob()`, `gb_categories()` |
| Distributional | `gb_dist_weight()`, `gb_dist_weighted_npv()` |
| Valuation | `gb_wellby()`, `gb_vpf()`, `gb_qaly()`, `gb_health_uplift()` |
| Carbon | `gb_carbon_value()`, `gb_carbon_npv()` |
| Adjustments | `gb_metb()` (outside Green Book guidance: no default rate) |
| Appraisal | `gb_appraise()`, `gb_compare()`, `gb_progression()`, `gb_place_based()`, `gb_economic_case()`, `gb_validate()` |
| Risk | `gb_risk_register()` |
| Sensitivity | `gb_sensitivity_ob()` |
| Reporting | `gb_headline()`, `gb_cost_per_unit()`, `gb_to_latex()`, `gb_to_excel()`, `gb_to_word()` |
| Lookups | `gb_schedule_table()`, `gb_data_versions()` |

## Bundled data sources

Every parameter table is taken from a published HM Treasury, DfT, DESNZ
or NICE document. `gb_data_versions()` returns the full provenance.

| Table | Source |
|----|----|
| STPR schedule | HMT Green Book supplementary guidance: discounting, October 2026 (plus the pre-October 2026 schedule as vintage `"2003"`) |
| GDP deflator (1990-2031, 2025 = 100; 2026 onwards are OBR forecasts) | HMT GDP deflators, October 2026 (Budget) release |
| Optimism bias (upper and lower bounds) | HMT Supplementary Green Book Guidance: Optimism Bias (2003), Table 1 (Mott MacDonald 2002) |
| WELLBY (10k / 13k / 16k, 2019 prices) | HMT Wellbeing Guidance for Appraisal, July 2021 |
| QALY (70k in 2020-21 prices) | HMT Green Book, October 2026, paragraph 8.57 |
| NICE cost-effectiveness range (25k to 35k per QALY gained) | NICE health technology evaluations manual (PMG36), updated March 2026 |
| VPF (2,480,451 willingness to pay; 2,649,735 total; 2023 prices and values) | DfT TAG data book v2.04, December 2026, Table A4.1.1 |
| DESNZ carbon (2020-2050, 2025 prices) | DESNZ Valuation of Energy Use and GHG Emissions for Appraisal, data tables 1 to 18 (October 2026), Table 3 |

`data-raw/` has scripts for five of the tables. Those for the deflator,
the VPF and the carbon values download the published workbook and read
the figures from it. The discount rates and optimism bias are typed from
the guidance, and so are the WELLBY and QALY values, which have no
script.

## Discount rate review (2026)

The independent [Green Book Discount Rate
Review](https://www.gov.uk/government/publications/green-book-discount-rate-review-2026)
(Freeman and Groom, June 2026) recommended a lower and flatter schedule.
HM Treasury adopted it on 28 October 2026, and `greenbook` 0.2.0 makes
the new schedule the default:

|  | Before 28 October 2026 (`vintage = "2003"`) | From 28 October 2026 (`vintage = "2026-10"`, default) |
|----|----|----|
| Years 1 to 30 | 3.5% | 3.00% |
| Years 31 to 75 | 3.0% | 2.50% |
| Years 76 to 125 | 2.5% | 2.25% |
| Beyond year 125 | 2.0% to 1.0% | not discounted: use other methods |
| Health | discount at 1.5% (1.286% and 1.071% in later bands) | discount at the STPR after uprating future health values by 2% a year (`gb_health_uplift()`) |
| Sensitivity test with pure time preference excluded | 3.0% baseline (`schedule = "reduced"`) | no longer recommended |
| Elasticity of marginal utility (distributional weights) | 1.3 | 1.25 |

To reproduce an appraisal made under the earlier guidance, pass
`vintage = "2003"` (or the edition label, `"2018"`, `"2022"` or
`"2026-02"`) and `eta = 1.3`:

``` r
gb_npv(c(-100, rep(30, 9)), vintage = "2003")
#> 
#> -- Green Book appraisal --------------------------------------------------------
#> NPV (real, standard schedule): "GBP 128.2"
#> Horizon: 9 years (year 0 to 9)
#> Vintage: Green Book "2003"
```

## Limitations

- `gb_appraise()` and the functions that use it take real values as
  given. The price year is a label: nothing is rebased, and the
  valuation functions return different price years unless you pass
  `base_year` to each.
- `gb_vpf()` rebases the 2023 VPF to other price years with the GDP
  deflator, but does not uprate it for growth in real income between
  value years, as TAG does. For the later years of an appraisal, use
  `gb_health_uplift()`. Its default is the willingness-to-pay element;
  `series = "total"` adds losses to society.
- `gb_wellby()` does not discount. The July 2021 guidance discounts
  wellbeing at the health rate, which HM Treasury withdrew in October
  2026 without saying what replaces it for WELLBYs.
- The QALY value’s 2020-21 price base is rebased from calendar year
  2020, within 1 percent of HM Treasury’s financial-year deflator.
- The DESNZ carbon values cover 2020 to 2050. For later years,
  government guidance grows the 2050 value by 1.5 percent a year: see
  `?gb_carbon_value`.
- There are no functions for switching values, or for the Green Book’s
  return on public sector cost.

## Source documents

- [HM Treasury, The Green Book
  (2026)](https://www.gov.uk/government/publications/the-green-book--2/the-green-book-2026)
- [Supplementary Green Book Guidance:
  discounting](https://www.gov.uk/government/publications/green-book-supplementary-guidance-discounting)
- [Green Book Discount Rate Review: Summary of Findings and
  Recommendations, June
  2026](https://www.gov.uk/government/publications/green-book-discount-rate-review-2026)
- [Supplementary Green Book Guidance: optimism
  bias](https://www.gov.uk/government/publications/green-book-supplementary-guidance-optimism-bias)
- [Wellbeing Guidance for Appraisal: Supplementary Green Book Guidance,
  July
  2021](https://www.gov.uk/government/publications/green-book-supplementary-guidance-wellbeing)
- [DESNZ Valuation of Energy Use and GHG Emissions for Appraisal,
  updated November
  2026](https://www.gov.uk/government/publications/valuation-of-energy-use-and-greenhouse-gas-emissions-for-appraisal)
- [DfT Transport Analysis Guidance
  (TAG)](https://www.gov.uk/guidance/transport-analysis-guidance-tag)

## Related packages

| Package | Description |
|----|----|
| [`magentabook`](https://github.com/charlescoverdale/magentabook) | Companion: HM Treasury Magenta Book evaluation primitives (appraisal-to-evaluation spine) |
| [`obr`](https://github.com/charlescoverdale/obr) | OBR fiscal forecasts (CBA inputs, public finances) |
| [`ons`](https://github.com/charlescoverdale/ons) | UK Office for National Statistics data (CPI, GDP, population) |
| [`inflateR`](https://github.com/charlescoverdale/inflateR) | Inflation adjustment for real-terms cashflows |
| [`inflationkit`](https://github.com/charlescoverdale/inflationkit) | Inflation analysis (decomposition, core measures, persistence) |
| [`debtkit`](https://github.com/charlescoverdale/debtkit) | Debt sustainability analysis |
| [`ivcheck`](https://github.com/charlescoverdale/ivcheck) | IV diagnostics (for causal impact estimates feeding the appraisal) |

## Citation

`citation("greenbook")` gives the package and the Green Book itself:

``` r
citation("greenbook")
#> To cite the greenbook package in publications:
#> 
#>   Coverdale C (2026). _greenbook: HM Treasury Green Book Cost-Benefit
#>   Analysis Primitives_. R package version 0.3.0.9000,
#>   <https://github.com/charlescoverdale/greenbook>.
#> 
#>   HM Treasury (2026). "The Green Book: UK Government Guidance on
#>   Appraisal."
#>   <https://www.gov.uk/government/publications/the-green-book--2>.
#> 
#> To see these entries in BibTeX format, use 'print(<citation>,
#> bibtex=TRUE)', 'toBibtex(.)', or set
#> 'options(citation.bibtex.max=999)'.
```

## Issues

Report bugs or request features at [GitHub
Issues](https://github.com/charlescoverdale/greenbook/issues).

## Keywords

cost-benefit-analysis, appraisal, hm-treasury, green-book,
public-policy, economics, discounting, npv, social-time-preference-rate,
optimism-bias, distributional-weighting, wellby,
value-of-statistical-life, carbon-valuation, desnz
