#' DESNZ carbon value for appraisal
#'
#' Returns the DESNZ Carbon Value for Appraisal in GBP per tonne of
#' CO2-equivalent at the published 2025 base-year prices, from the
#' October 2026 data tables. Three scenarios: low, central, high.
#'
#' @param year Integer scalar or vector. Year of the emission. Must
#'   be within the bundled DESNZ range.
#' @param scenario One of `"low"`, `"central"` (default), `"high"`.
#' @param base_year Optional integer to rebase the value via
#'   `gb_deflator()`. If `NULL`, the published 2025 base year is
#'   used.
#'
#' @return Numeric vector of GBP per tCO2e values.
#'
#' @details
#' Since September 2021 the government has published one series, in place of
#' separate traded and non-traded values. The October 2026 data tables put the
#' November 2023 path in 2025 prices (ONS September 2026 GDP deflator);
#' earlier releases of this package returned 2022 prices, which
#' `base_year = 2022` reproduces.
#'
#' The published values cover 2020 to 2050. For later years, the government's
#' 2021 paper advises growing the 2050 value by 1.5 percent a year in real
#' terms: `gb_carbon_value(2050) * 1.015^(year - 2050)`. Stopping at 2050
#' instead leaves out half the value of a 60-year stream of emissions that
#' starts in 2026.
#'
#' @references DESNZ (2026). Valuation of Energy Use and Greenhouse
#'   Gas Emissions for Appraisal (updated 2 November 2026). Data tables
#'   1 to 18 (October 2026), Table 3.
#'
#'   Department for Business, Energy and Industrial Strategy (2021).
#'   Valuation of greenhouse gas emissions: for policy appraisal and
#'   evaluation.
#'   \url{https://www.gov.uk/government/publications/valuing-greenhouse-gas-emissions-in-policy-appraisal/valuation-of-greenhouse-gas-emissions-for-policy-appraisal-and-evaluation}
#'
#' @family carbon
#' @seealso [gb_carbon_npv()].
#'
#' @export
#' @examples
#' gb_carbon_value(2024)
#' gb_carbon_value(2020:2030)
#' gb_carbon_value(2030, scenario = "high")
gb_carbon_value <- function(year, scenario = "central", base_year = NULL) {
  scenario <- match.arg(scenario, c("low", "central", "high"))
  validate_year(year, "year", min_year = 1900L)

  tbl <- .read_carbon()
  rng <- range(tbl$year)
  if (any(year < rng[1]) || any(year > rng[2])) {
    cli::cli_abort(c(
      "{.arg year} outside bundled DESNZ carbon value range ({rng[1]} to {rng[2]}).",
      "i" = if (any(year > rng[2])) "For later years, government guidance grows the 2050 value by 1.5 percent a year: {.code gb_carbon_value(2050) * 1.015^(year - 2050)}."
    ))
  }

  rows <- tbl$scenario == scenario
  sub <- tbl[rows, ]
  pub_base <- sub$base_year[1]

  out <- vapply(year, function(y) {
    val <- sub$value_gbp_per_tco2e[sub$year == y]
    if (length(val) == 0L) {
      cli::cli_abort("No bundled value for year {.val {y}}.")
    }
    val
  }, numeric(1))

  if (!is.null(base_year) && base_year != pub_base) {
    out <- out * gb_deflator(pub_base, base_year)
  }
  out
}

#' Net present value of an emissions path
#'
#' Multiplies an emissions vector (tCO2e per year) by the DESNZ
#' carbon value at each year, then discounts under the kinked STPR.
#' Returns a `gb_appraisal` object.
#'
#' @param emissions Numeric vector of emissions per year, in tCO2e
#'   (positive = emitted, negative = avoided / abated).
#' @param years Integer vector of years matching `emissions`.
#' @param scenario One of `"low"`, `"central"` (default), `"high"`.
#' @param schedule One of `"standard"` (default), `"health"` or
#'   `"reduced"`. See [gb_stpr()].
#' @param vintage Discounting vintage, `"2026-10"` (default) or `"2003"`.
#'   See [gb_stpr()].
#' @param base_year Optional integer price base year for monetary values
#'   (e.g. `2024`). If supplied, carbon values are rebased via
#'   `gb_deflator()`. If `NULL`, values stay in the published 2025
#'   prices and the result records 2025. This sets the prices only, not
#'   the year discounted to: see Details.
#' @param sign Character. `"cost"` (default) treats positive
#'   `emissions` as a cost (negative cashflow); `"benefit"` treats
#'   positive as avoided emissions (positive cashflow).
#'
#' @return A `gb_appraisal` object.
#'
#' @details
#' The present value is as at the first year in `years`. If the rest of
#' the appraisal starts earlier, value the emissions with
#' [gb_carbon_value()] and discount them from the appraisal's own start
#' year, for example for an appraisal starting in 2024:
#' `gb_npv(-emissions * gb_carbon_value(years), years = years - 2024)`.
#' Adding the two present values without this step overstates the carbon
#' cost.
#'
#' @references DESNZ (2026). Valuation of Energy Use and Greenhouse
#'   Gas Emissions for Appraisal (updated 2 November 2026). HM Treasury (2026).
#'   The Green Book, chapter 8 (Valuation of social costs and social
#'   benefits).
#'
#' @family carbon
#' @seealso [gb_carbon_value()], [gb_npv()].
#'
#' @export
#' @examples
#' # 100 tCO2e emitted each year from 2024 to 2030
#' emissions <- rep(100, 7)
#' years <- 2024:2030
#' gb_carbon_npv(emissions, years, base_year = 2024)
gb_carbon_npv <- function(emissions, years,
                          scenario = "central",
                          schedule = "standard",
                          base_year = NULL,
                          sign = "cost",
                          vintage = "2026-10") {
  validate_numeric(emissions, "emissions")
  validate_year(years, "years", min_year = 1900L)
  if (length(emissions) != length(years)) {
    cli::cli_abort("{.arg emissions} and {.arg years} must have equal length.")
  }
  sign <- match.arg(sign, c("cost", "benefit"))

  values_per_t <- gb_carbon_value(years, scenario = scenario,
                                  base_year = base_year)
  cashflow <- emissions * values_per_t
  if (sign == "cost") cashflow <- -cashflow

  rel_years <- years - min(years)
  app <- gb_npv(cashflow, years = rel_years, schedule = schedule,
                base_year = base_year %||% .read_carbon()$base_year[1],
                vintage = vintage)
  app$emissions <- emissions
  app$years_calendar <- years
  app$carbon_scenario <- scenario
  app$emissions_sign <- sign
  app
}
