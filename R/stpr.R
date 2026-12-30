#' The Green Book discount rate
#'
#' Returns HM Treasury's discount rate, called the Social Time Preference Rate
#' (STPR), for each year of an appraisal. The rate falls in steps as the years
#' go by: 3.00 percent for years 1 to 30, 2.50 percent for years 31 to 75 and
#' 2.25 percent for years 76 to 125. The rates in force before 28 October 2026
#' are here too.
#'
#' @param years Whole numbers counted from the start of the appraisal, which is
#'   year 0. Year 0 returns the first rate, but nothing in year 0 is discounted:
#'   use [gb_discount_factor()] rather than multiplying these rates up.
#' @param schedule `"standard"` (default), `"health"` or `"reduced"`. The last
#'   two exist only with `vintage = "2003"`. `"health"` is the rate that used to
#'   apply to health effects: 1.500, 1.286 and 1.071 percent for years 1 to 30,
#'   31 to 75 and 76 to 125, and nothing after that. `"reduced"` leaves out pure
#'   time preference, for a sensitivity test the guidance used to ask for: 3.00
#'   percent, falling to 0.86 percent. (`"catastrophic"` is its old name. It
#'   works, with a warning.)
#' @param vintage `"2026-10"` (default) for the rates HM Treasury published on
#'   28 October 2026, or `"2003"` for those in force from 2003 until then: 3.5
#'   percent, falling to 1.0 percent. The name of an edition works as well:
#'   `"2026"` means `"2026-10"`, and `"2018"`, `"2020"`, `"2022"` and `"2026-02"`
#'   mean `"2003"`.
#'
#' @return A numeric vector as long as `years`: rates as decimals, so `0.03` is
#'   3 percent.
#'
#' @details
#' The October 2026 rates stop at year 125. HM Treasury says that discounting
#' "is not an analytically meaningful technique" after that (paragraph 3.10),
#' so later years are an error. Effects after that still count. The same
#' paragraph says to consider other methods for them, and to discuss the approach
#' with HM Treasury. The Green Book itself is less clear: it gives "2.25% for year
#' 76 onwards", with no end (paragraph 6.54). This follows the more detailed
#' guidance. Transport appraisals differ. The Department for Transport's TAG
#' data book (version 2.04, table A1.1.1) keeps 2.25 percent from year 126 on, "in
#' agreement with HM Treasury", so those years have to be added by hand.
#'
#' That guidance has no separate rate for health. The value of future health
#' effects is raised by 2 percent a year instead: see [gb_health_uplift()]. It
#' also drops the test without pure time preference.
#'
#' The rate for years 1 to 30 adds up like this: 0.50 for pure time preference,
#' 1.875 for growth in consumption and -0.50 for the risk of a rare disaster
#' make 1.875 percent. HM Treasury raises that to 2.00 after comparing it with
#' surveys of experts, other countries' rates and real gilt yields (paragraphs
#' 2.11 and 2.12), and adds a risk premium of 1.00.
#'
#' Overseas aid is the one exception. Other rates may be right for Official
#' Development Assistance, and the guidance says to ask the Foreign,
#' Commonwealth & Development Office (paragraphs 3.1 and 3.11).
#'
#' The `"health"` and `"reduced"` rates are kept unrounded, as 3/7 and 6/7 of
#' the standard rate. HM Treasury's tables of discount factors were worked out
#' that way: the rates it printed, such as 1.286 percent, are rounded.
#'
#' @references
#' HM Treasury (2026). Green Book supplementary guidance: discounting. Updated
#' 28 October 2026.
#' \url{https://www.gov.uk/government/publications/green-book-supplementary-guidance-discounting}
#'
#' HM Treasury (2022). The Green Book: Central Government Guidance on
#' Appraisal and Evaluation, Annex A6, Tables 5 to 7: the earlier rates to year
#' 125. The rates after year 125 are in the 2003 edition, Table 6.1.
#'
#' @family discounting
#'
#' @export
#' @examples
#' gb_stpr(c(1, 30, 31, 75, 76))
#' gb_stpr(c(1, 30, 31, 75, 76), vintage = "2003")
gb_stpr <- function(years, schedule = "standard", vintage = "2026-10") {
  .check_count(years)
  schedule <- .match_schedule(schedule)
  tbl <- .stpr_table(schedule, vintage)

  if (any(years > max(tbl$year_to))) {
    cli::cli_abort(c(
      "{.arg years} goes beyond year 125, where the October 2026 discount rates stop.",
      "i" = "HM Treasury advises against discounting after year 125 (supplementary guidance on discounting, paragraph 3.10).",
      "i" = "Use {.code vintage = \"2003\"} to reproduce an appraisal made under the earlier guidance."
    ))
  }
  rate <- tbl[[schedule]][findInterval(years, tbl$year_from)]
  if (anyNA(rate)) {
    cli::cli_abort("HM Treasury published the health discount rate only to year 125, and {.arg years} goes beyond it.")
  }
  rate
}

# The bands of one vintage. Stops when that vintage does not have the schedule.
.stpr_table <- function(schedule, vintage, call = parent.frame()) {
  vintage <- .stpr_vintage(vintage, call = call)
  if (vintage == "2026-10" && schedule != "standard") {
    cli::cli_abort(c(
      if (schedule == "health") {
        "The October 2026 guidance has no health discount rate."
      } else {
        "The October 2026 guidance has no rate without pure time preference."
      },
      "i" = if (schedule == "health") {
        "Raise the value of future health effects by 2 percent a year with {.fn gb_health_uplift}, then discount them at the standard rate (Green Book, paragraph 8.58)."
      },
      "i" = "Use {.code vintage = \"2003\"} to reproduce an appraisal made under the earlier guidance."
    ), call = call)
  }
  tbl <- .read_table("stpr_schedule")
  tbl[tbl$vintage == vintage, ]
}

.match_schedule <- function(schedule, call = parent.frame()) {
  if (identical(schedule, "catastrophic")) {
    cli::cli_warn(c(
      "The {.val catastrophic} schedule is now called {.val reduced}.",
      "i" = "It leaves out pure time preference, not catastrophic risk."
    ), call = call)
    schedule <- "reduced"
  }
  .choose(schedule, c("standard", "health", "reduced"), "schedule", call = call)
}

# The set of rates that an edition of the Green Book used
.stpr_vintage <- function(vintage, call = parent.frame()) {
  editions <- c(
    "2026-10" = "2026-10", "2003" = "2003", "2018" = "2003", "2020" = "2003",
    "2022" = "2003", "2026-02" = "2003", "2026" = "2026-10"
  )
  editions[[.choose(vintage, names(editions), "vintage", call = call)]]
}
