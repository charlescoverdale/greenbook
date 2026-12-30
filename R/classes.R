#' @export
print.gb_appraisal <- function(x, ...) {
  npv_str <- .format_gbp(x$npv)
  horizon <- .horizon(x)
  year_first <- min(x$years)
  year_last <- max(x$years)
  cli::cli_h1("Green Book appraisal")
  cli::cli_text("NPV (real, {.field {x$schedule}} schedule): {.val {npv_str}}")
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
  gbp("NPV", object$npv)
  if (!is.null(object$bcr) && !is.na(object$bcr)) row("BCR", sprintf("%.2f", object$bcr))
  row("Schedule", object$schedule)
  row("Horizon", sprintf("%s (year %s to %s)", .years_text(.horizon(object)), min(object$years), max(object$years)))
  if (!is.null(object$base_year)) row("Base year", object$base_year)
  row("Rates", .vintage_text(object$vintage))
  if (!is.null(object$pv_costs)) {
    gbp("PV costs", object$pv_costs)
    gbp("PV benefits", object$pv_benefits)
  } else {
    gbp("Total inflow", sum(object$cashflow[object$cashflow > 0]))
    gbp("Total outflow", sum(object$cashflow[object$cashflow < 0]))
  }
  if (!is.null(object$optimism_bias)) {
    row("Optimism bias", sprintf("%.1f percent uplift on %s", 100 * object$optimism_bias,
                                 if (any(object$other_costs != 0)) "costs, except other_costs" else "costs"))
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
