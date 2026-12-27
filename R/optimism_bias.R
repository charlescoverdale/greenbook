#' Optimism bias for a project category
#'
#' Returns an optimism bias adjustment from Table 1 of HM Treasury's
#' Supplementary Green Book Guidance: Optimism Bias (2003), prepared
#' from Mott MacDonald (2002). The table gives an upper and a lower
#' bound for each project type. The upper bounds are the average
#' optimism bias found at outline business case stage for traditionally
#' procured projects (paragraph 3.3): earlier stages may need a higher
#' adjustment, and the guidance treats the upper bound as the starting
#' point, reduced as risks are managed.
#'
#' Use your organisation's own record of past forecast errors if it has one.
#' The Green Book offers these figures only for when it does not (October 2026,
#' paragraphs 6.79 and 6.80). It also asks for benefits to be lowered and
#' programmes lengthened (paragraph 6.78), for which this table has no benefit
#' figures.
#'
#' @param category Character. One of
#'   `"standard_buildings"`, `"non_standard_buildings"`,
#'   `"standard_civil_engineering"`,
#'   `"non_standard_civil_engineering"`,
#'   `"equipment_development"`, `"outsourcing"`.
#' @param dimension Character. `"capex"` (default) for capital
#'   expenditure, `"duration"` for works duration, or `"opex"` for
#'   operating expenditure. Outsourcing has only `"opex"`; every other
#'   category has only `"capex"` and `"duration"`.
#' @param bound Character. `"upper"` (default) or `"lower"`.
#'
#' @return Numeric scalar: the adjustment as a decimal (e.g. 0.51 for
#'   51 percent).
#'
#' @details
#' Table 1 measures optimism bias for outsourcing projects on operating
#' expenditure (41 percent upper, 0 percent lower) and gives no works
#' duration figure. Before version 0.3.0 this function returned 41
#' percent as a capital expenditure figure for outsourcing, and 15
#' percent for its duration, a figure the table does not contain.
#' Asking for a dimension the table does not cover is now an error.
#'
#' @references
#' HM Treasury (2003). Supplementary Green Book Guidance: Optimism
#' Bias, Table 1 and paragraphs 3.3 and 3.10.
#'
#' HM Treasury (2026). The Green Book: UK Government Guidance on Appraisal
#' (October 2026), paragraphs 6.77 to 6.83.
#'
#' Mott MacDonald (2002). Review of Large Public Procurement in the
#' UK. Report commissioned by HM Treasury.
#'
#' @family optimism bias
#' @seealso [gb_apply_ob()], [gb_categories()], [gb_appraise()].
#'
#' @export
#' @examples
#' gb_optimism_bias("non_standard_buildings")
#' gb_optimism_bias("non_standard_buildings", bound = "lower")
#' gb_optimism_bias("standard_civil_engineering", dimension = "duration")
#' gb_optimism_bias("outsourcing", dimension = "opex")
gb_optimism_bias <- function(category, dimension = "capex", bound = "upper") {
  dimension <- match.arg(dimension, c("capex", "duration", "opex"))
  bound <- match.arg(bound, c("upper", "lower"))
  tbl <- .read_optimism_bias()
  category <- match.arg(category, tbl$category)
  value <- tbl[[paste(dimension, bound, sep = "_")]][tbl$category == category]
  if (is.na(value)) {
    if (identical(category, "outsourcing")) {
      cli::cli_abort(c(
        "Table 1 has no {.val {dimension}} adjustment for outsourcing projects.",
        "i" = "Optimism bias for outsourcing is measured for operating expenditure: use {.code dimension = \"opex\"}."
      ))
    }
    cli::cli_abort(c(
      "Table 1 has no {.val {dimension}} adjustment for {.val {category}}.",
      "i" = "Only outsourcing projects have an operating expenditure ({.val opex}) adjustment."
    ))
  }
  value
}

#' Apply an optimism bias uplift to a cost stream
#'
#' Applies an OB uplift, optionally with a mitigation factor that
#' represents progress on risk identification and management:
#' `cost_with_ob = cost_baseline * (1 + ob_pct * (1 - mitigation))`.
#'
#' @param values Numeric vector of baseline values. The published
#'   percentages are for capital costs, so leave running costs out.
#' @param ob_pct Numeric scalar. Optimism bias percentage as a
#'   decimal: `0.51` for 51 percent. Pass `gb_optimism_bias(category)` to
#'   use the published upper bound. Use a negative number to lower a
#'   stream of benefits.
#' @param mitigation Numeric scalar in `[0, 1]`. Fraction of the
#'   upper bound that has been mitigated through project definition
#'   and risk management. Default `0` (no mitigation; full upper
#'   bound applied). The guidance asks for evidence, independently
#'   verified, before any reduction (paragraph 3.17), and aims for the lower
#'   bound rather than zero (paragraph 3.15): `mitigation = 1` removes the
#'   whole uplift. Add what the mitigation costs to the project's costs
#'   (Green Book, paragraph 6.83).
#'
#' @return A numeric vector the same length as `values`, with the
#'   uplift applied.
#'
#' @references HM Treasury (2003). Supplementary Green Book Guidance:
#'   Optimism Bias, paragraphs 3.12 to 3.17.
#'
#' @family optimism bias
#' @seealso [gb_optimism_bias()], [gb_appraise()].
#'
#' @export
#' @examples
#' costs <- c(100, 50, 50)
#' ob <- gb_optimism_bias("non_standard_buildings")
#' gb_apply_ob(costs, ob)
#' gb_apply_ob(costs, ob, mitigation = 0.5)
gb_apply_ob <- function(values, ob_pct, mitigation = 0) {
  validate_numeric(values, "values")
  validate_numeric(ob_pct, "ob_pct")
  validate_numeric(mitigation, "mitigation")
  if (length(ob_pct) != 1L) cli::cli_abort("{.arg ob_pct} must be scalar.")
  if (length(mitigation) != 1L) cli::cli_abort("{.arg mitigation} must be scalar.")
  if (mitigation < 0 || mitigation > 1) {
    cli::cli_abort("{.arg mitigation} must be in [0, 1].")
  }
  if (ob_pct > 3 || ob_pct <= -1) {
    cli::cli_abort(c(
      "{.arg ob_pct} is a decimal: use 0.51 for 51 percent.",
      "x" = "{.val {ob_pct}} would be {format(100 * ob_pct, big.mark = ',')} percent. The largest published figure is 200 percent."
    ))
  }
  values * (1 + ob_pct * (1 - mitigation))
}

#' Available optimism bias categories
#'
#' Returns Table 1 of the optimism bias guidance as a data frame, one
#' row per project type.
#'
#' @return A data frame with columns `category`, `description`,
#'   `capex_upper`, `capex_lower`, `duration_upper`, `duration_lower`,
#'   `opex_upper` and `opex_lower`. Entries the table does not give are
#'   `NA`: outsourcing has only operating expenditure bounds, and no
#'   other category has them.
#'
#' @references HM Treasury (2003). Supplementary Green Book Guidance:
#'   Optimism Bias, Table 1.
#'
#' @family optimism bias
#' @seealso [gb_optimism_bias()].
#'
#' @export
#' @examples
#' gb_categories()
gb_categories <- function() {
  tbl <- .read_optimism_bias()
  tbl[, c("category", "description", "capex_upper", "capex_lower",
          "duration_upper", "duration_lower", "opex_upper", "opex_lower")]
}
