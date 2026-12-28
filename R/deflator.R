#' GDP deflator between two years
#'
#' Returns the number that turns the prices of one year into the prices of
#' another, from HM Treasury's GDP deflator at market prices.
#'
#' The series is for calendar years, from the release of October 2026 (Budget).
#' Years to 2025 are official figures from the Office for National Statistics.
#' Years 2026 to 2031 are forecasts by the Office for Budget Responsibility, and
#' will be revised.
#'
#' @param from The year the value is in now.
#' @param to The year to express it in.
#'
#' @return A single number. Multiply a value in `from` prices by it.
#'
#' @references HM Treasury (2026). GDP deflators at market prices, and money
#'   GDP: October 2026 (Budget).
#'   \url{https://www.gov.uk/government/collections/gdp-deflators-at-market-prices-and-money-gdp}
#'
#' @family deflator
#'
#' @export
#' @examples
#' gb_deflator(from = 2020, to = 2025)
#' gb_deflator(from = 2020, to = 2026) # 2026 is a forecast
gb_deflator <- function(from, to) {
  .check_years(from, "from", one = TRUE)
  .check_years(to, "to", one = TRUE)
  .deflator_index(to, "to") / .deflator_index(from, "from")
}

#' Take inflation out of cash values
#'
#' Converts values in the prices of the year they fall in (nominal, or cash) into
#' the prices of one year (real). Discount rates in the Green Book are for real
#' values, so do this first.
#'
#' @param nominal_values Numbers, in cash terms.
#' @param year The year of each value, or one year for all of them.
#' @param base_year The year whose prices you want.
#'
#' @return A numeric vector as long as `nominal_values`, in `base_year` prices.
#'
#' @references HM Treasury (2026). The Green Book, paragraphs 6.45 to 6.51.
#'
#' @family deflator
#' @seealso [gb_deflator()] for the years covered.
#'
#' @export
#' @examples
#' gb_real(c(100, 110, 120), year = 2020:2022, base_year = 2026)
gb_real <- function(nominal_values, year, base_year) {
  .check_numbers(nominal_values, "nominal_values")
  .check_years(year, "year")
  .check_years(base_year, "base_year", one = TRUE)
  if (length(year) != 1L) .check_same_length(nominal_values, year, "nominal_values", "year")
  nominal_values * (.deflator_index(base_year, "base_year") / .deflator_index(year, "year"))
}

#' Move real values to another price year
#'
#' Converts values that are all in the prices of one year into the prices of
#' another.
#'
#' @param values Numbers, all in `from` prices.
#' @param from The price year they are in now.
#' @param to The price year you want.
#'
#' @return A numeric vector as long as `values`, in `to` prices.
#'
#' @family deflator
#' @seealso [gb_deflator()] for the years covered.
#'
#' @export
#' @examples
#' gb_rebase(c(100, 200, 300), from = 2020, to = 2026)
gb_rebase <- function(values, from, to) {
  .check_numbers(values, "values")
  values * gb_deflator(from = from, to = to)
}
