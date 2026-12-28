#' Carbon values
#'
#' Returns the government's value of a tonne of greenhouse gas emissions, for
#' use in appraisal, by the year of the emission.
#'
#' @param year One or more years from 2020 to 2050: when the emission happens.
#' @param scenario `"central"` (default), `"low"` or `"high"`.
#' @param base_year The price year you want. By default the values are in 2025
#'   prices, as published. Another year moves them with [gb_deflator()].
#'
#' @return A numeric vector as long as `year`: GBP per tonne of CO2 equivalent.
#'
#' @details
#' The values are those of the Department for Energy Security and Net Zero
#' (DESNZ), data tables of October 2026. Compared with the tables of November
#' 2023 they are the same path in newer prices. One series covers every sector
#' since September 2021.
#'
#' The tables stop at 2050. The government's 2021 paper says how to go further:
#' raise the 2050 value by 1.5 percent a year in real terms, which is
#' `gb_carbon_value(2050) * 1.015^(year - 2050)`. Stopping at 2050 instead
#' leaves out half the value of a steady stream of emissions over 60 years from
#' 2026.
#'
#' @references
#' DESNZ (2026). Valuation of energy use and greenhouse gas emissions for
#' appraisal, updated 2 November 2026. Data tables 1 to 18, Table 3.
#' \url{https://www.gov.uk/government/publications/valuation-of-energy-use-and-greenhouse-gas-emissions-for-appraisal}
#'
#' Department for Business, Energy and Industrial Strategy (2021). Valuation of
#' greenhouse gas emissions: for policy appraisal and evaluation.
#' \url{https://www.gov.uk/government/publications/valuing-greenhouse-gas-emissions-in-policy-appraisal/valuation-of-greenhouse-gas-emissions-for-policy-appraisal-and-evaluation}
#'
#' @family carbon
#'
#' @export
#' @examples
#' gb_carbon_value(2026:2030)
#' gb_carbon_value(2030, scenario = "high")
#' gb_carbon_value(2030, base_year = 2026)
gb_carbon_value <- function(year, scenario = "central", base_year = NULL) {
  .carbon_values(year, "year", scenario, base_year)
}

.carbon_values <- function(year, arg, scenario, base_year, call = parent.frame()) {
  .check_years(year, arg, call = call)
  .choose(scenario, c("low", "central", "high"), "scenario", call = call)

  tbl <- .read_table("carbon_values")
  tbl <- tbl[tbl$scenario == scenario, ]
  found <- match(year, tbl$year)
  if (anyNA(found)) {
    cli::cli_abort(c(
      "{.arg {arg}} must be between {min(tbl$year)} and {max(tbl$year)}, the years with a published carbon value.",
      "i" = if (any(year > max(tbl$year))) {
        "For later years, government guidance raises the 2050 value by 1.5 percent a year: {.code gb_carbon_value(2050) * 1.015^(year - 2050)}."
      }
    ), call = call)
  }
  .in_prices_of(tbl$value_gbp_per_tco2e[found], published = tbl$base_year[1], to = base_year, call = call)
}

#' Present value of a stream of emissions
#'
#' Multiplies the emissions of each year by the carbon value for that year, and
#' discounts the result.
#'
#' @param emissions Numbers: tonnes of CO2 equivalent in each year.
#' @param years The calendar year of each, from 2020 to 2050.
#' @param scenario `"central"` (default), `"low"` or `"high"`.
#' @param schedule,vintage Which discount rates to use. See [gb_stpr()].
#' @param base_year The price year you want. By default the values are in 2025
#'   prices, as published. This sets the prices, not the year discounted to.
#' @param sign `"cost"` (default) if `emissions` are given off, or `"benefit"`
#'   if they are avoided.
#'
#' @return A `gb_appraisal`, as from [gb_npv()], that also holds `emissions`,
#'   `years_calendar`, `carbon_scenario` and `emissions_sign`.
#'
#' @details
#' **The present value is for the first year in `years`.** If the rest of your
#' appraisal starts earlier, adding the two overstates the carbon. Discount from
#' the year your appraisal starts instead. For one that starts in 2026:
#' `gb_npv(-emissions * gb_carbon_value(years), years = years - 2026)`.
#'
#' @inherit gb_carbon_value references
#'
#' @family carbon
#'
#' @export
#' @examples
#' # 100 tonnes a year from 2026 to 2032, in 2026 prices
#' gb_carbon_npv(rep(100, 7), years = 2026:2032, base_year = 2026)
gb_carbon_npv <- function(emissions, years,
                          scenario = "central",
                          schedule = "standard",
                          base_year = NULL,
                          sign = "cost",
                          vintage = "2026-10") {
  .check_numbers(emissions, "emissions")
  .check_numbers(years, "years")
  .check_same_length(emissions, years, "emissions", "years")
  .choose(sign, c("cost", "benefit"), "sign")

  cashflow <- emissions * .carbon_values(years, "years", scenario, base_year)
  if (sign == "cost") cashflow <- -cashflow

  app <- gb_npv(cashflow, years = years - min(years), schedule = schedule,
                base_year = base_year %||% .read_table("carbon_values")$base_year[1],
                vintage = vintage)
  app$emissions <- emissions
  app$years_calendar <- years
  app$carbon_scenario <- scenario
  app$emissions_sign <- sign
  app
}
