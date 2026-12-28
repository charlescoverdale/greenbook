#' Discount factors
#'
#' Returns the number that turns a future value into its value today, for each
#' year. The factors match the tables HM Treasury publishes.
#'
#' @param years Whole numbers, counted from `base_year`.
#' @param schedule,vintage Which discount rates to use. See [gb_stpr()].
#' @param base_year The year that counts as year 0. Default `0`. Set it to use
#'   calendar years: `gb_discount_factor(2026:2030, base_year = 2026)`.
#'
#' @return A numeric vector as long as `years`. The base year has a factor of 1.
#'
#' @details
#' The factor for year `t` is 1 divided by the product of `1 + rate` over years
#' 1 to `t`. When the rate falls at year 31, only years from 31 on use the lower
#' rate (supplementary guidance on discounting, paragraph 3.9).
#'
#' @references
#' HM Treasury (2026). Green Book supplementary guidance: discounting, Annex A.
#' Updated 28 October 2026.
#' \url{https://www.gov.uk/government/publications/green-book-supplementary-guidance-discounting}
#'
#' @family discounting
#'
#' @export
#' @examples
#' gb_discount_factor(0:5)
#' gb_discount_factor(c(0, 30, 31, 75, 76))
#' gb_discount_factor(c(0, 30, 31, 75, 76), vintage = "2003")
gb_discount_factor <- function(years, schedule = "standard", base_year = 0L,
                               vintage = "2026-10") {
  .check_years(years, "years")
  .check_years(base_year, "base_year", one = TRUE)
  if (any(years < base_year)) {
    cli::cli_abort("{.arg years} cannot be before {.arg base_year} ({base_year}).")
  }
  since <- years - base_year
  .check_count(since)
  rates <- gb_stpr(0:max(since), schedule = schedule, vintage = vintage)
  rates[1] <- 0 # year 0 is not discounted
  1 / cumprod(1 + rates)[since + 1]
}

#' Discount a stream of values
#'
#' Multiplies each value by the discount factor for its year. Add the results up
#' for the present value, or use [gb_npv()].
#'
#' @param values Numbers, in real terms: with inflation taken out. See
#'   [gb_real()].
#' @param years Whole numbers counted from the start of the appraisal (`0`, `1`,
#'   `2`, ...), one for each value. By default the first value is in year 0.
#' @param schedule,vintage Which discount rates to use. See [gb_stpr()].
#'
#' @return A numeric vector as long as `values`: the present value of each.
#'
#' @references HM Treasury (2026). The Green Book, paragraphs 6.52 to 6.58.
#'
#' @family discounting
#' @export
#' @examples
#' # The example in Table 8 of the Green Book
#' gb_discount(rep(1000, 6))
gb_discount <- function(values, years = seq_along(values) - 1L, schedule = "standard",
                        vintage = "2026-10") {
  .check_numbers(values, "values")
  .check_count(years)
  .check_same_length(values, years, "values", "years")
  values * gb_discount_factor(years, schedule = schedule, vintage = vintage)
}

#' Net present value
#'
#' Discounts a net cash flow and adds it up. If you have costs and benefits
#' separately, use [gb_appraise()], which also gives the benefit-cost ratio.
#'
#' @param cashflow Numbers: benefits less costs in each year, in real terms.
#' @param years Whole numbers counted from the start of the appraisal (`0`, `1`,
#'   `2`, ...), one for each value. By default the first value is in year 0.
#' @param schedule,vintage Which discount rates to use. See [gb_stpr()].
#' @param base_year The price year of the cash flow, such as `2026`. It is a
#'   label, kept with the result: no value is changed.
#'
#' @return A `gb_appraisal`: a list with `npv`, `cashflow`, `years`, `pv` (the
#'   present value of each year), `schedule`, `base_year` and `vintage`. Use
#'   `summary()` for a report.
#'
#' @references HM Treasury (2026). The Green Book, paragraphs 6.52 to 6.58 and
#'   Table 10. The Green Book calls the result net present social value.
#'
#' @family discounting
#'
#' @export
#' @examples
#' costs    <- c(100, 50, 50, 0, 0, 0, 0, 0, 0, 0)
#' benefits <- c(0, 0, 0, 30, 30, 30, 30, 30, 30, 30)
#' gb_npv(benefits - costs)
gb_npv <- function(cashflow,
                   years = NULL,
                   schedule = "standard",
                   base_year = NULL,
                   vintage = "2026-10") {
  .check_numbers(cashflow, "cashflow")
  .check_price_year(base_year)
  schedule <- .match_schedule(schedule)
  if (is.null(years)) years <- seq_along(cashflow) - 1L
  .check_same_length(cashflow, years, "cashflow", "years")
  pv <- gb_discount(cashflow, years, schedule = schedule, vintage = vintage)

  out <- list(
    npv = sum(pv),
    cashflow = cashflow,
    years = years,
    pv = pv,
    schedule = schedule,
    base_year = base_year,
    vintage = vintage
  )
  class(out) <- c("gb_appraisal", "list")
  out
}

#' Equivalent annual value
#'
#' Spreads a net present value evenly over the years of an appraisal. That helps
#' to compare options that last for different lengths of time.
#'
#' @param npv A net present value, or a `gb_appraisal` from [gb_appraise()] or
#'   [gb_npv()].
#' @param years The number of years to spread it over. Needed when `npv` is a
#'   number. For an appraisal the default is its last year.
#' @param schedule,vintage Which discount rates to use. See [gb_stpr()]. An
#'   appraisal brings its own, so these are ignored for one, with a warning.
#'
#' @return A single number: the amount a year, from year 1 to the last year,
#'   that has the same present value.
#'
#' @details
#' This is the present value divided by the sum of the discount factors for
#' years 1 to `years`. It is common practice, but not a Green Book measure:
#' neither the Green Book (October 2026) nor its guidance on discounting
#' mentions it, so do not cite them for it.
#'
#' @family discounting
#'
#' @export
#' @examples
#' ten_years <- gb_npv(c(-100, rep(15, 10)))
#' twenty_years <- gb_npv(c(-180, rep(15, 20)))
#' gb_eanc(ten_years)
#' gb_eanc(twenty_years)
gb_eanc <- function(npv, years, schedule = "standard", vintage = "2026-10") {
  if (inherits(npv, "gb_appraisal")) {
    if (!missing(schedule) || !missing(vintage)) {
      cli::cli_warn("{.arg schedule} and {.arg vintage} are ignored: the appraisal brings its own.")
    }
    if (missing(years) || is.null(years)) years <- .horizon(npv)
    schedule <- npv$schedule
    vintage <- npv$vintage
    npv <- npv$npv
  } else if (missing(years)) {
    cli::cli_abort("{.arg years} is needed when {.arg npv} is a number.")
  }
  .check_numbers(npv, "npv", one = TRUE)
  .check_years(years, "years", one = TRUE)
  if (years < 1) {
    cli::cli_abort("{.arg years} must be 1 or more: there is no year after year 0 to spread the value over.")
  }
  npv / sum(gb_discount_factor(seq_len(years), schedule = schedule, vintage = vintage))
}
