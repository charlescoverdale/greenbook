#' Value of a change in wellbeing
#'
#' Puts a money value on a change in life satisfaction, using the WELLBY: one
#' point on a scale of 0 to 10, for one person, for one year. HM Treasury values
#' it at GBP 13,000 in 2019 prices, with a range of GBP 10,000 to GBP 16,000.
#'
#' @param life_satisfaction_change Points on the 0 to 10 scale, up or down.
#' @param persons How many people it affects.
#' @param years How long it lasts, in years. Default `1`. The result is the
#'   total over that time, **not discounted**: see Discounting.
#' @param base_year The price year you want. By default the values are in 2019
#'   prices, as published. Another year moves them with [gb_deflator()].
#' @param scenario `"central"` (default), `"low"` or `"high"`.
#' @param income_ratio Real GDP per head in `base_year`, divided by the same in
#'   2019, such as `1.02`. It raises the value with incomes, as HM Treasury's
#'   guidance says always to do. The default, `NULL`, leaves that step out. See
#'   Rising incomes.
#'
#' @return Numbers, in GBP: one for each set of inputs.
#'
#' @section Discounting:
#' This function never discounts. Value one year at a time and discount the stream
#' at the standard rate. HM Treasury's guidance of October 2026 says to use that rate
#' for every proposal except overseas aid (paragraphs 3.1 and 3.2). One point for one
#' person over 30 years is then worth GBP 262,450:
#' `sum(gb_discount(gb_wellby(rep(1, 30), 1)))`. Without discounting it is
#' GBP 390,000.
#'
#' One question is open: whether the value should also rise over the years. The 2021
#' guidance on wellbeing discounts at the health rate, which has since been
#' withdrawn. For health, the Green Book makes up for that by raising the value of
#' future effects by 2 percent a year (paragraph 8.58). It does not say whether to do
#' that for wellbeing, and HM Treasury has said that it will work on the question for
#' social benefits other than health. Two totals to test your result with:
#'
#' * raised by 2 percent a year, like health,
#'   `sum(gb_discount(gb_health_uplift(gb_wellby(rep(1, 30), 1))))`: GBP 339,762
#' * the guidance of 2021,
#'   `sum(gb_discount(gb_wellby(rep(1, 30), 1), schedule = "health", vintage = "2003"))`:
#'   GBP 316,889
#'
#' @section Rising incomes:
#' `base_year` changes the prices only. The guidance also multiplies the value by
#' `income_ratio^1.3` (page 57), and says that it "should always be uprated to the
#' appraisal base year" that way. Real GDP per head is in the `Annual Parameters`
#' sheet of the Department for Transport's
#' [TAG data book](https://www.gov.uk/government/publications/tag-data-book): 151.58
#' in 2019 and a forecast of 154.85 in 2026 (version 2.04). So for 2026 the ratio is
#' 1.0216, which adds 2.8 percent.
#'
#' @references HM Treasury (2021). Wellbeing Guidance for Appraisal:
#'   Supplementary Green Book Guidance.
#'   \url{https://www.gov.uk/government/publications/green-book-supplementary-guidance-wellbeing}
#'
#'   HM Treasury (2026). Green Book supplementary guidance: discounting. Updated
#'   28 October 2026.
#'   \url{https://www.gov.uk/government/publications/green-book-supplementary-guidance-discounting}
#'
#' @family valuation
#'
#' @export
#' @examples
#' # Life satisfaction half a point higher for 100 people for a year
#' gb_wellby(0.5, persons = 100)
#' gb_wellby(0.5, persons = 100, base_year = 2026, income_ratio = 1.0216)
#' gb_wellby(0.5, persons = 100, scenario = "low")
gb_wellby <- function(life_satisfaction_change, persons, years = 1,
                      base_year = NULL, scenario = "central", income_ratio = NULL) {
  .check_numbers(life_satisfaction_change, "life_satisfaction_change")
  .check_numbers(persons, "persons")
  .check_numbers(years, "years")
  .choose(scenario, c("low", "central", "high"), "scenario")
  if (any(abs(life_satisfaction_change) > 10)) {
    cli::cli_abort("{.arg life_satisfaction_change} is on a 0 to 10 scale, so it cannot be more than 10 points.")
  }
  if (any(persons < 0)) cli::cli_abort("{.arg persons} cannot be negative.")
  if (any(years < 0)) cli::cli_abort("{.arg years} cannot be negative.")
  if (any(years >= 1900)) {
    cli::cli_abort("{.arg years} is how long the change lasts, not a calendar year. For the price year, use {.arg base_year}.")
  }
  lengths <- c(length(life_satisfaction_change), length(persons), length(years))
  if (length(unique(lengths[lengths > 1L])) > 1L) {
    cli::cli_abort("{.arg life_satisfaction_change}, {.arg persons} and {.arg years} must have the same length, or length 1.")
  }

  tbl <- .read_table("wellby")
  row <- tbl[tbl$scenario == scenario, ]
  value <- .in_prices_of(row$value_gbp, published = row$base_year, to = base_year)
  income <- .income_step(income_ratio, moved = !is.null(base_year) && base_year != row$base_year)
  life_satisfaction_change * persons * years * value * income^1.3
}

# Real GDP per head as a multiple of what it was in the year of the published value.
# Without it the price year has moved and incomes have not, so say that once.
.income_step <- function(income_ratio, moved, call = parent.frame()) {
  if (is.null(income_ratio)) {
    if (moved) {
      cli::cli_inform(c(
        "i" = "This changes the prices only. Government guidance also raises the value with real GDP per head: see {.arg income_ratio}."
      ), .frequency = "once", .frequency_id = "greenbook_income_ratio")
    }
    return(1)
  }
  .check_numbers(income_ratio, "income_ratio", one = TRUE, call = call)
  # The deflator starts in 1990, when real GDP per head was 0.66 of its level in 2019 and 2023
  if (income_ratio < 0.5 || income_ratio > 1.5) {
    cli::cli_abort(c(
      "{.arg income_ratio} is {income_ratio}. It must be a ratio near 1.",
      "i" = "It is real GDP per head in the new year divided by that in the year of the published value, such as 1.02."
    ), call = call)
  }
  income_ratio
}

#' Value of preventing a fatality
#'
#' Returns the Department for Transport's value of preventing one death. This is
#' what people would pay between them for small cuts in risk that add up to one
#' death fewer. It is not the value of a life.
#'
#' @param year The price year you want. Default `2023`, the prices TAG uses.
#'   Another year moves the figure with [gb_deflator()].
#' @param series Which figure. See the next section.
#' @param income_ratio Real GDP per head in `year`, divided by the same in 2023, such
#'   as `1.02`. It raises the value with incomes, as TAG does. The default, `NULL`,
#'   leaves that step out. See Rising incomes.
#'
#' @return A single number, in GBP.
#'
#' @section Two figures, and which is the default:
#' The Transport Analysis Guidance (TAG) data book gives two figures that people
#' call the VPF. Both are in 2023 prices.
#'
#' * `"central"`, **the default**, is GBP 2,480,451: what people are willing to
#'   pay for a small cut in the risk of dying.
#' * `"total"`, the alternative, is GBP 2,649,735, or 7 percent more. It adds the
#'   economic output lost to others, and medical and ambulance costs.
#'
#' The Green Book describes the VPF as the value of a small change in risk
#' (paragraph 8.55), which fits the first. TAG counts losses to society as part
#' of the value of preventing a fatality (unit A4.1, paragraphs 2.2.1 and
#' 2.2.2), which fits the second. For road casualties under TAG, use `"total"`.
#' Say which one you used.
#'
#' @section Rising incomes:
#' **`year` changes the prices only.** `gb_vpf(2026)` is the 2023 value in 2026
#' prices. The value that TAG gives for 2026 also rises with incomes, in two steps
#' (unit A4.1, paragraphs 2.2.13 and 2.2.14):
#'
#' * From 2023 to the year the appraisal starts, what people are willing to pay rises
#'   with real GDP per head, by `income_ratio^1.25`. The other parts of `"total"` rise
#'   by `income_ratio`. Real GDP per head is in the `Annual Parameters` sheet of the TAG
#'   data book: 151.58 in 2023 and a forecast of 154.85 in 2026 (version 2.04). So for
#'   2026 the ratio is 1.0216, which adds 2.7 percent. The power of 1.25 is the one in
#'   unit A4.1, and the data book's own Table A4.1.1 uses 1.3, which would give
#'   0.1 percent more for 2026.
#' * After that, the willingness to pay rises by 2 percent a year before discounting,
#'   as in the Green Book (paragraph 8.58). Use [gb_health_uplift()]. Over 60 years this
#'   adds about 60 percent. TAG raises the other parts by 1.5 percent a year.
#'
#' @references
#' Department for Transport (2026). TAG data book v2.04 (December 2026), Table
#' A4.1.1.
#' \url{https://www.gov.uk/government/publications/tag-data-book}
#'
#' Department for Transport (2026). TAG unit A4.1: social impact appraisal
#' (December 2026).
#'
#' HM Treasury (2026). The Green Book (October 2026), paragraphs 8.55 and 8.58.
#'
#' @family valuation
#'
#' @export
#' @examples
#' gb_vpf()
#' gb_vpf(series = "total")
#' gb_vpf(2026, income_ratio = 1.0216)
gb_vpf <- function(year = 2023, series = "central", income_ratio = NULL) {
  .check_years(year, "year", one = TRUE)
  .choose(series, c("central", "total"), "series")
  tbl <- .read_table("vpf")
  central <- tbl$value_gbp[tbl$series == "central"]
  other <- tbl$value_gbp[tbl$series == series] - central
  published <- tbl$price_base[tbl$series == series]
  income <- .income_step(income_ratio, moved = year != published)
  .in_prices_of(central * income^1.25 + other * income, published = published, to = year, arg = "year")
}

#' Value of a year in good health
#'
#' Puts a money value on quality-adjusted life years (QALYs). One QALY is one
#' year of life in full health. The Green Book values it at GBP 70,000 in
#' 2020-21 prices.
#'
#' @param qalys How many QALYs, gained or lost.
#' @param scenario `"dhsc"` (default) for the Green Book's value. The other two
#'   are the range NICE uses to decide what the NHS should pay for:
#'   `"nice_lower"` is GBP 25,000 and `"nice_upper"` GBP 35,000 for each QALY
#'   gained.
#' @param base_year The price year you want. By default the Green Book's value
#'   is in 2020-21 prices, as published. NICE's figures have no price year, so
#'   `base_year` is ignored for them, with a warning.
#'
#' @return A numeric vector as long as `qalys`, in GBP.
#'
#' @details
#' Use the Green Book's value to appraise a policy. NICE's range is a rule about
#' the NHS budget. It went up in March 2026, from GBP 20,000 to 30,000. For
#' highly specialised technologies NICE uses GBP 100,000, which is not here.
#'
#' The value of future health effects rises by 2 percent a year (Green Book,
#' paragraph 8.58). Apply that with [gb_health_uplift()] before discounting.
#'
#' The deflators in this package are for calendar years, so 2020-21 prices are
#' treated as 2020 prices. That gives GBP 85,158 in 2025 prices. Starting from
#' 2020-21 in HM Treasury's series for financial years gives GBP 85,040 for
#' 2025-26. The two are within 1 percent of each other for every year from 2021
#' to 2031.
#'
#' @references
#' HM Treasury (2026). The Green Book (October 2026), paragraphs 8.57 and 8.58.
#'
#' NICE (2026). NICE technology appraisal and highly specialised technologies
#' guidance: the manual (PMG36), sections 6.3.4 to 6.3.8.
#' \url{https://www.nice.org.uk/process/pmg36/chapter/committee-recommendations-2}
#'
#' @family valuation
#'
#' @export
#' @examples
#' gb_qaly(1)
#' gb_qaly(1, base_year = 2026)
#' gb_qaly(1, scenario = "nice_upper")
gb_qaly <- function(qalys, scenario = "dhsc", base_year = NULL) {
  .check_numbers(qalys, "qalys")
  .choose(scenario, c("dhsc", "nice_lower", "nice_upper"), "scenario")
  .check_price_year(base_year)

  tbl <- .read_table("qaly")
  row <- tbl[tbl$scenario == scenario, ]
  if (is.na(row$base_year)) {
    if (!is.null(base_year)) {
      cli::cli_warn("NICE's figures have no price year, so {.arg base_year} is ignored.")
    }
    return(qalys * row$value_gbp)
  }
  qalys * .in_prices_of(row$value_gbp, published = row$base_year, to = base_year)
}

#' Raise the value of future health effects
#'
#' The value of health effects goes up as people get richer. The Green Book
#' allows for that by raising it by 2 percent a year, and then discounting at
#' the standard rate (paragraph 8.58). This does the first step.
#'
#' @param values Numbers: the value of the health effects in each year, for
#'   example from [gb_qaly()].
#' @param years Whole numbers counted from the start of the appraisal (`0`, `1`,
#'   `2`, ...), one for each value. By default the first value is in year 0,
#'   which is not raised.
#' @param rate The yearly rise as a decimal. Default `0.02`, the Green Book's.
#'
#' @return A numeric vector as long as `values`: `values * (1 + rate)^years`.
#'
#' @details
#' This took the place of the lower discount rate for health in October 2026.
#' **Use one or the other.** The old health rate, `schedule = "health"` with
#' `vintage = "2003"`, already has the rise in it, and using both counts it
#' twice.
#'
#' HM Treasury calls the two approaches equivalent, but the standard rate came
#' down at the same time, so results differ. Ten QALYs a year for 30 years are
#' worth GBP 18.3m now, against GBP 17.1m with the old health rate.
#'
#' @references
#' HM Treasury (2026). The Green Book (October 2026), paragraph 8.58.
#'
#' HM Treasury (2026). Green Book Discount Rate Review: HM Treasury response,
#' paragraph 2.6.
#' \url{https://www.gov.uk/government/publications/green-book-discount-rate-review-2026}
#'
#' @family valuation
#'
#' @export
#' @examples
#' # 10 QALYs a year for five years: value them, raise them, discount them
#' health <- gb_health_uplift(gb_qaly(rep(10, 5)))
#' sum(gb_discount(health))
gb_health_uplift <- function(values, years = seq_along(values) - 1L,
                             rate = 0.02) {
  .check_numbers(values, "values")
  .check_count(years)
  .check_same_length(values, years, "values", "years")
  .check_between(rate, "rate", 0, 1, hint = "It is a decimal: use 0.02 for 2 percent.")
  values * (1 + rate)^years
}
