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
    plain_str <- .format_gbp(x$unweighted_npv)
    cli::cli_text("NPV, distributionally weighted (eta {x$eta}, {.field {x$schedule}} schedule): {.val {npv_str}}")
    cli::cli_text("NPV, unweighted: {.val {plain_str}}")
  }
  cli::cli_text("Horizon: {.val {horizon}} year{?s} (year {.val {year_first}} to {.val {year_last}})")
  if (!is.null(x$base_year)) {
    cli::cli_text("Base year: {.val {x$base_year}}")
  }
  rates <- .vintage_text(x$vintage)
  cli::cli_text("Discount rates: {.val {rates}}")
  invisible(x)
}

#' @export
summary.gb_appraisal <- function(object, ...) {
  row <- function(label, text) cat(sprintf("%-13s: %s\n", label, text))
  gbp <- function(label, x) row(label, .format_gbp(x))
  cat("Green Book appraisal\n")
  cat("--------------------\n")
  weighted <- !is.null(object$eta)
  if (weighted) {
    row("NPV weighted", sprintf("%s (distributional weights, eta %s)", .format_gbp(object$npv), format(object$eta)))
    gbp("NPV unweighted", object$unweighted_npv)
  } else {
    gbp("NPV", object$npv)
  }
  if (!is.null(object$bcr) && !is.na(object$bcr)) row("BCR", sprintf("%.2f", object$bcr))
  row("Schedule", object$schedule)
  row("Horizon", sprintf("%s (year %s to %s)", .years_text(.horizon(object)), min(object$years), max(object$years)))
  if (!is.null(object$base_year)) row("Base year", object$base_year)
  row("Rates", .vintage_text(object$vintage))
  if (!is.null(object$pv_costs)) {
    gbp("PV costs", object$pv_costs)
    gbp("PV benefits", object$pv_benefits)
  } else {
    note <- if (weighted) " (weighted, before discounting)" else ""
    row("Total inflow", paste0(.format_gbp(sum(object$cashflow[object$cashflow > 0])), note))
    row("Total outflow", paste0(.format_gbp(sum(object$cashflow[object$cashflow < 0])), note))
  }
  if (!is.null(object$optimism_bias)) {
    row("Optimism bias", sprintf("%.1f percent uplift on %s", 100 * object$optimism_bias,
                                 if (any(object$other_costs != 0)) "costs, except other_costs" else "costs"))
  }
  if (isTRUE(object$metb_applied)) {
    row("METB", sprintf("%.1f percent applied to costs", 100 * object$metb_rate))
  }
  invisible(object)
}

#' @export
format.gb_appraisal <- function(x, ...) {
  sprintf("<gb_appraisal: NPV = %s, %s, %s>", .format_gbp(x$npv), .years_text(.horizon(x)), x$schedule)
}

# The earlier rates ran from the 2003 edition until October 2026. The rate for health
# came in during that time, so "Green Book 2003" would be wrong for it.
.vintage_text <- function(vintage) {
  switch(vintage,
         "2003" = "Green Book, before 28 October 2026",
         "2026-10" = "Green Book, from 28 October 2026",
         paste("Green Book", vintage))
}
