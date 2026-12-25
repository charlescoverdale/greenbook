#' Full Green Book appraisal in one call
#'
#' Runs an end-to-end appraisal: optionally applies optimism bias to
#' costs, optionally applies a marginal excess tax burden (METB),
#' computes NPV under the kinked
#' STPR, and returns BCR alongside provenance.
#'
#' @param costs Numeric vector of cost values per period (real
#'   terms, base year fixed). Sign convention: enter as positive
#'   numbers; `gb_appraise()` handles the netting.
#' @param benefits Numeric vector of benefit values per period.
#'   Same length as `costs`.
#' @param years Optional integer vector of years counted from the start
#'   of the appraisal (`0`, `1`, `2`, ...), not calendar years. Defaults
#'   to `0:(length(costs) - 1)`.
#' @param schedule One of `"standard"` (default), `"health"` or
#'   `"reduced"`. See [gb_stpr()].
#' @param ob Optional. Either a category name (character) or a
#'   numeric percentage. If supplied, optimism bias uplift is
#'   applied to `costs`.
#' @param ob_dimension One of `"capex"` (default), `"duration"` or
#'   `"opex"`. Only used when `ob` is a category name. See
#'   [gb_optimism_bias()].
#' @param ob_mitigation Numeric in `[0, 1]`. Mitigation fraction.
#' @param metb Logical. If `TRUE`, applies a marginal excess tax burden
#'   uplift to costs. The Green Book sets no METB and says the costs of
#'   raising public funds should not generally be included, so leave this
#'   `FALSE` for Green Book appraisal. See [gb_metb()].
#' @param metb_rate Numeric. The METB rate, required when `metb = TRUE`.
#'   No default: take it from the framework that sets one.
#' @param base_year Optional integer base year.
#' @param vintage Discounting vintage, `"2026-10"` (default) or `"2003"`.
#'   Selects the STPR schedule (see [gb_stpr()]) and is stored on the
#'   returned object.
#'
#' @return A `gb_appraisal` object with extra fields `bcr`,
#'   `pv_costs`, `pv_benefits`, `costs`, `benefits`,
#'   `optimism_bias`, `metb_applied`. `optimism_bias` is the uplift
#'   applied to costs, after mitigation. When `ob` is supplied,
#'   `optimism_bias_unmitigated` and `ob_mitigation` record the two
#'   figures behind it.
#'
#' @references
#' HM Treasury (2026). The Green Book: Central Government Guidance
#' on Appraisal and Evaluation.
#'
#' @family appraisal
#' @seealso [gb_npv()], [gb_optimism_bias()], [gb_metb()],
#'   [gb_dist_weighted_npv()].
#'
#' @export
#' @examples
#' costs <- c(100, 50, 50, 0, 0, 0, 0, 0, 0, 0)
#' benefits <- c(0, 0, 0, 30, 30, 30, 30, 30, 30, 30)
#' app <- gb_appraise(costs, benefits, ob = "non_standard_buildings",
#'                    ob_mitigation = 0.5, base_year = 2024)
#' app
gb_appraise <- function(costs, benefits,
                        years = NULL,
                        schedule = "standard",
                        ob = NULL,
                        ob_dimension = "capex",
                        ob_mitigation = 0,
                        metb = FALSE,
                        metb_rate = NULL,
                        base_year = NULL,
                        vintage = "2026-10") {
  validate_numeric(costs, "costs")
  validate_numeric(benefits, "benefits")
  if (length(costs) != length(benefits)) {
    cli::cli_abort("{.arg costs} and {.arg benefits} must have equal length.")
  }
  schedule <- .match_schedule(schedule)
  .check_schedule_vintage(schedule, .stpr_vintage(vintage))

  costs_adj <- costs
  ob_pct_used <- NULL
  if (!is.null(ob)) {
    if (is.character(ob)) {
      ob_pct_used <- gb_optimism_bias(ob, dimension = ob_dimension)
    } else if (is.numeric(ob) && length(ob) == 1L) {
      ob_pct_used <- ob
    } else {
      cli::cli_abort("{.arg ob} must be a category name or a numeric scalar.")
    }
    costs_adj <- gb_apply_ob(costs_adj, ob_pct_used, mitigation = ob_mitigation)
  }

  if (isTRUE(metb)) {
    if (is.null(metb_rate)) {
      cli::cli_abort(c(
        "{.arg metb_rate} is required when {.code metb = TRUE}.",
        "i" = "The Green Book sets no marginal excess tax burden; supply the rate from the framework that sets one."
      ))
    }
    costs_adj <- gb_metb(costs_adj, rate = metb_rate)
  }

  net <- benefits - costs_adj
  if (is.null(years)) years <- seq_along(net) - 1L

  pv_net <- gb_discount(net, years = years, schedule = schedule, vintage = vintage)
  pv_costs <- sum(gb_discount(costs_adj, years = years, schedule = schedule, vintage = vintage))
  pv_benefits <- sum(gb_discount(benefits, years = years, schedule = schedule, vintage = vintage))

  out <- list(
    npv = sum(pv_net),
    bcr = if (pv_costs > 0) pv_benefits / pv_costs else NA_real_,
    pv_costs = pv_costs,
    pv_benefits = pv_benefits,
    cashflow = net,
    costs = costs_adj,
    benefits = benefits,
    years = years,
    pv = pv_net,
    schedule = schedule,
    base_year = base_year,
    vintage = vintage,
    optimism_bias = if (!is.null(ob_pct_used)) ob_pct_used * (1 - ob_mitigation),
    optimism_bias_unmitigated = ob_pct_used,
    ob_mitigation = if (!is.null(ob_pct_used)) ob_mitigation,
    metb_applied = isTRUE(metb)
  )
  class(out) <- c("gb_appraisal", "list")
  out
}
