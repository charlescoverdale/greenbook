#' Full Green Book appraisal in one call
#'
#' Runs an end-to-end appraisal: optionally applies optimism bias to
#' costs, optionally applies a marginal excess tax burden (METB),
#' computes NPV under the kinked
#' STPR, and returns BCR alongside provenance.
#'
#' @section Which costs the uplift applies to:
#' `ob` raises every value in `costs`. HM Treasury's percentages for buildings,
#' civil engineering and equipment were measured on capital costs, and are
#' meant for those alone: "The present value of the capital costs should be
#' multiplied by the optimism bias factor" (2003 guidance, paragraph 3.16).
#' For running costs, Mott MacDonald could not recommend a percentage except for
#' outsourcing, and the guidance asks for sensitivity tests instead
#' (paragraph 4.1). So put capital costs in `costs` and running costs in
#' `other_costs`. Over a long appraisal this can change the sign of the NPV:
#' see the second example.
#'
#' @param costs Numeric vector of cost values per period (real
#'   terms, base year fixed). Sign convention: enter as positive
#'   numbers; `gb_appraise()` handles the netting. If you use `ob`, give
#'   only the costs the uplift is meant for, and the rest in `other_costs`.
#' @param benefits Numeric vector of benefit values per period.
#'   Same length as `costs`.
#' @param years Optional integer vector of years counted from the start
#'   of the appraisal (`0`, `1`, `2`, ...), not calendar years. Defaults
#'   to `0:(length(costs) - 1)`.
#' @param schedule One of `"standard"` (default), `"health"` or
#'   `"reduced"`. See [gb_stpr()].
#' @param ob Optional. Either a category name (character) or a
#'   number written as a decimal (`0.51` for 51 percent). The uplift is
#'   applied to every value in `costs`, and not to `other_costs`.
#' @param ob_dimension One of `"capex"` (default) or `"opex"`, which only
#'   `"outsourcing"` has. Only used when `ob` is a category name. See
#'   [gb_optimism_bias()]. Works duration percentages lengthen the
#'   programme and do not raise costs, so `"duration"` is an error here.
#' @param ob_mitigation Numeric in `[0, 1]`. Mitigation fraction. See
#'   [gb_apply_ob()].
#' @param metb Logical. If `TRUE`, applies a marginal excess tax burden
#'   uplift to costs. The Green Book sets no METB and says the costs of
#'   raising public funds should not generally be included, so leave this
#'   `FALSE` for Green Book appraisal. See [gb_metb()].
#' @param metb_rate Numeric. The METB rate, required when `metb = TRUE`.
#'   No default: take it from the framework that sets one.
#' @param base_year Optional integer. The price year of `costs` and
#'   `benefits`. It is a label: nothing is rebased. The valuation functions
#'   return different price years unless told otherwise (carbon 2025, VPF
#'   2023, QALY 2020-21, WELLBY 2019), so pass the same `base_year` to each
#'   of them.
#' @param vintage Discounting vintage, `"2026-10"` (default) or `"2003"`.
#'   Selects the STPR schedule (see [gb_stpr()]) and is stored on the
#'   returned object.
#' @param other_costs Optional numeric vector of costs that the optimism
#'   bias uplift does not cover, such as running costs. Same length as
#'   `costs`. Added to `costs` after the uplift and before any METB. Use
#'   `0` to say there are none.
#'
#' @return A `gb_appraisal` object with extra fields `bcr`,
#'   `pv_costs`, `pv_benefits`, `costs`, `benefits`,
#'   `optimism_bias`, `metb_applied`. `costs` is the total after the uplift,
#'   with `other_costs` added. `optimism_bias` is the uplift applied, after
#'   mitigation. When `ob` is supplied, `optimism_bias_unmitigated` and
#'   `ob_mitigation` record the two figures behind it. `other_costs` and
#'   `metb_rate` are kept when supplied.
#'
#' @references
#' HM Treasury (2026). The Green Book: UK Government Guidance on Appraisal.
#'
#' HM Treasury (2003). Supplementary Green Book Guidance: Optimism Bias,
#' paragraphs 3.16, 3.24 and 4.1.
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
#'                    ob_mitigation = 0.5, base_year = 2024, other_costs = 0)
#' app
#'
#' # A building that costs 100, then 10 a year to run for 60 years. The uplift
#' # is for the building only.
#' capital <- c(100, rep(0, 60))
#' running <- c(0, rep(10, 60))
#' gb_appraise(capital, c(0, rep(17, 60)), ob = "non_standard_buildings",
#'             other_costs = running)
gb_appraise <- function(costs, benefits,
                        years = NULL,
                        schedule = "standard",
                        ob = NULL,
                        ob_dimension = "capex",
                        ob_mitigation = 0,
                        metb = FALSE,
                        metb_rate = NULL,
                        base_year = NULL,
                        vintage = "2026-10",
                        other_costs = NULL) {
  validate_numeric(costs, "costs")
  validate_numeric(benefits, "benefits")
  if (length(costs) != length(benefits)) {
    cli::cli_abort("{.arg costs} and {.arg benefits} must have equal length.")
  }
  if (length(costs) == 0L) cli::cli_abort("{.arg costs} and {.arg benefits} are empty.")
  validate_base_year(base_year)
  if (!is.null(other_costs)) {
    validate_numeric(other_costs, "other_costs")
    if (identical(as.numeric(other_costs), 0)) other_costs <- rep(0, length(costs))
    if (length(other_costs) != length(costs)) {
      cli::cli_abort("{.arg other_costs} must have the same length as {.arg costs}.")
    }
  }
  schedule <- .match_schedule(schedule)
  .check_schedule_vintage(schedule, .stpr_vintage(vintage))

  costs_adj <- costs
  ob_pct_used <- NULL
  if (is.null(ob) && !identical(as.numeric(ob_mitigation), 0)) {
    cli::cli_warn("{.arg ob_mitigation} is ignored because {.arg ob} was not given.")
  }
  if (!is.null(ob)) {
    if (identical(ob_dimension, "duration")) {
      cli::cli_abort(c(
        "Works duration optimism bias lengthens the programme; it does not raise costs.",
        "i" = "Move the costs and benefits to later years instead. {.code gb_optimism_bias(category, \"duration\")} gives the percentage."
      ))
    }
    if (is.character(ob)) {
      ob_pct_used <- gb_optimism_bias(ob, dimension = ob_dimension)
      if (is.null(other_costs)) .note_ob_scope(ob_dimension)
    } else if (is.numeric(ob) && length(ob) == 1L) {
      if (!is.na(ob) && ob < 0) {
        cli::cli_abort(c(
          "{.arg ob} cannot be negative: optimism bias raises costs.",
          "i" = "To lower benefits, use for example {.code gb_apply_ob(benefits, -0.1)}."
        ))
      }
      ob_pct_used <- ob
    } else {
      cli::cli_abort("{.arg ob} must be a category name or a numeric scalar.")
    }
    costs_adj <- gb_apply_ob(costs_adj, ob_pct_used, mitigation = ob_mitigation)
  }
  if (!is.null(other_costs)) costs_adj <- costs_adj + other_costs

  if (isTRUE(metb)) {
    if (is.null(metb_rate)) {
      cli::cli_abort(c(
        "{.arg metb_rate} is required when {.code metb = TRUE}.",
        "i" = "The Green Book sets no marginal excess tax burden; supply the rate from the framework that sets one."
      ))
    }
    costs_adj <- gb_metb(costs_adj, rate = metb_rate)
  } else if (!is.null(metb_rate)) {
    cli::cli_warn("{.arg metb_rate} is ignored because {.arg metb} is {.code FALSE}.")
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
    ob_category = if (is.character(ob)) ob,
    metb_applied = isTRUE(metb),
    metb_rate = if (isTRUE(metb)) metb_rate,
    other_costs = other_costs
  )
  class(out) <- c("gb_appraisal", "list")
  out
}

# Said once a session: the published percentages do not cover every kind of cost
.note_ob_scope <- function(dimension) {
  kind <- if (identical(dimension, "opex")) "operating" else "capital"
  cli::cli_inform(
    c(
      "HM Treasury's percentage is for {kind} costs, and was applied to every value in {.arg costs}.",
      "i" = "Put any other costs in {.arg other_costs}, or use {.code other_costs = 0} if there are none."
    ),
    .frequency = "once", .frequency_id = "greenbook_ob_scope"
  )
}
