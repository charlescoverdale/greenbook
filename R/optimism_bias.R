#' Optimism bias for a type of project
#'
#' Projects tend to cost more and take longer than planned. This returns HM
#' Treasury's standard allowance for that, from Table 1 of its optimism bias
#' guidance.
#'
#' Use your organisation's own record of past errors if it has one. The Green
#' Book offers these percentages for when it does not (paragraphs 6.79 and
#' 6.80). It also asks for benefits to be lowered (paragraph 6.78), and the
#' table has no figure for that.
#'
#' @param category The type of project, by the name in the table below.
#' @param dimension `"capex"` (default) for capital costs, `"duration"` for the
#'   time the works take, or `"opex"` for running costs.
#' @param bound `"upper"` (default) or `"lower"`. The guidance starts from the
#'   upper figure, and lowers it as risks are dealt with.
#'
#' @return A single number: the allowance as a decimal, so `0.51` is 51 percent.
#'
#' @details
#' Percentages, upper and lower:
#'
#' | `category` | `"capex"` | `"duration"` | For example |
#' |---|---|---|---|
#' | `"standard_buildings"` | 24, 2 | 4, 1 | Offices, general hospitals, prisons |
#' | `"non_standard_buildings"` | 51, 4 | 39, 2 | Specialist hospitals, refurbishments |
#' | `"standard_civil_engineering"` | 44, 3 | 20, 1 | Most new roads |
#' | `"non_standard_civil_engineering"` | 66, 6 | 25, 3 | Innovative rail |
#' | `"equipment_development"` | 200, 10 | 54, 10 | Manufactured equipment, ICT development |
#'
#' `"outsourcing"` (facilities management, such as ICT services and maintenance)
#' has only `"opex"`: 41 and 0. No other type has a figure for running costs.
#' Asking for one that is not in the table is an error.
#'
#' The upper figures are the average found at outline business case stage, so an
#' earlier stage may need more (paragraph 3.3).
#'
#' @references
#' HM Treasury (2003). Supplementary Green Book Guidance: Optimism Bias.
#' Prepared from Mott MacDonald (2002), Review of Large Public Procurement in
#' the UK.
#' \url{https://www.gov.uk/government/publications/green-book-supplementary-guidance-optimism-bias}
#'
#' HM Treasury (2026). The Green Book, paragraphs 6.77 to 6.83.
#'
#' @family optimism bias
#'
#' @export
#' @examples
#' gb_optimism_bias("non_standard_buildings")
#' gb_optimism_bias("non_standard_buildings", bound = "lower")
#' gb_optimism_bias("standard_civil_engineering", dimension = "duration")
#' gb_optimism_bias("outsourcing", dimension = "opex")
gb_optimism_bias <- function(category, dimension = "capex", bound = "upper") {
  tbl <- .read_table("optimism_bias")
  .choose(category, tbl$category, "category")
  .choose(dimension, c("capex", "duration", "opex"), "dimension")
  .choose(bound, c("upper", "lower"), "bound")
  value <- tbl[[paste(dimension, bound, sep = "_")]][tbl$category == category]
  if (is.na(value)) {
    cli::cli_abort(c(
      "HM Treasury's table has no {.val {dimension}} figure for {.val {category}}.",
      "i" = if (category == "outsourcing") {
        "For outsourcing it covers running costs only: use {.code dimension = \"opex\"}."
      } else {
        "Only outsourcing has a figure for running costs."
      }
    ))
  }
  value
}

#' Raise costs for optimism bias
#'
#' Multiplies each value by `1 + ob_pct * (1 - mitigation)`.
#'
#' @param values Numbers. HM Treasury's percentages are for capital costs, so
#'   leave running costs out.
#' @param ob_pct The allowance as a decimal: `0.51` for 51 percent. Use
#'   [gb_optimism_bias()] for HM Treasury's figure. A negative number lowers a
#'   stream of benefits.
#' @param mitigation The share of the allowance that has been dealt with, from
#'   `0` (none, the default) to `1` (all of it).
#'
#' @return A numeric vector as long as `values`.
#'
#' @details
#' The guidance sets conditions for `mitigation`. There must be evidence for it,
#' checked by someone independent (paragraph 3.17). It should bring the
#' allowance down to the lower figure, not to zero (paragraph 3.15). What the
#' mitigation costs goes into the project's own costs (Green Book, paragraph
#' 6.83).
#'
#' @references HM Treasury (2003). Supplementary Green Book Guidance: Optimism
#'   Bias, paragraphs 3.12 to 3.17.
#'
#' @family optimism bias
#'
#' @export
#' @examples
#' costs <- c(100, 50, 50)
#' upper <- gb_optimism_bias("non_standard_buildings")
#' gb_apply_ob(costs, upper)
#' gb_apply_ob(costs, upper, mitigation = 0.5)
gb_apply_ob <- function(values, ob_pct, mitigation = 0) {
  .check_numbers(values, "values")
  .check_ob_share(ob_pct, "ob_pct")
  .check_between(mitigation, "mitigation", 0, 1, hint = "It is a share: use 0.5 for half.")
  values * (1 + ob_pct * (1 - mitigation))
}

# The largest published figure is 200 percent, so 24 or 51 is a percentage typed
# as a whole number
.check_ob_share <- function(x, arg, call = parent.frame()) {
  .check_numbers(x, arg, one = TRUE, call = call)
  if (x > 3 || x <= -1) {
    cli::cli_abort(c(
      "{.arg {arg}} is a decimal: use 0.51 for 51 percent.",
      "x" = "{.val {x}} would be {format(100 * x, big.mark = ',')} percent. The largest published figure is 200 percent."
    ), call = call)
  }
  invisible(x)
}
