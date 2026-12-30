#' Distributional weights
#'
#' A pound is worth more to someone poor than to someone rich. This returns the
#' Green Book's weight for that: `(reference / income)^eta`, where the reference
#' is the national median income.
#'
#' @param income One or more incomes, above zero. The Green Book asks for median
#'   household income, equivalised: adjusted for the size of the household.
#' @param eta How fast a pound loses value as income rises: the elasticity of
#'   the marginal utility of consumption. Default `1.25`, the Green Book's value
#'   since 28 October 2026. Editions from 2018 used `1.3`, and the 2003 edition
#'   used `1`. `0` gives everyone a weight of 1.
#' @param reference The income to compare with: a number, or `"median"`
#'   (default) for the median of `income_data`. Without `income_data` it is the
#'   median of `income`, which is not what the Green Book asks for, and a warning
#'   says so.
#' @param income_data Incomes across the whole population, to take the median
#'   of.
#'
#' @return A numeric vector as long as `income`. Incomes below the reference
#'   have weights above 1.
#'
#' @references
#' HM Treasury (2026). The Green Book, paragraphs 7.9 to 7.15.
#'
#' Freeman, M. C. and Groom, B. (2026). Green Book Discount Rate Review:
#' Technical Annexes. HM Treasury. The source of 1.25.
#'
#' Acland, D. and Greenberg, D.H. (2023). The Elasticity of Marginal Utility of
#' Income for Distributional Weighting and Social Discounting: A Meta-Analysis.
#' Journal of Benefit-Cost Analysis, 14(2), 386-405.
#' \doi{10.1017/bca.2023.29}. A review of the evidence that arrives at a higher
#' figure: 1.6, with a range of 1.2 to 2.0.
#'
#' @family distributional
#'
#' @export
#' @examples
#' # Against a national median of GBP 35,000 (a made-up figure)
#' gb_dist_weight(c(15000, 35000, 70000), reference = 35000)
gb_dist_weight <- function(income, eta = 1.25, reference = "median",
                           income_data = NULL) {
  .check_incomes(income, "income")
  .check_numbers(eta, "eta", one = TRUE)
  if (eta < 0) cli::cli_abort("{.arg eta} cannot be negative: it would give poorer people a lower weight.")

  if (identical(reference, "median")) {
    if (is.null(income_data) && eta > 0) { # with eta = 0 every weight is 1
      cli::cli_warn(c(
        if (length(unique(income)) == 1L) {
          "All incomes are the same and there is nothing to compare them with, so every weight is 1."
        } else {
          "The weights compare these incomes with each other, not with the country."
        },
        "i" = "The Green Book compares with the national median (paragraph 7.11). Give it in {.arg reference}, or incomes across the population in {.arg income_data}."
      ))
    }
    if (!is.null(income_data)) .check_incomes(income_data, "income_data")
    reference <- stats::median(income_data %||% income)
  } else {
    if (!is.numeric(reference)) {
      cli::cli_abort("{.arg reference} must be {.val median} or a number, not {.obj_type_friendly {reference}}.")
    }
    .check_numbers(reference, "reference", one = TRUE)
    .check_incomes(reference, "reference")
    if (!is.null(income_data)) {
      cli::cli_warn("{.arg income_data} is ignored because {.arg reference} is a number.")
    }
  }
  ratio <- stats::median(income) / reference
  if (ratio > 100 || ratio < 1 / 100) {
    cli::cli_warn(c(
      "The incomes and the {.arg reference} are more than a hundred times apart.",
      "i" = "Check that both are in the same units, such as pounds a year and not thousands of pounds."
    ))
  }
  (reference / income)^eta
}

.check_incomes <- function(x, arg, call = parent.frame()) {
  .check_numbers(x, arg, call = call)
  if (any(x <= 0)) cli::cli_abort("{.arg {arg}} must be more than zero.", call = call)
}

#' Net present value with distributional weights
#'
#' Multiplies the change in one group's income in each year by the weight for
#' that group, then discounts it.
#'
#' The Green Book weights each group's own gain or loss (paragraphs 7.9 and
#' 7.12). So leave out costs that other people pay, such as the taxpayer: work
#' those out with [gb_npv()] and take them off, as in the example. Net figures
#' for a whole project would weight the taxpayer's costs as if the people it
#' helps had paid them, and the poorer they are the worse it would look.
#'
#' The Green Book says weighted results must be shown beside unweighted ones
#' (paragraph 7.13). The result holds both, and printing it shows both.
#'
#' @param cashflow The change in the income of one group in each year from year
#'   0, in real terms. A figure below zero is a loss to that group, and a
#'   warning says how it is weighted.
#' @param recipient_income The income of that group in each year, as long as
#'   `cashflow`.
#' @param eta,reference,income_data See [gb_dist_weight()]. Give a national
#'   median in `reference`, or `income_data`. Without either, incomes are
#'   compared with each other, with a warning. `eta` is `1.25` whatever the
#'   `vintage`: with `vintage = "2003"`, give the `eta` of the edition you want.
#' @param schedule,vintage Which discount rates to use. See [gb_stpr()].
#' @param base_year The price year of the cash flow, such as `2026`. It is a
#'   label, kept with the result: no value is changed.
#'
#' @return A `gb_appraisal`, as from [gb_npv()], that also holds `weights`,
#'   `eta` and `unweighted_npv`. `npv` is the weighted figure, and `cashflow`
#'   and `pv` are weighted too.
#'
#' @references HM Treasury (2026). The Green Book, paragraphs 7.9 to 7.15.
#'
#' @family distributional
#'
#' @export
#' @examples
#' # GBP 30 a year for people on GBP 15,000, against a national median of
#' # GBP 35,000 (a made-up figure)
#' gain <- gb_dist_weighted_npv(rep(30, 5), recipient_income = rep(15000, 5),
#'                              reference = 35000)
#' gain
#'
#' # The taxpayer pays GBP 160 for it in year 0. That cost is not weighted.
#' gain$npv - gb_npv(160)$npv
gb_dist_weighted_npv <- function(cashflow, recipient_income, eta = 1.25,
                                 schedule = "standard",
                                 reference = "median",
                                 income_data = NULL,
                                 vintage = "2026-10",
                                 base_year = NULL) {
  .check_numbers(cashflow, "cashflow")
  .check_incomes(recipient_income, "recipient_income")
  .check_same_length(cashflow, recipient_income, "cashflow", "recipient_income")
  losses <- which(cashflow < 0)
  if (length(losses) > 0L) {
    cli::cli_warn(c(
      "{length(losses)} figure{?s} in {.arg cashflow} {?is/are} below zero, and {?is/are} weighted as a loss to the people in {.arg recipient_income}.",
      "i" = "If someone else pays, such as the taxpayer, leave those costs out and take them off unweighted: see the example in {.help gb_dist_weighted_npv}."
    ))
  }
  if (missing(eta) && .stpr_vintage(vintage) == "2003") {
    cli::cli_warn(c(
      "{.arg eta} is 1.25, the October 2026 value, but the discount rates are from an earlier edition.",
      "i" = "Editions from 2018 used 1.3: pass {.code eta = 1.3}. The 2003 edition used 1."
    ))
  }
  weights <- gb_dist_weight(recipient_income, eta = eta, reference = reference,
                            income_data = income_data)
  npv <- function(x) gb_npv(x, schedule = schedule, base_year = base_year, vintage = vintage)
  out <- npv(cashflow * weights)
  out$weights <- weights
  out$eta <- eta
  out$unweighted_npv <- npv(cashflow)$npv
  out
}
