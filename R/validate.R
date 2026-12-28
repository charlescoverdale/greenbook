#' Check an appraisal for common mistakes
#'
#' Looks over an appraisal and lists errors, warnings and points to note.
#'
#' It sees only the numbers. It cannot tell whether costs and benefits were
#' really in the prices of `base_year`, or whether anything was left out.
#'
#' @param appraisal A `gb_appraisal`, from [gb_appraise()] or [gb_npv()].
#'
#' @return A `gb_validation`: a list with `pass` (`TRUE` if there are no
#'   errors), `errors`, `warnings` and `info`, and `n_checks`, the number of
#'   checks that applied to this appraisal. Each item in the three lists has a
#'   `check`, its name, and a `message`.
#'
#' @details
#' **Errors:** parts are missing, there is not one cash flow for each year, the
#' schedule is not known, the price year is not between 1900 and 2100, or the
#' NPV is not finite or is not benefits less costs.
#'
#' **Warnings:** there is no price year, the vintage is not known, a cost or
#' benefit is negative, optimism bias is outside 0 to 300 percent, or a marginal
#' excess tax burden was applied.
#'
#' **Points to note:** the discount rates are those from before October 2026,
#' the horizon is 100 years or more, or one of HM Treasury's optimism bias
#' percentages was applied to every cost.
#'
#' @family appraisal
#'
#' @export
#' @examples
#' app <- gb_appraise(costs = c(100, 0, 0, 0, 0), benefits = c(0, 30, 30, 30, 30))
#' gb_validate(app)
gb_validate <- function(appraisal) {
  .check_appraisal(appraisal)
  a <- appraisal
  found <- list(error = list(), warning = list(), info = list())
  n_checks <- 0L
  check <- function(name, level, bad, message) {
    n_checks <<- n_checks + 1L
    if (bad) found[[level]] <<- c(found[[level]], list(list(check = name, message = message)))
  }
  result <- function() {
    structure(
      list(pass = length(found$error) == 0L, errors = found$error, warnings = found$warning,
           info = found$info, n_checks = n_checks),
      class = c("gb_validation", "list")
    )
  }

  needed <- c("npv", "cashflow", "years", "schedule", "vintage")
  absent <- needed[vapply(a[needed], is.null, logical(1))]
  check("parts", "error", length(absent) > 0L,
        paste("the appraisal has lost these parts:", paste(absent, collapse = ", ")))
  if (length(absent) > 0L) return(result())

  check("length", "error", length(a$cashflow) != length(a$years),
        "there is not one cash flow for each year")
  schedules <- c("standard", "health", "reduced")
  check("schedule", "error", !a$schedule %in% schedules,
        sprintf("schedule '%s' is not one of: %s", a$schedule, paste(schedules, collapse = ", ")))

  if (is.null(a$base_year)) {
    check("base_year", "warning", TRUE,
          "there is no base_year, so a reader cannot tell which year's prices these are")
  } else {
    check("base_year", "error", !is.numeric(a$base_year) || !isTRUE(a$base_year >= 1900 & a$base_year <= 2100),
          sprintf("base_year %s is not between 1900 and 2100", format(a$base_year)))
  }

  new_rates <- c("2026", "2026-10")
  old_rates <- c("2003", "2018", "2020", "2022", "2026-02")
  if (a$vintage %in% c(new_rates, old_rates)) {
    check("vintage", "info", a$vintage %in% old_rates,
          sprintf("vintage '%s' uses the discount rates in force before October 2026", a$vintage))
  } else {
    check("vintage", "warning", TRUE,
          sprintf("vintage '%s' is not an edition of the Green Book that greenbook knows", a$vintage))
  }

  if (!is.null(a$costs)) {
    check("cost_sign", "warning", any(a$costs < 0, na.rm = TRUE),
          "some costs are negative, so they count as benefits")
  }
  if (!is.null(a$benefits)) {
    check("benefit_sign", "warning", any(a$benefits < 0, na.rm = TRUE), "some benefits are negative")
  }
  check("npv_finite", "error", !is.finite(a$npv), "the NPV is not a finite number")
  if (!is.null(a$pv_costs) && !is.null(a$pv_benefits)) {
    # Rounding error grows with the size of the sums, so the tolerance does too
    tolerance <- max(1e-6, 1e-10 * max(abs(a$pv_costs), abs(a$pv_benefits)))
    check("npv_consistency", "error", !isTRUE(abs(a$pv_benefits - a$pv_costs - a$npv) <= tolerance),
          sprintf("the NPV (%g) is not the present value of benefits (%g) less that of costs (%g)",
                  a$npv, a$pv_benefits, a$pv_costs))
  }

  # The published range is for the figure before mitigation
  ob <- a$optimism_bias_unmitigated %||% a$optimism_bias
  if (!is.null(ob)) {
    check("ob_range", "warning", !isTRUE(ob >= 0 & ob <= 3),
          sprintf("optimism bias of %.1f percent is outside 0 to 300 percent: was a percentage typed as a whole number?", 100 * ob))
  }
  if (!is.null(a$ob_category)) {
    check("ob_scope", "info", is.null(a$other_costs),
          sprintf("the published percentage for '%s' was applied to every cost, but it is for %s costs only: put any others in other_costs",
                  a$ob_category, if (a$ob_category == "outsourcing") "operating" else "capital"))
  }
  check("metb", "warning", isTRUE(a$metb_applied),
        "a marginal excess tax burden was applied, and the Green Book says not to include one in general (2026, paragraph 6.44)")

  horizon <- .horizon(a)
  check("horizon", "info", horizon >= 100,
        if (a$vintage %in% new_rates) {
          sprintf("the horizon is %d years, and HM Treasury advises against discounting after year 125", horizon)
        } else {
          sprintf("the horizon is %d years, and the guidance of the time asked for a test with the reduced schedule when effects reach far into the future", horizon)
        })
  result()
}

#' @export
print.gb_validation <- function(x, ...) {
  n <- length(x$errors)
  if (x$pass) {
    cli::cli_alert_success("Validation passed: {.val {x$n_checks}} checks, no errors")
  } else {
    cli::cli_alert_danger("Validation failed: {.val {n}} error{?s}")
  }
  show <- function(title, items, symbol) {
    if (length(items) == 0L) return()
    cli::cli_h2(title)
    for (item in items) cli::cli_bullets(stats::setNames("{item$check}: {item$message}", symbol))
  }
  show("Errors", x$errors, "x")
  show("Warnings", x$warnings, "!")
  show("Info", x$info, "i")
  invisible(x)
}
