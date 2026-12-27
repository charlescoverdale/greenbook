#' @export
print.gb_appraisal <- function(x, ...) {
  npv_str <- .format_gbp(x$npv)
  horizon <- .horizon(x)
  year_first <- min(x$years)
  year_last <- max(x$years)
  cli::cli_h1("Green Book appraisal")
  if (is.null(x$eta)) {
    cli::cli_text("NPV (real, {.field {x$schedule}} schedule): {.val {npv_str}}")
  } else {
    # The Green Book asks for the two together (October 2026, paragraph 7.13)
    cli::cli_text("NPV, distributionally weighted (eta {x$eta}, {.field {x$schedule}} schedule): {.val {npv_str}}")
    if (!is.null(x$unweighted_npv)) {
      plain_str <- .format_gbp(x$unweighted_npv)
      cli::cli_text("NPV, unweighted: {.val {plain_str}}")
    }
  }
  cli::cli_text("Horizon: {.val {horizon}} year{?s} (year {.val {year_first}} to {.val {year_last}})")
  if (!is.null(x$base_year)) {
    cli::cli_text("Base year: {.val {x$base_year}}")
  }
  cli::cli_text("Vintage: Green Book {.val {x$vintage}}")
  invisible(x)
}

#' @export
summary.gb_appraisal <- function(object, ...) {
  cat("Green Book appraisal\n")
  cat("--------------------\n")
  if (is.null(object$eta)) {
    cat(sprintf("NPV          : %s\n", .format_gbp(object$npv)))
  } else {
    cat(sprintf("NPV weighted : %s (distributional weights, eta %s)\n",
                .format_gbp(object$npv), format(object$eta)))
    if (!is.null(object$unweighted_npv)) {
      cat(sprintf("NPV unweighted: %s\n", .format_gbp(object$unweighted_npv)))
    }
  }
  if (!is.null(object$bcr) && !is.na(object$bcr)) {
    cat(sprintf("BCR          : %.2f\n", object$bcr))
  }
  cat(sprintf("Schedule     : %s\n", object$schedule))
  cat(sprintf("Horizon      : %s (year %s to %s)\n",
              .years_text(.horizon(object)),
              min(object$years),
              max(object$years)))
  if (!is.null(object$base_year)) {
    cat(sprintf("Base year    : %s\n", object$base_year))
  }
  cat(sprintf("Vintage      : Green Book %s\n", object$vintage))
  if (!is.null(object$pv_costs)) {
    cat(sprintf("PV costs     : %s\n", .format_gbp(object$pv_costs)))
    cat(sprintf("PV benefits  : %s\n", .format_gbp(object$pv_benefits)))
  } else {
    weighted <- if (is.null(object$eta)) "" else " (weighted, before discounting)"
    cat(sprintf("Total inflow : %s%s\n",
                .format_gbp(sum(object$cashflow[object$cashflow > 0])), weighted))
    cat(sprintf("Total outflow: %s%s\n",
                .format_gbp(sum(object$cashflow[object$cashflow < 0])), weighted))
  }
  if (!is.null(object$optimism_bias)) {
    cat(sprintf("Optimism bias: %.1f percent uplift on %s\n",
                100 * object$optimism_bias,
                if (any(object$other_costs != 0)) "costs, except other_costs" else "costs"))
  }
  if (isTRUE(object$metb_applied)) {
    cat(sprintf("METB         : %s\n", if (is.null(object$metb_rate)) "applied to costs" else
      sprintf("%.1f percent applied to costs", 100 * object$metb_rate)))
  }
  invisible(object)
}

#' @export
format.gb_appraisal <- function(x, ...) {
  sprintf("<gb_appraisal: NPV = %s, %s, %s>",
          .format_gbp(x$npv),
          .years_text(.horizon(x)),
          x$schedule)
}
