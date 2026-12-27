#' Discount factor under the kinked STPR
#'
#' Returns the present-value discount factor for each year, applying
#' the kinked Social Time Preference Rate schedule annually.
#'
#' @param years Integer vector of years from the base year. Must be
#'   `>= base_year`.
#' @param schedule One of `"standard"` (default), `"health"` or
#'   `"reduced"`. See [gb_stpr()].
#' @param base_year Integer base year offset. Default `0`.
#' @param vintage Discounting vintage, `"2026-10"` (default) or
#'   `"2003"`. See [gb_stpr()].
#'
#' @return A numeric vector of discount factors. `1` for `years == base_year`.
#'
#' @details
#' The discount factor at year `t` is computed as the reciprocal of
#' the cumulative product of `(1 + r_k)` for periods `k = 1, ..., t`,
#' where `r_k` is the STPR for year `k`. This handles the kinked
#' schedule correctly across band transitions (e.g. year 30 to year
#' 31). Within a single band, the closed-form annuity factor
#' `(1 - (1 + r)^(-n)) / r` agrees with `sum(gb_discount_factor(1:n))`
#' to machine precision.
#'
#' @references
#' HM Treasury (2026). The Green Book, chapter 6 (Shortlist
#' appraisal), section on discounting.
#'
#' HM Treasury. Supplementary Green Book Guidance: Discounting.
#' \url{https://www.gov.uk/government/publications/green-book-supplementary-guidance-discounting}
#'
#' @family discounting
#' @seealso [gb_stpr()], [gb_npv()], [gb_eanc()].
#'
#' @export
#' @examples
#' gb_discount_factor(0:5)
#' gb_discount_factor(c(0, 30, 31, 75, 76))
#' gb_discount_factor(c(0, 30, 31, 75, 76), vintage = "2003")
gb_discount_factor <- function(years, schedule = "standard", base_year = 0L,
                               vintage = "2026-10") {
  validate_year(years, arg = "years", min_year = -.Machine$integer.max)
  validate_year(base_year, arg = "base_year", min_year = -.Machine$integer.max)
  if (length(base_year) != 1L) {
    cli::cli_abort("{.arg base_year} must be scalar.")
  }
  if (any(years < base_year)) {
    cli::cli_abort("All {.arg years} must be {.code >=} {.arg base_year} ({.val {base_year}}).")
  }

  rel <- as.integer(years - base_year)
  if (length(rel) == 0L) return(numeric(0))
  if (any(rel >= 1900L)) .stop_calendar_years()

  max_y <- max(rel)
  if (max_y == 0L) return(rep_len(1, length(rel)))

  period_rates <- gb_stpr(seq_len(max_y), schedule = schedule, vintage = vintage)
  cumulative <- cumprod(1 + period_rates)

  out <- numeric(length(rel))
  out[rel == 0L] <- 1
  nonzero <- rel > 0L
  out[nonzero] <- 1 / cumulative[rel[nonzero]]
  out
}

.stop_calendar_years <- function(call = parent.frame()) {
  cli::cli_abort(c(
    "{.arg years} must count from the start of the appraisal (0, 1, 2, ...), not calendar years.",
    "i" = "Subtract the first year, for example {.code years - min(years)}."
  ), call = call)
}

#' Apply discount factors to a stream
#'
#' @param values Numeric vector of cashflow values (real terms, base
#'   year fixed).
#' @param years Integer vector of years from the base year (`0`, `1`,
#'   `2`, ...), not calendar years. Defaults to `0, 1, 2, ...`.
#' @param schedule One of `"standard"` (default), `"health"` or
#'   `"reduced"`. See [gb_stpr()].
#' @param vintage Discounting vintage, `"2026-10"` (default) or
#'   `"2003"`. See [gb_stpr()].
#'
#' @return A numeric vector of discounted (present-value) cashflows.
#' @family discounting
#' @seealso [gb_discount_factor()], [gb_npv()].
#' @references HM Treasury (2026). The Green Book, chapter 6
#'   (Shortlist appraisal), section on discounting.
#' @export
#' @examples
#' gb_discount(c(0, 100, 100, 100))
gb_discount <- function(values, years = seq_along(values) - 1L, schedule = "standard",
                        vintage = "2026-10") {
  validate_numeric(values, "values")
  validate_year(years, "years", min_year = -.Machine$integer.max)
  if (length(values) != length(years)) {
    cli::cli_abort("{.arg values} and {.arg years} must have equal length.")
  }
  values * gb_discount_factor(years, schedule = schedule, vintage = vintage)
}

#' Net present value
#'
#' Computes the net present value of a cashflow stream under the
#' Green Book STPR. Returns a `gb_appraisal` object carrying the NPV,
#' the input cashflow, the discount factors, the schedule used, and
#' methodology vintage.
#'
#' @param cashflow Numeric vector of net cashflows in real terms (one
#'   value per year).
#' @param years Integer vector of years matching `cashflow`, counted from
#'   the start of the appraisal (`0`, `1`, `2`, ...), not calendar years.
#'   Defaults to `0, 1, ..., length(cashflow) - 1`. A year may appear more
#'   than once.
#' @param schedule One of `"standard"` (default), `"health"` or
#'   `"reduced"`. See [gb_stpr()].
#' @param base_year Optional integer recording the price base year for
#'   the cashflow (e.g. `2024`). It is a label, stored on the returned object:
#'   nothing is rebased.
#' @param vintage Discounting vintage, `"2026-10"` (default) or `"2003"`.
#'   Selects the STPR schedule (see [gb_stpr()]) and is stored on the
#'   returned object. Before version 0.2.0 this was a label only and
#'   defaulted to `"2022"`.
#'
#' @return A `gb_appraisal` object: a list with class
#'   `c("gb_appraisal", "list")` and elements
#'   `npv`, `cashflow`, `years`, `pv`, `schedule`, `base_year`, `vintage`.
#'
#' @references
#' HM Treasury (2026). The Green Book, chapter 6 (Shortlist
#' appraisal), section on discounting.
#'
#' @family discounting
#' @seealso [gb_appraise()], [gb_eanc()], [gb_dist_weighted_npv()],
#'   [gb_carbon_npv()].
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
  validate_numeric(cashflow, "cashflow")
  if (length(cashflow) == 0L) cli::cli_abort("{.arg cashflow} is empty.")
  validate_base_year(base_year)
  schedule <- .match_schedule(schedule)
  .stpr_vintage(vintage)
  if (is.null(years)) years <- seq_along(cashflow) - 1L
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

#' Equivalent annual net cost (or benefit)
#'
#' Converts a present value to an annualised equivalent over a fixed
#' horizon under the STPR. Often used to compare options of different
#' durations.
#'
#' @param npv Either a numeric scalar NPV, or a `gb_appraisal` object.
#' @param years Project horizon in years. If `npv` is a `gb_appraisal`
#'   and `years` is missing, its last year, `max(npv$years)`, is used.
#' @param schedule One of `"standard"` (default), `"health"` or
#'   `"reduced"`. See [gb_stpr()].
#' @param vintage Discounting vintage, `"2026-10"` (default) or `"2003"`.
#'   Ignored when `npv` is a `gb_appraisal`, whose own schedule and
#'   vintage are used.
#'
#' @return A numeric scalar: the equivalent annual amount in real
#'   terms, base year aligned with the input.
#'
#' @section Source:
#' The formula is the present value divided by the sum of the discount
#' factors over the horizon. Neither the Green Book (October 2026) nor its
#' supplementary guidance on discounting mentions equivalent annual cost,
#' so do not cite them for it.
#'
#' @family discounting
#' @seealso [gb_npv()], [gb_appraise()].
#'
#' @export
#' @examples
#' app <- gb_npv(c(-100, 30, 30, 30, 30, 30))
#' gb_eanc(app)
gb_eanc <- function(npv, years, schedule = "standard", vintage = "2026-10") {
  if (inherits(npv, "gb_appraisal")) {
    npv_val <- npv$npv
    if (missing(years) || is.null(years)) {
      years <- max(npv$years)
    }
    schedule <- npv$schedule %||% schedule
    vintage <- npv$vintage %||% vintage
  } else if (is.numeric(npv) && length(npv) == 1L) {
    npv_val <- npv
  } else {
    cli::cli_abort("{.arg npv} must be a numeric scalar or a {.cls gb_appraisal}.")
  }
  validate_year(years, "years", min_year = 1L)
  if (length(years) != 1L) {
    cli::cli_abort("{.arg years} must be scalar.")
  }

  factors <- gb_discount_factor(seq_len(years), schedule = schedule,
                                vintage = vintage)
  npv_val / sum(factors)
}
