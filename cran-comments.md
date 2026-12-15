# CRAN submission comments: greenbook 0.3.0

## Purpose

This release corrects bundled parameter values that did not match their
published sources, found by checking every value against the source
documents:

* The QALY value is in 2020-21 prices, not 2024 prices, so rebased values
  were about 15 percent too low.
* NICE's cost-effectiveness thresholds are updated (March 2026) and no
  longer deflated, as they have no price base.
* The Value of Preventing a Fatality is updated to the current DfT data
  book and no longer extended to other years by an unsourced growth rate.
* DESNZ carbon values are refreshed to the October 2026 tables (2025
  prices).
* The pre-October 2026 health and reduced discount rates are stored
  unrounded, which reproduces HM Treasury's published discount factor
  tables exactly.
* Optimism bias for outsourcing is an operating expenditure figure.
* The marginal excess tax burden no longer has a default rate, because no
  Green Book edition sets one.

Some default results change, and two interfaces change: `gb_metb()` now
requires a rate, and the `"catastrophic"` discount schedule is renamed
`"reduced"` (the old name still works, with a warning). All changes are
documented in NEWS.md.

## R CMD check results

0 errors | 0 warnings | 0 notes (CRAN settings, R 4.5.2, macOS).

## Downstream dependencies

None on CRAN.
