#' Wellbeing valuation in GBP (WELLBY)
#'
#' Monetises a life-satisfaction change as Well-being Adjusted
#' Life Years (WELLBYs) per HMT Wellbeing Guidance for Appraisal
#' (July 2021). One WELLBY equals a one-point change in life
#' satisfaction on a 0 to 10 scale, for one person, for one year.
#' The central published unit value is GBP 13,000 in 2019 prices,
#' with a low-high sensitivity of GBP 10,000 to GBP 16,000.
#'
#' @param life_satisfaction_change Numeric scalar or vector. Change
#'   in life satisfaction on the 0 to 10 scale (signed; can be
#'   positive or negative).
#' @param persons Number of people experiencing the change.
#' @param years Duration in years. Default `1`.
#' @param base_year Optional integer base year to express the
#'   monetary value in. If `NULL` (default), the published 2019
#'   price is returned. Otherwise the value is uplifted via
#'   `gb_deflator()` to `base_year` prices.
#' @param scenario One of `"low"`, `"central"` (default), `"high"`.
#'
#' @return A numeric scalar or vector: the WELLBY value in GBP at
#'   the requested base year.
#'
#' @details
#' Rebasing changes only the price base. HMT's guidance (July 2021,
#' section on price year and discounting) also uprates the 2019 value by
#' growth in real GDP per head, raised to the power 1.3. greenbook does
#' not apply that uplift, so `gb_wellby(1, 1, base_year = 2025)` is the
#' 2019 value in 2025 prices. For the full uprating, multiply the result
#' by `(GDP per head in base_year / GDP per head in 2019)^1.3`, with GDP
#' per head in real terms.
#'
#' @references HM Treasury (2021). Wellbeing Guidance for Appraisal:
#'   Supplementary Green Book Guidance.
#'
#' @family valuation
#' @seealso [gb_vpf()], [gb_qaly()].
#'
#' @export
#' @examples
#' # 1-point lift in life satisfaction for 100 people for 5 years
#' gb_wellby(1, persons = 100, years = 5)
#' gb_wellby(1, persons = 100, years = 5, scenario = "low")
#' # Express in 2024 prices
#' gb_wellby(1, persons = 100, years = 5, base_year = 2024)
gb_wellby <- function(life_satisfaction_change, persons, years = 1,
                      base_year = NULL, scenario = "central") {
  validate_numeric(life_satisfaction_change, "life_satisfaction_change")
  validate_numeric(persons, "persons", require_positive = FALSE)
  validate_numeric(years, "years")
  scenario <- match.arg(scenario, c("low", "central", "high"))

  tbl <- .read_wellby()
  unit_2019 <- tbl$value_gbp[tbl$scenario == scenario]
  pub_base <- tbl$base_year[tbl$scenario == scenario]

  if (!is.null(base_year) && base_year != pub_base) {
    unit <- unit_2019 * gb_deflator(pub_base, base_year)
  } else {
    unit <- unit_2019
  }

  life_satisfaction_change * persons * years * unit
}

#' Value of Preventing a Fatality
#'
#' Returns DfT's Value of Preventing a Fatality (VPF) from the TAG data
#' book, optionally rebased to another year's prices. TAG v2.04 (December
#' 2026) gives GBP 2,480,451 for the willingness-to-pay element and
#' GBP 2,649,735 in total, both in 2023 prices and 2023 values.
#'
#' @param year Integer scalar. The year whose prices the value is
#'   expressed in. Default `2023`, TAG's published price base, which
#'   returns the published figure. Other years are rebased with
#'   [gb_deflator()].
#' @param series Character. `"central"` (default) is the
#'   willingness-to-pay element, the figure usually quoted as the VPF.
#'   `"total"` adds net output and medical and ambulance costs.
#'
#' @return Numeric scalar: the VPF in GBP at `year` prices.
#'
#' @details
#' Rebasing changes only the price base. TAG publishes the VPF in 2023
#' values and uprates it for later years in line with growth in real
#' GDP per head (notes to Table A4.1.1). greenbook does not apply that
#' uplift, so `gb_vpf(2025)` is the 2023 value expressed in 2025 prices.
#' Before version 0.3.0, other years were the 2023 figure grown at a flat
#' 2 percent a year and labelled as that year's prices; that series had
#' no published source and has been removed.
#'
#' @references Department for Transport (2026). TAG data book v2.04
#'   (December 2026), Table A4.1.1, Average value of prevention per casualty
#'   by severity and element of cost.
#'   \url{https://www.gov.uk/government/publications/tag-data-book}
#'
#'   HM Treasury (2026). The Green Book (October 2026), paragraph 8.55.
#'
#' @family valuation
#' @seealso [gb_wellby()], [gb_qaly()], [gb_deflator()].
#'
#' @export
#' @examples
#' gb_vpf()
#' gb_vpf(series = "total")
#' gb_vpf(2025) # 2023 value in 2025 prices
gb_vpf <- function(year = 2023, series = "central") {
  series <- match.arg(series, c("central", "total"))
  validate_year(year, "year", min_year = 1900L)
  if (length(year) != 1L) cli::cli_abort("{.arg year} must be scalar.")

  tbl <- .read_vpf()
  row <- tbl[tbl$series == series, , drop = FALSE]
  value <- row$value_gbp
  if (year != row$price_base) {
    value <- value * gb_deflator(row$price_base, year)
  }
  value
}

#' Value of a Quality-Adjusted Life Year
#'
#' Returns the monetary value of QALYs gained or lost. The default is
#' the Green Book's willingness-to-pay value of GBP 70,000 per QALY in
#' 2020-21 prices (Green Book, October 2026, paragraph 8.57). NICE's
#' cost-effectiveness thresholds for health technology evaluation are
#' also available: GBP 25,000 to GBP 35,000 per QALY gained since NICE
#' updated its manual in March 2026 (previously GBP 20,000 to GBP
#' 30,000). NICE applies the new range once regulations give it the
#' power to do so.
#'
#' @param qalys Numeric scalar or vector. Quality-Adjusted Life
#'   Years gained or lost.
#' @param scenario One of `"dhsc"` (default, the Green Book value of
#'   GBP 70,000), `"nice_lower"` (GBP 25,000) or `"nice_upper"`
#'   (GBP 35,000).
#' @param base_year Optional integer year to express the Green Book
#'   value in. If `NULL`, the value is returned in 2020-21 prices. NICE's
#'   thresholds are not in any price base, so they are never rebased and
#'   `base_year` is ignored for them, with a warning.
#'
#' @return A numeric scalar or vector: monetised value in GBP.
#'
#' @details
#' greenbook bundles calendar-year deflators, so the 2020-21 price base
#' is rebased from calendar year 2020. HM Treasury's financial-year
#' series gives a result within 0.2 percent of this. For example,
#' `gb_qaly(1, base_year = 2025)` gives about GBP 85,158.
#'
#' The Green Book also says the value of future real health effects
#' should be uprated by 2 percent a year (paragraph 8.58). Apply that
#' with [gb_health_uplift()] before discounting.
#'
#' Before version 0.3.0 the Green Book value was treated as 2024 prices,
#' which understated rebased values by about 15 percent, and the NICE
#' thresholds were the pre-2026 range and were deflated as if they had
#' a price base.
#'
#' @references HM Treasury (2026). The Green Book: Central Government
#'   Guidance on Appraisal and Evaluation (October 2026), paragraphs
#'   8.57 and 8.58.
#'
#'   NICE (2026). NICE health technology evaluations: the manual
#'   (PMG36, updated March 2026), sections 6.3.4 to 6.3.8.
#'
#' @family valuation
#' @seealso [gb_health_uplift()], [gb_wellby()], [gb_vpf()].
#'
#' @export
#' @examples
#' gb_qaly(1)
#' gb_qaly(1, base_year = 2025)
#' gb_qaly(1, scenario = "nice_upper")
gb_qaly <- function(qalys, scenario = "dhsc", base_year = NULL) {
  validate_numeric(qalys, "qalys")
  scenario <- match.arg(scenario, c("dhsc", "nice_lower", "nice_upper"))

  tbl <- .read_qaly()
  row <- tbl[tbl$scenario == scenario, , drop = FALSE]
  unit <- row$value_gbp

  if (!is.null(base_year)) {
    if (is.na(row$base_year)) {
      cli::cli_warn(c(
        "NICE's thresholds are not in a price base, so {.arg base_year} is ignored.",
        "i" = "The threshold is returned unchanged."
      ))
    } else if (base_year != row$base_year) {
      unit <- unit * gb_deflator(row$base_year, base_year)
    }
  }

  qalys * unit
}

#' Uprate future health values by 2 percent a year
#'
#' Applies the Green Book's uplift to the value of future real health
#' effects. Since October 2026 the Green Book has had no health discount
#' rate. Instead, the value of future real health effects is uprated by
#' 2 percent a year and then discounted at the standard STPR (Green Book,
#' October 2026, paragraph 8.58). HM Treasury describes this as
#' equivalent to the old approach of discounting health at a lower rate.
#'
#' @param values Numeric vector of real health values, for example
#'   QALYs monetised with [gb_qaly()], one per year.
#' @param years Integer vector of years from the base year, matching
#'   `values`. Defaults to `0, 1, 2, ...`. Year 0 is not uprated.
#' @param rate Numeric scalar. Annual uplift as a decimal. Default
#'   `0.02`, the Green Book value.
#'
#' @return A numeric vector the same length as `values`: `values * (1 +
#'   rate)^years`.
#'
#' @references HM Treasury (2026). The Green Book: Central Government
#'   Guidance on Appraisal and Evaluation (October 2026), paragraph 8.58.
#'
#'   HM Treasury (2026). Green Book Discount Rate Review: HM Treasury
#'   response (October 2026).
#'
#' @family valuation
#' @seealso [gb_qaly()], [gb_discount()], [gb_stpr()].
#'
#' @export
#' @examples
#' # 10 QALYs a year for five years, valued, uprated and discounted
#' health <- gb_health_uplift(gb_qaly(rep(10, 5)))
#' sum(gb_discount(health))
gb_health_uplift <- function(values, years = seq_along(values) - 1L,
                             rate = 0.02) {
  validate_numeric(values, "values")
  validate_year(years, "years", min_year = 0L)
  validate_numeric(rate, "rate")
  if (length(values) != length(years)) {
    cli::cli_abort("{.arg values} and {.arg years} must have equal length.")
  }
  if (length(rate) != 1L) cli::cli_abort("{.arg rate} must be scalar.")
  values * (1 + rate)^years
}
