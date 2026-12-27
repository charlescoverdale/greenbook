#' Lint a Green Book appraisal for common errors
#'
#' Inspects a `gb_appraisal` for sign-convention errors, a missing or
#' implausible price year, an unknown schedule or vintage, and other common
#' authoring mistakes. Returns a structured report of errors, warnings and
#' points to note.
#'
#' It cannot tell whether the costs and benefits you passed were in the
#' prices of `base_year`: they are plain numbers. See [gb_appraise()].
#'
#' @param appraisal A `gb_appraisal` object.
#'
#' @return A `gb_validation` object with elements `pass`, `errors`,
#'   `warnings`, `info`, and `n_checks`.
#'
#' @details
#' Checks performed:
#' - Cashflow length matches `years` length
#' - Schedule is one of the valid options
#' - Base year is plausible (1900 to 2100)
#' - Vintage matches a recognised Green Book edition
#' - If `costs` and `benefits` are present (from `gb_appraise()`),
#'   costs are non-negative and benefits are non-negative
#' - NPV is finite (no NaN / Inf)
#' - PV costs and PV benefits are consistent with NPV
#'
#' Warnings flag suspicious patterns: missing base year, unusual
#' optimism bias values, and a marginal excess tax burden applied to
#' costs (the Green Book sets no METB rate and says the costs of raising
#' public funds should not generally be included). Very long horizons
#' (100 years or more) are noted for information, and so is a published
#' optimism bias percentage applied to every cost with no `other_costs`.
#'
#' @family appraisal
#' @seealso [gb_appraise()].
#'
#' @export
#' @examples
#' app <- gb_appraise(c(100, 0, 0, 0, 0), c(0, 30, 30, 30, 30))
#' gb_validate(app)
gb_validate <- function(appraisal) {
  if (!inherits(appraisal, "gb_appraisal")) {
    cli::cli_abort("{.arg appraisal} must be a {.cls gb_appraisal}.")
  }

  errors <- list()
  warnings <- list()
  info <- list()

  add <- function(level, check, msg) {
    item <- list(check = check, message = msg)
    if (level == "error") errors[[length(errors) + 1L]] <<- item
    else if (level == "warning") warnings[[length(warnings) + 1L]] <<- item
    else info[[length(info) + 1L]] <<- item
  }

  if (length(appraisal$cashflow) != length(appraisal$years)) {
    add("error", "length", "cashflow and years differ in length")
  }

  valid_schedules <- c("standard", "health", "reduced")
  if (!appraisal$schedule %in% valid_schedules) {
    add("error", "schedule",
        sprintf("schedule '%s' is not one of: %s",
                appraisal$schedule, paste(valid_schedules, collapse = ", ")))
  }

  if (!is.null(appraisal$base_year)) {
    by <- appraisal$base_year
    if (!is.numeric(by) || by < 1900 || by > 2100) {
      add("error", "base_year",
          sprintf("base_year %s is outside 1900 to 2100", by))
    }
  } else {
    add("warning", "base_year",
        "base_year not set; appraisal is not self-describing for price-base alignment")
  }

  if (!is.null(appraisal$vintage)) {
    legacy <- c("2003", "2018", "2020", "2022", "2026-02")
    if (!appraisal$vintage %in% c(legacy, "2026", "2026-10")) {
      add("warning", "vintage",
          sprintf("vintage '%s' is not a recognised Green Book edition", appraisal$vintage))
    } else if (appraisal$vintage %in% legacy) {
      add("info", "vintage",
          sprintf("vintage '%s' uses the discount rates in force before October 2026",
                  appraisal$vintage))
    }
  }

  if (!is.null(appraisal$costs)) {
    if (any(appraisal$costs < 0, na.rm = TRUE)) {
      add("warning", "cost_sign",
          "costs contain negative values; gb_appraise expects positive costs")
    }
  }
  if (!is.null(appraisal$benefits)) {
    if (any(appraisal$benefits < 0, na.rm = TRUE)) {
      add("warning", "benefit_sign",
          "benefits contain negative values")
    }
  }

  if (!is.finite(appraisal$npv)) {
    add("error", "npv_finite", "NPV is not finite (NaN or Inf)")
  }

  if (!is.null(appraisal$pv_costs) && !is.null(appraisal$pv_benefits)) {
    expected_npv <- appraisal$pv_benefits - appraisal$pv_costs
    # Rounding error grows with the size of the sums, so the tolerance does too
    size <- max(abs(appraisal$pv_costs), abs(appraisal$pv_benefits))
    if (abs(expected_npv - appraisal$npv) > max(1e-6, 1e-10 * size)) {
      add("error", "npv_consistency",
          sprintf("NPV (%g) does not equal PV benefits (%g) minus PV costs (%g)",
                  appraisal$npv, appraisal$pv_benefits, appraisal$pv_costs))
    }
  }

  if (!is.null(appraisal$optimism_bias)) {
    # The published range is for the figure before mitigation
    ob <- appraisal$optimism_bias_unmitigated %||% appraisal$optimism_bias
    if (ob < 0 || ob > 3) {
      add("warning", "ob_range",
          sprintf("optimism bias %.1f%% is outside 0%% to 300%%; check for unit error",
                  100 * ob))
    }
  }

  if (!is.null(appraisal$ob_category) && is.null(appraisal$other_costs)) {
    add("info", "ob_scope",
        sprintf(paste("the published percentage for '%s' was applied to every cost; it is for",
                      "%s costs only, so put any others in other_costs"),
                appraisal$ob_category,
                if (identical(appraisal$ob_category, "outsourcing")) "operating" else "capital"))
  }

  if (isTRUE(appraisal$metb_applied)) {
    add("warning", "metb",
        paste("a marginal excess tax burden was applied to costs; the Green Book",
              "sets no METB rate and says the costs of raising public funds should",
              "not generally be included (2026 edition, paragraph 6.44)"))
  }

  horizon <- .horizon(appraisal)
  if (horizon >= 100) {
    legacy <- !is.null(appraisal$vintage) &&
      !appraisal$vintage %in% c("2026", "2026-10")
    add("info", "horizon",
        if (legacy) {
          sprintf(paste("horizon is %d years; the pre-October 2026 guidance asks for",
                        "a sensitivity test with the reduced schedule (pure time",
                        "preference excluded) for long horizons"), horizon)
        } else {
          sprintf("horizon is %d years; the October 2026 schedule does not discount beyond year 125",
                  horizon)
        })
  }

  out <- list(
    pass = length(errors) == 0L,
    errors = errors,
    warnings = warnings,
    info = info,
    n_checks = 10L
  )
  class(out) <- c("gb_validation", "list")
  out
}

#' @export
print.gb_validation <- function(x, ...) {
  if (x$pass) {
    cli::cli_alert_success("Validation passed: {.val {x$n_checks}} checks, no errors")
  } else {
    cli::cli_alert_danger("Validation failed: {.val {length(x$errors)}} error(s)")
  }
  if (length(x$errors) > 0L) {
    cli::cli_h2("Errors")
    for (e in x$errors) {
      cli::cli_bullets(c("x" = "{e$check}: {e$message}"))
    }
  }
  if (length(x$warnings) > 0L) {
    cli::cli_h2("Warnings")
    for (w in x$warnings) {
      cli::cli_bullets(c("!" = "{w$check}: {w$message}"))
    }
  }
  if (length(x$info) > 0L) {
    cli::cli_h2("Info")
    for (i in x$info) {
      cli::cli_bullets(c("i" = "{i$check}: {i$message}"))
    }
  }
  invisible(x)
}
