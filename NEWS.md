# greenbook (development version)

## Cut to 22 functions

The package had 35 functions. What is left is the arithmetic of the Green Book
and the official values it needs. The rest repeated another function, did one
line of arithmetic, or wrote files that other packages write better.

| Removed | Use instead |
|---|---|
| `gb_headline()` | `summary()` of an appraisal, and `gb_eanc()` |
| `gb_sensitivity_ob()` | `gb_appraise()` with several values of `ob_mitigation` |
| `gb_schedule_table()` | `gb_stpr()` |
| `gb_categories()` | The table in the help of `gb_optimism_bias()` |
| `gb_progression()` | `gb_compare()` |
| `gb_place_based()` | Add up the net present values of projects in the same price year and at the same discount rates |
| `gb_risk_register()` | `sum(probability * impact)` |
| `gb_dist_weighted_npv()` | `gb_npv(gain * gb_dist_weight(income, reference = national_median))`, where `gain` is each group's own gain or loss. Take off costs that others pay unweighted, and show the plain figure beside it |
| `gb_metb()`, and `metb` and `metb_rate` in `gb_appraise()` | The Green Book says not to include a marginal excess tax burden in general (2026, paragraph 6.44). If another framework sets a rate, multiply `costs` and `other_costs` by `1 + rate` |
| `gb_economic_case()` | It printed the text you gave it. `summary()` prints the figures |
| `gb_to_excel()`, `gb_to_latex()`, `gb_to_word()` | `data.frame(year = app$years, costs = app$costs, benefits = app$benefits, pv = app$pv)`, and a package that writes the file you need |

It no longer uses the openxlsx, officer and flextable packages.

The argument `source` in `gb_deflator()` and `gb_real()`, which did nothing, is gone.

## If you used a removed function

These faults are in version 0.3.0:

* `gb_headline()`, `gb_progression()`, `gb_to_excel()` and `gb_to_latex()` showed
  optimism bias before mitigation: 51 percent where 25.5 percent was applied. The
  net present value was right. `gb_to_word()` left optimism bias out.
* `gb_sensitivity_ob()` applied HM Treasury's percentages, which are for capital
  costs, to running costs as well.
* `gb_place_based()` left out projects from `gb_npv()` without saying so, and
  added up projects in different years' prices.
* `gb_headline()` gave the wrong equivalent annual value when the years had gaps
  or did not start at 0, and could give a payback year although the gain was
  later lost.
* `gb_risk_register()` left risks with no category out of its totals by category.
* `gb_dist_weighted_npv()` asked in its help for benefits less costs, with the income
  of the people who gain. That weights the taxpayer's costs as if the people helped had
  paid them, and the poorer they are the worse a project looks. The Green Book weights
  each group's own gains and losses (paragraphs 7.9 and 7.12). **Check any result with
  costs in `cashflow`.** For GBP 100 of public money that gives people on GBP 15,000,
  against a median of GBP 35,000, GBP 22 a year for four years, it gave -52.6 where the
  Green Book's method gives 135.8.
* `gb_appraise()` read a `metb` that was not `TRUE` or `FALSE` as `FALSE`.
* `gb_economic_case()` ran braces in your text as code.
* The exports called a weighted net present value "NPV", and gave a horizon one
  year too long.

## Optimism bias on running costs

* `gb_appraise()` gains `other_costs`, for costs that optimism bias should not
  touch. HM Treasury's percentages are for capital costs, but they were applied
  to every cost, and the help did not say so. **Check any appraisal with running
  costs in `costs`.** For a non-standard building that costs 100, then 10 a year
  for 60 years, with benefits of 17 a year, the net present value was -97.4 and
  is 46.6 when the running costs are given apart. The first time in a session that you name a
  type of project without `other_costs`, a message says what was raised.

* `ob_dimension = "duration"` is now an error. Those percentages lengthen a
  programme. They were added to its cost.

* An appraisal now reports the optimism bias left after mitigation. It reported
  the figure before.

## Values that rise with incomes

* `gb_wellby()` and `gb_vpf()` gain `income_ratio`. A price year allows for inflation
  only. HM Treasury's guidance on wellbeing says that its value "should always be
  uprated" with real GDP per head as well, and the Department for Transport does the
  same for a prevented fatality. For 2026 that adds 2.8 and 2.7 percent: a point of
  life satisfaction for a year is GBP 17,567, not GBP 17,085. Without `income_ratio` a
  message says, once in a session, that only the prices have moved. For a prevented
  fatality, the Department's guidance raises the ratio to the power of 1.25 and its data
  book to 1.3. The package follows the guidance, and the help says what 1.3 would give.

## Other results that change

* `gb_vpf()` gives the figures in version 2.04 of the Department for Transport's
  TAG data book (December 2026): GBP 2,480,451, was GBP 2,483,360; and in total
  GBP 2,649,735, was GBP 2,652,796. Both are in 2023 prices.

* `gb_eanc()` and `gb_compare()` spread a value over the years to the last one,
  not over the number of figures. GBP 10 a year in years 1 to 5 gave 12.32 and
  now gives 10. Results are the same when `years` runs from 0 without gaps.

* `gb_carbon_npv()` records 2025 as the price year when you do not set one. It
  recorded the first year of the emissions.

* `gb_compare(by = "bcr")` now sorts the printed table. It says "Highest NPV" and
  "Highest BCR", not "Preferred": the Green Book does not choose on either alone.

* Horizons count the years after year 0, so 60 years is reported as 60, not 61.

* `gb_validate()` no longer reports a rounding error as a mistake in appraisals
  of about GBP 1bn a year. `n_checks` is now the number of checks that applied.
  It was always 9.

## Mistakes that now stop

* **`NULL` was read as the first choice.** `gb_carbon_value(2030, scenario =
  NULL)` and `gb_wellby(1, 1, scenario = NULL)` gave the low value, about a half
  and three quarters of the central one, and `gb_optimism_bias(NULL)` gave the
  figure for standard buildings. This can happen when a setting is missing from a
  list. Names must now be given, and in full: `"non_standard_b"` used to work.

* Percentages typed as whole numbers, such as an optimism bias of `51`; calendar
  years where years from the start are needed, which discounted everything to
  about zero with `vintage = "2003"`; infinite and empty values; a negative
  number of people; a negative `eta`; and a change in life satisfaction of more
  than 10 points.

* Every message names the argument, and says what it should be. On a computer
  without the rlang package, every one was replaced by "there is no package
  called 'rlang'". It is now installed with greenbook.

## Things that now warn

* `gb_dist_weight()` with incomes and a reference more than a hundred times apart,
  such as pounds against thousands of pounds.

* Costs typed as negative numbers, because they count as benefits.

* `gb_compare()` with options in different price years or at different discount rates.

* `gb_dist_weight()` without a national median or `income_data`, because the weights
  then compare the people affected only with each other.

* `gb_compare()` with options that run for different lengths of time (a message, not a
  warning).

* `gb_cost_per_unit()` with an appraisal from `gb_npv()`, which has no separate
  costs.

* `ob_mitigation` without `ob`.

## Help

* `gb_wellby()` says to discount at the standard rate, as HM Treasury's guidance of
  October 2026 does for every proposal except overseas aid.

* `gb_stpr()` says that transport appraisals keep 2.25 percent after year 125, and
  that the Green Book gives that rate for "year 76 onwards" with no end. It also says
  that nothing in year 0 is discounted.

* The help for carbon values gives the government's rule for years after 2050,
  and says that one series has covered every sector since September 2021.

* Every reference was looked up, and five were corrected.

* The guides and the README are new. Their figures come from the code.

# greenbook 0.3.0

This release corrects bundled values and labels that did not match their
published sources. Each value was checked against the source document. A
new test pins every bundled parameter to its source, and the discount
factor functions now reproduce all 552 factors in HM Treasury's published
tables to four decimal places. **Results change** for QALY values, the NICE
thresholds, the VPF, carbon values without `base_year`, the 2003 health and
reduced discount schedules, and outsourcing optimism bias.

## Corrections (results change)

* `gb_qaly()`: the Green Book's GBP 70,000 per QALY is in 2020-21 prices
  (Green Book, October 2026, paragraph 8.57), not 2024 prices, so rebased
  values were about 15 percent too low. `gb_qaly(1, base_year = 2025)` now
  gives about GBP 85,158 instead of GBP 72,488. The value comes from the
  Green Book itself, not DHSC guidance.

* `gb_qaly()` NICE thresholds are now GBP 25,000 and GBP 35,000 per QALY
  gained, following NICE's manual update in March 2026 (previously GBP
  20,000 and GBP 30,000). The thresholds have no price base, so they are no
  longer deflated: supplying `base_year` for them warns and returns them
  unchanged.

* `gb_vpf()` now returns the TAG data book v2.03 (May 2026), Table A4.1.1:
  GBP 2,483,360 for willingness to pay, in 2023 prices and 2023 values. It
  was GBP 2,474,341, from the superseded December 2025 book. Other years
  were the 2023 figure grown at a flat 2 percent a year, a series no source
  publishes, labelled as that year's prices. `year` now rebases the 2023
  value to that year's prices with `gb_deflator()`, as documented, and
  defaults to 2023 rather than 2024. The documentation's GBP 2.153m and
  GBP 1.958m, which appear in no source, are removed.

* `gb_carbon_value()` and `gb_carbon_npv()` use DESNZ's October 2026 data
  tables (published 2 November 2026), which restate the carbon values in
  2025 prices instead of 2022 prices. Calls without `base_year` change: the
  central 2030 value moves from GBP 294.50 to GBP 336.70 per tCO2e. Every
  year rises by the same factor (1.143), so the real path is unchanged and
  calls that pass `base_year` return the same values to within a penny.
  DESNZ publishes carbon values for 2020 to 2050 only; the documentation no
  longer says 2100.

* `gb_stpr(vintage = "2003")` health schedule: 1.286 and 1.071 percent for
  years 31 to 75 and 76 to 125, stored unrounded as 3/7 of the standard
  rate, not 1.29 and 1.07 percent. With the rounded rates, 28 of the 61
  factors in HM Treasury's health table differed in the fourth decimal
  place. HM Treasury published health rates only to year 125; the rates
  greenbook used beyond it had no source, and asking for them is now an
  error. The reduced schedule is likewise stored unrounded, as 6/7 of the
  standard rate, and the last 2003 band is now open-ended (301 years and
  over) instead of stopping at year 1000.

* `gb_optimism_bias()`: Table 1 of the guidance measures optimism bias for
  outsourcing on operating expenditure. `"outsourcing"` returned its 41
  percent as a capital expenditure figure, and 15 percent for works
  duration, a figure the table does not contain. Use `dimension = "opex"`;
  other dimensions for outsourcing are now errors.

## Breaking changes

* `gb_metb()` has no default rate, and its `vintage` argument is defunct.
  No Green Book edition sets a marginal excess tax burden: the 2018 and
  2022 editions leave the cost of raising public funds out of shortlist
  appraisal (paragraph 5.9), and the 2026 edition says it should not
  generally be included (paragraph 6.44). The bundled 30 and 20 percent
  rates had no source and are removed. `gb_appraise(metb = TRUE)` now needs
  `metb_rate`, and `gb_validate()` warns when an appraisal applied a METB.

* The `"catastrophic"` schedule is renamed `"reduced"`. It is the 2003
  schedule with pure time preference excluded (February 2026 discounting
  guidance, Table 3.B), not with catastrophic risk excluded.
  `"catastrophic"` still works, with a warning.

## New features

* `gb_health_uplift()` applies the Green Book's 2 percent a year uplift to
  future real health values (paragraph 8.58), which replaced the health
  discount rate in October 2026. Under the default vintage, asking for the
  health schedule now points to it.

* `gb_vpf(series = "total")` returns the total value per fatality, GBP
  2,652,796, including net output and medical and ambulance costs.

* `gb_optimism_bias()` gains `bound = "lower"` and `dimension = "opex"`, and
  `gb_categories()` returns the lower bounds and operating expenditure
  columns.

## Documentation and data

* `gb_optimism_bias()` explains that the upper bounds are the average
  optimism bias found at outline business case stage (paragraph 3.3), so
  earlier stages may need more. Project type descriptions follow the
  guidance's definitions.

* `gb_validate()` no longer suggests a pure time preference sensitivity
  test under the October 2026 schedule, which no longer recommends one.

* The refresh scripts for carbon values and the VPF read the price base
  from the workbook instead of hard-coding it: the old carbon download
  address now serves the October 2026 file.

# greenbook 0.2.0

HM Treasury changed the Green Book discount rate on 28 October 2026,
adopting the recommendations of the Green Book Discount Rate Review 2026
(Freeman and Groom). This release makes the new schedule the default.
**Results change**: any appraisal run with default arguments now
discounts at a lower rate, so NPVs of projects with long-dated benefits
rise.

## Discounting

* New default schedule (`vintage = "2026-10"`): 3.00 percent for years 1
  to 30, 2.50 percent for years 31 to 75 and 2.25 percent for years 76 to
  125. It reproduces the discount factors in Annex A of the October 2026
  supplementary guidance to four decimal places.

* The October 2026 guidance says discounting is not meaningful beyond
  year 125 and that one rate applies to all proposals. Under the default
  vintage, years above 125 and the `"health"` and `"catastrophic"`
  schedules are therefore errors with a message pointing to the
  guidance, rather than being silently extrapolated or applied.

* The earlier schedule (3.5 percent declining to 1.0 percent, with the
  health and catastrophic-risk variants) is kept as `vintage = "2003"`.
  The edition labels `"2018"`, `"2020"`, `"2022"` and `"2026-02"` map to
  it, the February 2026 edition having kept the 3.5 percent rate.

* `gb_stpr()`, `gb_discount_factor()`, `gb_discount()`,
  `gb_schedule_table()`, `gb_carbon_npv()` and `gb_eanc()` gain a
  `vintage` argument. In `gb_npv()`, `gb_appraise()` and
  `gb_dist_weighted_npv()`, `vintage` was previously a label stored on
  the result; it now selects the schedule, and defaults to `"2026-10"`
  instead of `"2022"`. An unknown vintage is now an error at the point
  of appraisal.

* `gb_validate()` recognises the new vintages and reports, as
  information, when an appraisal uses the pre-October 2026 schedule.

## Distributional weights

* The default elasticity of marginal utility in `gb_dist_weight()` and
  `gb_dist_weighted_npv()` is now 1.25, the value in the updated Green
  Book, down from 1.3. Pass `eta = 1.3` to reproduce earlier results.

## Data

* GDP deflator refreshed to HM Treasury's October 2026 (Budget) release:
  ONS outturn to 2025 (2025 = 100) and, new, OBR forecasts for 2026 to
  2031, chained from the published growth rates. `gb_deflator()`,
  `gb_real()` and `gb_rebase()` can now express values in 2025 and 2026
  prices; previously they stopped at 2024. A `type` column marks forecast
  years. `data-raw/gdp_deflator.R` now locates the latest release through
  the GOV.UK Content API.

* `inst/CITATION` takes the version number from `DESCRIPTION`.

# greenbook 0.1.1

* Maintainer email corrected to `charlesfcoverdale@gmail.com`. The CRAN
  record for 0.1.0 carried `charles.f.coverdale@gmail.com`, which put
  greenbook on a separate maintainer check-results page from the rest of
  my packages. Both addresses reach the same inbox; this aligns the CRAN
  record with every other package I maintain.

* Corrected the description of the `"catastrophic"` STPR schedule in
  `gb_stpr()` and `gb_discount_factor()`. It previously read as the
  schedule to use "for projects where catastrophic risk dominates",
  which inverts the guidance. The 3.0 percent schedule is the standard
  schedule with the catastrophic-risk element of pure time preference
  removed, and is for appraisals that already model that risk
  explicitly, so it is not counted twice. Using it because a project
  looks risky would understate the discount rate. Added a `@details`
  note identifying the 0.5 percentage point difference.

* Refreshed every Green Book citation to the 2026 edition (published 5
  February 2026). The 2026 edition is a substantial restructuring: most
  annexes were merged into the core chapters, and the only surviving annex
  is "Annex A: Private finance models". References to "Annex A6"
  (discounting) and "Annex A3" (distributional analysis) therefore no
  longer resolve, and "Annex A on appraisal: equivalent annual cost" would
  now point at private finance models. Each citation was rechecked against
  the 2026 text rather than having its year swapped: discounting and
  inflation now sit in chapter 6, distributional analysis in chapter 7, and
  valuation of social costs and benefits in chapter 8. Equivalent annual
  cost does not appear in the 2026 main text, so `gb_eanc()` now cites the
  supplementary discounting guidance.

* Replaced the superseded "HM Treasury (2003). Green Book Supplementary
  Guidance: Discounting" reference in `gb_stpr()` and
  `gb_discount_factor()` with the current supplementary guidance and its
  gov.uk link.

* `gb_metb()` no longer claims 20 percent as a 2026 Green Book figure. The
  2026 edition specifies no uplift at all and states that "Practitioners
  should not generally include these costs in appraisal", because most
  proposals are funded from pre-determined departmental budgets so the cost
  of raising the funds does not differ between the options being compared.
  The one exception it gives is private finance model options. The bundled
  `metb.csv` note for 2026 previously read "Maintained at 20 percent in
  Green Book 2026", which was wrong. `vintage = "2026"` now warns that the
  figure is carried forward from 2022 rather than set by the 2026 edition,
  and a new documentation section explains when the function still applies.
  The returned value is unchanged, so existing code keeps working.

No changes to any returned value. The STPR schedule itself is unchanged.

# greenbook 0.1.0

* Initial release. Implements Phase 1 to Phase 3 cost-benefit
  analysis primitives from HM Treasury Green Book guidance.

## Discounting

* `gb_stpr()`, `gb_discount_factor()`, `gb_discount()`: kinked
  Social Time Preference Rate (standard, health, catastrophic-risk
  variants) and discount factors.
* `gb_npv()`, `gb_eanc()`: net present value and equivalent annual
  net cost.

## Real-terms rebasing

* `gb_deflator()`, `gb_real()`, `gb_rebase()`: GDP-deflator factors
  and real-terms conversion against a bundled vintage.

## Optimism bias

* `gb_optimism_bias()`, `gb_apply_ob()`, `gb_categories()`: lookups
  for the Mott MacDonald (2002) upper bounds across six project
  categories with mitigation factor support.

## Distributional analysis

* `gb_dist_weight()`, `gb_dist_weighted_npv()`: iso-elastic
  distributional weights using Green Book default eta = 1.3.

## Adjustments

* `gb_metb()`: Marginal Excess Tax Burden uplift with vintage
  lookup (20 percent in 2018+, 30 percent historical).

## Valuation library

* `gb_wellby()`: WELLBY conversion to GBP per HMT Wellbeing
  Guidance (July 2021). Central GBP 13,000 in 2019 prices.
* `gb_vpf()`: Value of Preventing a Fatality per DfT TAG.
  GBP 2.153 million in 2024 prices.
* `gb_qaly()`: Quality-Adjusted Life Year per DHSC supplementary
  Green Book guidance (GBP 70k) plus NICE thresholds.

## Carbon

* `gb_carbon_value()`: DESNZ Carbon Values for Appraisal,
  central / low / high paths, traded and non-traded sectors.
* `gb_carbon_npv()`: NPV of an emissions path with full
  discounting and rebasing.

## High-level appraisal

* `gb_appraise()`: end-to-end appraisal in one call. Optionally
  applies optimism bias and METB to costs, then computes NPV
  and BCR with full provenance.
* `gb_compare()`: side-by-side comparison of two or more options
  with NPV / BCR / EANC ranking and preferred-option selection.
* `gb_progression()`: track an appraisal across SOC, OBC, FBC
  business case stages.
* `gb_place_based()`: aggregate sub-projects into a place-based
  business case (per Green Book 2026), with optional synergy uplift.
* `gb_economic_case()`: wrap an appraisal in Five Case Model
  Economic Case structure (CSFs, options, monetised summary,
  non-monetised, VfM, recommendation).
* `gb_validate()`: lint an appraisal for sign-convention,
  base-year, schedule, and consistency errors.

## Risk

* `gb_risk_register()`: build a risk register with monetised
  exposure (probability x impact), aggregate by category, and
  optionally risk-adjust an appraisal NPV.

## Sensitivity

* `gb_sensitivity_ob()`: optimism bias sensitivity sweep across
  a vector of mitigation factors. Required at every Green Book
  business case gateway.

## Reporting

* `gb_headline()`: one-page summary with NPV, BCR, EANC, payback,
  and provenance.
* `gb_cost_per_unit()`: cost-effectiveness ratio (PV cost per
  QALY, WELLBY, tCO2e, etc.).
* `gb_to_latex()`: render an appraisal as a LaTeX table.
* `gb_to_excel()`: multi-sheet Excel export (requires
  `openxlsx`).
* `gb_to_word()`: one-page Word document export (requires
  `officer` and `flextable`).

## Lookups and provenance

* `gb_schedule_table()`, `gb_data_versions()`: tibble of the STPR
  schedule and vintage metadata for all eight bundled parameter
  tables (STPR, GDP deflator, optimism bias, METB, WELLBY, VPF,
  QALY, carbon values).
* `gb_appraisal` S3 class with `print()`, `summary()`, `format()`
  methods. The `summary()` method renders BCR, optimism bias,
  METB, distributional eta, and unweighted NPV when present.
