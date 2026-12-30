#' Appraise a proposal
#'
#' Takes the costs and benefits of each year and works out the net present
#' value (NPV) and the benefit-cost ratio (BCR). It can raise the costs for
#' optimism bias first.
#'
#' @section Which costs the optimism bias applies to:
#' `ob` raises every value in `costs`, and nothing in `other_costs`. HM
#' Treasury's percentages for buildings, civil engineering and equipment were
#' measured on capital costs and are meant for those alone (2003 guidance,
#' paragraph 3.16). There is no percentage for running costs, except for
#' outsourcing: the guidance asks for sensitivity tests instead (paragraph
#' 4.1). So **put capital costs in `costs` and running costs in
#' `other_costs`**. Over a long appraisal this can change the sign of the NPV:
#' see the second example.
#'
#' @param costs Numbers: costs in each year, as positive numbers and in real
#'   terms. If you use `ob`, give only the costs it is meant for.
#' @param benefits Numbers: benefits in each year, as long as `costs`.
#' @param years Whole numbers counted from the start of the appraisal (`0`, `1`,
#'   `2`, ...), one for each value. By default the first value is in year 0.
#' @param schedule,vintage Which discount rates to use. See [gb_stpr()].
#' @param ob Optimism bias: a type of project from [gb_optimism_bias()], such as
#'   `"standard_buildings"`, for HM Treasury's upper figure, or your own number
#'   as a decimal (`0.51` for 51 percent). By default there is none.
#' @param ob_dimension `"capex"` (default), or `"opex"` with
#'   `ob = "outsourcing"`. Used only when `ob` is a type of project.
#' @param ob_mitigation The share of the optimism bias that has been dealt with,
#'   from `0` (default) to `1`. See [gb_apply_ob()] for when it may be used.
#' @param base_year The price year of the costs and benefits, such as `2026`. It
#'   is a label, kept with the result: no value is changed. The official values
#'   in this package come in different price years, so give the same `base_year`
#'   to [gb_carbon_value()], [gb_qaly()] and [gb_wellby()], and the same `year`
#'   to [gb_vpf()].
#' @param other_costs Numbers: costs that the optimism bias does not cover, such
#'   as running costs, as long as `costs`. `0` says there are none.
#'
#' @return A `gb_appraisal`. Use `summary()` for a report. It is a list with:
#'
#' * `npv`, `bcr`, `pv_costs` and `pv_benefits`. `bcr` is `NA` when the present
#'   value of costs is zero or less.
#' * `years`, `costs` (after optimism bias, with `other_costs` added),
#'   `benefits`, `cashflow` (benefits less costs) and `pv` (its present value in
#'   each year).
#' * `optimism_bias`, the share the costs were raised by, after mitigation. With
#'   `ob`, also `optimism_bias_unmitigated` and `ob_mitigation`.
#' * `schedule`, `vintage`, `base_year`, and `other_costs` and `ob_category` when
#'   given.
#'
#' @references
#' HM Treasury (2026). The Green Book: UK Government Guidance on Appraisal,
#' Table 10.
#'
#' HM Treasury (2003). Supplementary Green Book Guidance: Optimism Bias,
#' paragraphs 3.16 and 4.1.
#'
#' @family appraisal
#'
#' @export
#' @examples
#' costs <- c(100, 50, 50, 0, 0, 0, 0, 0, 0, 0)
#' benefits <- c(0, 0, 0, 30, 30, 30, 30, 30, 30, 30)
#' app <- gb_appraise(costs, benefits, base_year = 2026)
#' summary(app)
#'
#' # A building that costs 100, and then 10 a year to run for 60 years.
#' # Optimism bias is for the building only.
#' gb_appraise(costs = c(100, rep(0, 60)), other_costs = c(0, rep(10, 60)),
#'             benefits = c(0, rep(17, 60)), ob = "non_standard_buildings")
gb_appraise <- function(costs, benefits,
                        years = NULL,
                        schedule = "standard",
                        ob = NULL,
                        ob_dimension = "capex",
                        ob_mitigation = 0,
                        base_year = NULL,
                        vintage = "2026-10",
                        other_costs = NULL) {
  .check_numbers(costs, "costs")
  .check_numbers(benefits, "benefits")
  .check_same_length(costs, benefits, "costs", "benefits")
  .check_price_year(base_year)
  .check_between(ob_mitigation, "ob_mitigation", 0, 1, hint = "It is a share: use 0.5 for half.")
  if (!is.null(other_costs)) {
    .check_numbers(other_costs, "other_costs")
    if (length(other_costs) == 1L && other_costs == 0) other_costs <- rep(0, length(costs))
    .check_same_length(other_costs, costs, "other_costs", "costs")
  }
  .warn_cost_sign(costs, other_costs)
  schedule <- .match_schedule(schedule)
  if (is.null(years)) years <- seq_along(costs) - 1L
  .check_same_length(costs, years, "costs", "years")

  # Costs: optimism bias on `costs`, then the rest
  total <- costs
  ob_used <- NULL
  if (is.null(ob)) {
    if (ob_mitigation != 0) {
      cli::cli_warn("{.arg ob_mitigation} is ignored because {.arg ob} was not given.")
    }
  } else {
    ob_used <- .ob_share(ob, ob_dimension)
    if (is.character(ob) && is.null(other_costs)) .note_ob_scope(ob_dimension)
    total <- gb_apply_ob(costs, ob_used, mitigation = ob_mitigation)
  }
  if (!is.null(other_costs)) total <- total + other_costs

  present <- function(x) gb_discount(x, years, schedule = schedule, vintage = vintage)
  net <- benefits - total
  pv <- present(net)
  pv_costs <- sum(present(total))
  pv_benefits <- sum(present(benefits))

  out <- list(
    npv = sum(pv),
    bcr = if (pv_costs > 0) pv_benefits / pv_costs else NA_real_,
    pv_costs = pv_costs,
    pv_benefits = pv_benefits,
    cashflow = net,
    costs = total,
    benefits = benefits,
    years = years,
    pv = pv,
    schedule = schedule,
    base_year = base_year,
    vintage = vintage,
    optimism_bias = if (!is.null(ob_used)) ob_used * (1 - ob_mitigation),
    optimism_bias_unmitigated = ob_used,
    ob_mitigation = if (!is.null(ob_used)) ob_mitigation,
    ob_category = if (is.character(ob)) ob,
    other_costs = other_costs
  )
  class(out) <- c("gb_appraisal", "list")
  out
}

# `ob` as a share: HM Treasury's figure for a type of project, or the user's own
.ob_share <- function(ob, dimension, call = parent.frame()) {
  if (is.character(ob)) {
    if (identical(dimension, "duration")) {
      cli::cli_abort(c(
        "Optimism bias on duration lengthens the works. It does not raise costs.",
        "i" = "Move the costs and benefits to later years instead. {.code gb_optimism_bias(category, \"duration\")} gives the percentage."
      ), call = call)
    }
    .choose(dimension, c("capex", "opex"), "ob_dimension", call = call)
    .choose(ob, .read_table("optimism_bias")$category, "ob", call = call)
    return(gb_optimism_bias(ob, dimension = dimension))
  }
  if (!is.numeric(ob)) {
    cli::cli_abort("{.arg ob} must be a type of project or a number, not {.obj_type_friendly {ob}}.", call = call)
  }
  .check_ob_share(ob, "ob", call = call)
  if (ob < 0) {
    cli::cli_abort(c(
      "{.arg ob} cannot be negative: optimism bias raises costs.",
      "i" = "To lower benefits, use for example {.code gb_apply_ob(benefits, -0.1)}."
    ), call = call)
  }
  ob
}

# Costs typed as negative numbers would count as benefits
.warn_cost_sign <- function(costs, other_costs, call = parent.frame()) {
  all_negative <- function(x) any(x < 0) && all(x <= 0)
  if (all_negative(costs) || (!is.null(other_costs) && all_negative(other_costs))) {
    cli::cli_warn(c(
      "The costs are negative, so they count as benefits.",
      "i" = "Give costs as positive numbers."
    ), call = call)
  }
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
