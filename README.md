
<!-- README.md is built from README.Rmd. Edit that file. -->

# greenbook

[![CRAN
status](https://www.r-pkg.org/badges/version/greenbook)](https://CRAN.R-project.org/package=greenbook)
[![CRAN
downloads](https://cranlogs.r-pkg.org/badges/greenbook)](https://CRAN.R-project.org/package=greenbook)
[![Total
Downloads](https://cranlogs.r-pkg.org/badges/grand-total/greenbook)](https://CRAN.R-project.org/package=greenbook)
[![R-CMD-check](https://github.com/charlescoverdale/greenbook/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/charlescoverdale/greenbook/actions/workflows/R-CMD-check.yaml)
[![License:
MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)

**greenbook** does the sums behind a UK government business case: what a
project’s costs and benefits are worth today, using the official rates
and values.

## What is the Green Book?

Should the government build a new bypass, a clinic, or nothing at all?
The [Green
Book](https://www.gov.uk/government/publications/the-green-book--2) is
HM Treasury’s guidance on how to answer. Departments must follow it when
they propose significant public spending, and Scotland, Wales and
Northern Ireland have adopted it too.

The idea is simple. List the costs and benefits of each option, year by
year. Put a money value on as many as you can. Then add them up,
counting a benefit in thirty years’ time for less than one today.

The hard part is the detail. Money in the future is discounted at a rate
that steps down over time. Building costs are raised, because projects
tend to run over. A tonne of carbon, a year of good health and a
prevented death each have an official value, in a different year’s
prices, from a different department. And they change. In 2026 alone, HM
Treasury lowered the discount rate and changed how future health is
counted, and the government’s carbon values moved to new prices.

`greenbook` keeps those numbers in one place, each with its source, and
does the arithmetic. Every figure is checked against the document it
came from, and the sums against the worked examples that HM Treasury
publishes. Nothing is downloaded.

It is not an official HM Treasury product.

## How is this different from what already exists?

Most appraisals are done in spreadsheets, with rates copied in by hand.
A spreadsheet is fine for one project. It is harder to check, and harder
to update when the rates change.

R has general tools.
[EconEvalR](https://CRAN.R-project.org/package=EconEvalR) works out net
present values and benefit-cost ratios,
[decisionSupport](https://CRAN.R-project.org/package=decisionSupport)
handles uncertain costs and benefits, and
[BCEA](https://CRAN.R-project.org/package=BCEA) covers health economics
in depth. You bring the discount rate and the values. `greenbook` comes
with the UK government’s, including the rates that applied before
October 2026, so you can also redo an older appraisal. In December 2026
we found no other package on CRAN with the Green Book’s rates and
values.

## Installation

``` r
install.packages("greenbook")

# Or install the development version from GitHub
# install.packages("devtools")
devtools::install_github("charlescoverdale/greenbook")
```

This page describes the development version. The version on CRAN, 0.3.0,
has ten more functions and some errors: the [change
log](https://github.com/charlescoverdale/greenbook/blob/main/NEWS.md)
lists them.

## Examples

Suppose a council wants to build a community centre, and must make the
case for the money. The project and its figures are made up. The rates
and values are the official ones.

### 1. What is a benefit in the future worth today?

``` r
library(greenbook)
years <- c(1, 10, 30, 60)
round(100 * gb_discount_factor(years), 1)
#> [1] 97.1 74.4 41.2 19.6
```

A benefit of GBP 100 in ten years counts for GBP 74 today, and one in
sixty years for GBP 20. Until October 2026 the rates were higher, so the
future counted for less:

``` r
year <- 0:125
now    <- 100 * gb_discount_factor(year)
before <- 100 * gb_discount_factor(year, vintage = "2003")

par(mar = c(4.5, 4.5, 2.5, 1), las = 1, bty = "l")
plot(year, now, type = "l", lwd = 2, col = "#1f4e79", xlim = c(0, 125), ylim = c(0, 100),
     xaxs = "i", yaxs = "i", xaxt = "n", xlab = "Years from now", ylab = "GBP")
axis(1, at = c(0, 25, 50, 75, 100, 125))
lines(year, before, lwd = 2, col = "#c55a11")
text(40, 42, "Rates since October 2026", col = "#1f4e79", adj = 0)
text(27, 13, "Earlier rates", col = "#c55a11", adj = 0)
title("What GBP 100 in the future is worth today", adj = 0, font.main = 1)
```

<img src="man/figures/README-discounting-1.png" alt="Line chart of what GBP 100 is worth today if it arrives in 0 to 125 years. Both lines start at GBP 100 and fall. The line for the rates since October 2026 stays above the line for the earlier rates: GBP 20 against GBP 15 at 60 years."  />

### 2. Is the community centre worth building?

It costs GBP 40m to build and GBP 1m a year to run, and brings benefits
of GBP 3m a year. The Green Book counts 60 years for a new building. HM
Treasury’s allowance for overspending is for the building, not for the
running costs, so the two are given separately:

``` r
build    <- c(40e6, rep(0, 60))
running  <- c(0, rep(1e6, 60))
benefits <- c(0, rep(3e6, 60))

centre <- gb_appraise(costs = build, other_costs = running, benefits = benefits,
                      ob = "standard_buildings", base_year = 2026)
summary(centre)
#> Green Book appraisal
#> --------------------
#> NPV          : GBP 6.85m
#> BCR          : 1.09
#> Schedule     : standard
#> Horizon      : 60 years (year 0 to 60)
#> Base year    : 2026
#> Rates        : Green Book, from 28 October 2026
#> PV costs     : GBP 77.82m
#> PV benefits  : GBP 84.67m
#> Optimism bias: 24.0 percent uplift on costs, except other_costs
```

Yes, by GBP 6.85m. Each pound spent brings back GBP 1.09. Under the
rates before October 2026 (`vintage = "2003"`) the same project was
worth only GBP 1.15m.

### 3. What if it costs more than planned?

``` r
overspend <- seq(0, 0.6, by = 0.01)
value <- sapply(overspend, function(share) {
  gb_appraise(build, benefits, other_costs = running, ob = share)$npv
})

par(mar = c(4.5, 4.5, 2.5, 1), las = 1, bty = "l")
plot(100 * overspend, value / 1e6, type = "l", lwd = 2, col = "#1f4e79", xlim = c(0, 60), ylim = c(-10, 20),
     xaxs = "i", yaxs = "i", xlab = "Building cost above plan (percent)", ylab = "Net present value (GBP million)")
abline(h = 0, col = "grey50")
points(24, centre$npv / 1e6, pch = 19, col = "#c55a11")
text(25, centre$npv / 1e6 + 1.5, "HM Treasury's allowance", col = "#c55a11", adj = 0)
title("How far can the building run over?", adj = 0, font.main = 1)
```

<img src="man/figures/README-overrun-1.png" alt="Line chart. The net present value of the community centre falls in a straight line from about GBP 16m with no overspend to about minus GBP 8m with a 60 percent overspend. It crosses zero at 41 percent, beyond HM Treasury's allowance of 24 percent."  />

The project still pays its way at HM Treasury’s allowance of 24 percent.
It stops doing so when the building runs 41 percent over.

### 4. What are its effects on carbon, health and wellbeing worth?

Each effect has an official value. They are published in four different
price years, so ask for the same one each time:

``` r
round(c(
  tonne_of_carbon     = gb_carbon_value(2026, base_year = 2026),
  prevented_death     = gb_vpf(2026, income_ratio = 1.0216),
  year_of_good_health = gb_qaly(1, base_year = 2026),
  happier_by_a_point  = gb_wellby(1, persons = 1, base_year = 2026, income_ratio = 1.0216)
))
#>     tonne_of_carbon     prevented_death year_of_good_health  happier_by_a_point 
#>                 326             2820684               87679               17567
```

“Happier by a point” is one point on a scale of 0 to 10, for one person
for one year. Multiply by the number of tonnes or people in each year,
and add the result to `benefits`.

The price year takes care of inflation. Government guidance also raises
the values of a prevented death and of wellbeing as incomes grow, and
`income_ratio` does that. Real GDP per head in 2026 is forecast to be
1.0216 times what it was in 2019 and, after a poor few years, in 2023
too. The figures are in the Department for Transport’s [TAG data
book](https://www.gov.uk/government/publications/tag-data-book).

### 5. Would it be better to refurbish the old hall?

That costs GBP 15m and lasts 30 years:

``` r
hall <- gb_appraise(costs = c(15e6, rep(0, 30)), other_costs = c(0, rep(1.1e6, 30)),
                    benefits = c(0, rep(2.5e6, 30)),
                    ob = "non_standard_buildings", base_year = 2026)
both <- gb_compare(new_centre = centre, old_hall = hall)
both$summary_table[c("option", "npv", "bcr", "eanc")]
#>       option     npv      bcr     eanc
#> 1 new_centre 6846890 1.087980 242595.8
#> 2   old_hall 4790618 1.108359 244413.8
```

The new centre does more good in total, but only because it lasts twice
as long. `eanc` is the value spread evenly over each building’s own
years, and there the two are level, with the hall just ahead. The hall
also does a little more for each pound. So the choice turns on what
happens after year 30. The Green Book treats a ranking like this as a
start. Effects that could not be given a price count as well.

## Functions

### Discounting

| Function | What it gives |
|----|----|
| `gb_stpr()` | The discount rate for each year, now or before October 2026 |
| `gb_discount_factor()` | What a pound in each year is worth today |
| `gb_discount()` | The present value of each figure in a series |
| `gb_npv()` | The net present value of a cash flow |
| `gb_eanc()` | A net present value spread evenly over the years |

### Appraisal

| Function | What it gives |
|----|----|
| `gb_appraise()` | Net present value and benefit-cost ratio, from costs and benefits |
| `gb_compare()` | Two or more options side by side |
| `gb_cost_per_unit()` | Cost per home, patient or tonne, when benefits have no price |
| `gb_validate()` | Common mistakes in an appraisal |
| `gb_economic_case()` | The appraisal laid out under the headings of a business case |

### Adjustments

| Function | What it gives |
|----|----|
| `gb_optimism_bias()` | HM Treasury’s allowance for overspending, by type of project |
| `gb_apply_ob()` | Costs with that allowance added |
| `gb_dist_weight()` | The weight for a gain to people on a given income |
| `gb_dist_weighted_npv()` | A net present value with those weights, beside the plain one |
| `gb_metb()` | An uplift for the harm done by taxes, which the Green Book does not ask for |

### Prices

| Function        | What it gives                                |
|-----------------|----------------------------------------------|
| `gb_deflator()` | How much prices rose between two years       |
| `gb_real()`     | Cash figures with inflation taken out        |
| `gb_rebase()`   | Figures moved from one price year to another |

### Values

| Function             | What it gives                                     |
|----------------------|---------------------------------------------------|
| `gb_carbon_value()`  | The value of a tonne of emissions, 2020 to 2050   |
| `gb_carbon_npv()`    | The present value of a stream of emissions        |
| `gb_qaly()`          | The value of a year in good health                |
| `gb_health_uplift()` | Future health effects, raised by 2 percent a year |
| `gb_vpf()`           | The value of preventing a death                   |
| `gb_wellby()`        | The value of a change in life satisfaction        |
| `gb_data_versions()` | The document and edition behind every table       |

### Where the numbers come from

| Values | Document |
|----|----|
| Discount rates: 3.00, 2.50 and 2.25 percent for years 1 to 30, 31 to 75 and 76 to 125 | HM Treasury, [guidance on discounting](https://www.gov.uk/government/publications/green-book-supplementary-guidance-discounting), October 2026 |
| Earlier rates: 3.5 percent, falling to 1.0 | HM Treasury, Green Book, 2003 and 2022 editions |
| Optimism bias, six types of project | HM Treasury, [guidance on optimism bias](https://www.gov.uk/government/publications/green-book-supplementary-guidance-optimism-bias), 2003 |
| GDP deflator, 1990 to 2031 | HM Treasury, [GDP deflators](https://www.gov.uk/government/collections/gdp-deflators-at-market-prices-and-money-gdp), October 2026 |
| Carbon: GBP 337 a tonne in 2030, 2025 prices | Department for Energy Security and Net Zero, [valuation of greenhouse gas emissions](https://www.gov.uk/government/publications/valuation-of-energy-use-and-greenhouse-gas-emissions-for-appraisal), November 2026 |
| Preventing a death: GBP 2.48m, or GBP 2.65m with lost output and medical costs, 2023 prices | Department for Transport, [TAG data book](https://www.gov.uk/government/publications/tag-data-book) v2.04, December 2026 |
| A year of good health: GBP 70,000, 2020-21 prices | HM Treasury, [Green Book](https://www.gov.uk/government/publications/the-green-book--2), October 2026 |
| NICE’s range: GBP 25,000 to GBP 35,000 | NICE, [technology appraisal manual](https://www.nice.org.uk/process/pmg36/chapter/committee-recommendations-2), December 2026 |
| A point of life satisfaction for a year: GBP 13,000, 2019 prices | HM Treasury, [wellbeing guidance](https://www.gov.uk/government/publications/green-book-supplementary-guidance-wellbeing), July 2021 |

### Good to know

- **Use one price year.** `base_year` in `gb_appraise()` is only a
  label. Give the same year to every function that returns a value.
- **Two figures exist for preventing a death.** `gb_vpf()` gives what
  people are willing to pay. `series = "total"` adds lost output and
  medical costs, as the Department for Transport does for road
  casualties. Say which one you used.
- **Wellbeing is not discounted for you.** `gb_wellby()` gives a plain
  total. Use the standard rate, as HM Treasury says to do for everything
  except overseas aid. It has not yet said whether the value of
  wellbeing should also rise over the years, as that of health does. The
  help page shows what difference that makes.
- **Give running costs in `other_costs`.** HM Treasury’s allowance is
  for building costs. Applied to 60 years of running costs, it can turn
  a good project into a bad one.
- **Carbon values stop at 2050.** The help page gives the government’s
  rule for later years.
- **Discounting stops at year 125**, as HM Treasury advises. Later
  effects still count, and the guidance asks you to assess them in
  another way.
- **Prices for 2026 to 2031 are forecasts**, and will change.
- **Weights need a national median income.** Look it up for the year you
  need, and give it in `reference`.

## Academic references

- Freeman, M. C. and Groom, B. (2026). [Green Book Discount Rate
  Review](https://www.gov.uk/government/publications/green-book-discount-rate-review-2026).
  HM Treasury. The independent review behind the new rates.
- Acland, D. and Greenberg, D. H. (2023). The elasticity of marginal
  utility of income for distributional weighting and social discounting:
  a meta-analysis. *Journal of Benefit-Cost Analysis*, 14(2), 386-405.
  [doi:10.1017/bca.2023.29](https://doi.org/10.1017/bca.2023.29). The
  evidence on how much more a pound is worth to someone poor. It arrives
  at 1.6, with a range of 1.2 to 2.0. The Green Book uses 1.25.
- Mott MacDonald (2002). Review of Large Public Procurement in the UK.
  HM Treasury. The study of past projects behind the optimism bias
  percentages.

## Related packages

| Package | What it does |
|----|----|
| [magentabook](https://github.com/charlescoverdale/magentabook) | Evaluation, after a policy has started: sample sizes and cost-effectiveness |
| [ons](https://github.com/charlescoverdale/ons) | Data from the Office for National Statistics, such as inflation, GDP and population |
| [obr](https://github.com/charlescoverdale/obr) | Forecasts from the Office for Budget Responsibility |
| [inflateR](https://github.com/charlescoverdale/inflateR) | Inflation over longer periods, and in other countries |
| [EconEvalR](https://CRAN.R-project.org/package=EconEvalR), [decisionSupport](https://CRAN.R-project.org/package=decisionSupport) | Appraisal without the UK government’s values |

## Licence

The package is under the MIT licence. The government’s guidance and
figures are Crown copyright, under the [Open Government Licence
v3.0](https://www.nationalarchives.gov.uk/doc/open-government-licence/version/3/).
NICE’s range is from its published manual.

Please report problems at [GitHub
Issues](https://github.com/charlescoverdale/greenbook/issues).

## Keywords

cost-benefit analysis, Green Book, HM Treasury, economic appraisal,
business case, discount rate, net present value, benefit-cost ratio,
optimism bias, carbon values, QALY, WELLBY, value of a prevented
fatality, distributional weights
