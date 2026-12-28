#' Cost per unit
#'
#' Divides the present value of an appraisal's costs by the number of units it
#' delivers, such as QALYs gained, tonnes of carbon saved or homes built. Use it
#' to compare options that meet the same objective when the benefit has no money
#' value (Green Book, paragraph 6.99).
#'
#' @param appraisal A `gb_appraisal` from [gb_appraise()]. One from [gb_npv()]
#'   holds no separate costs, so the years with a negative net cash flow are
#'   used, with a warning. That is too low if costs and benefits fall in the
#'   same year.
#' @param units_delivered The number of units, more than zero.
#' @param unit What the units are. It is only a note to the reader of your code:
#'   the result is a plain number.
#'
#' @return A single number: GBP per unit.
#'
#' @details
#' The Green Book's own measure, net present unit cost (Table 10), is the other
#' way up: units divided by the present value of costs. For that, take 1 divided
#' by this.
#'
#' @references HM Treasury (2026). The Green Book, Table 10 and paragraph 6.99.
#'
#' @family appraisal
#'
#' @export
#' @examples
#' app <- gb_appraise(costs = c(100, 20, 20), benefits = c(0, 0, 0))
#' gb_cost_per_unit(app, units_delivered = 50, unit = "home")
gb_cost_per_unit <- function(appraisal, units_delivered, unit = "unit") {
  .check_appraisal(appraisal)
  .check_numbers(units_delivered, "units_delivered", one = TRUE)
  if (units_delivered <= 0) cli::cli_abort("{.arg units_delivered} must be more than zero.")
  costs <- appraisal$pv_costs
  if (is.null(costs)) {
    cli::cli_warn(c(
      "This appraisal holds only net cash flows, so the years with a negative one are taken as the costs.",
      "i" = "Use {.fn gb_appraise} to give costs and benefits separately."
    ))
    costs <- sum(pmax(-appraisal$pv, 0))
  }
  costs / units_delivered
}
