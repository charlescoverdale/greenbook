#' Marginal excess tax burden
#'
#' Raises public spending by a rate you supply, to stand for the harm done by
#' the taxes that pay for it. **The Green Book does not ask for this.** It is
#' here for appraisals under another framework that does.
#'
#' The Green Book says the costs of raising public funds should not generally
#' be included, because most proposals are paid for from budgets fixed in
#' advance (2026, paragraph 6.44). Its one exception is private finance, and
#' that is handled by an extra test with a gilt rate (Annex A), not by an
#' uplift. The 2018 and 2022 editions left these costs out as well (paragraph
#' 5.9). No edition sets a rate, so there is no default here.
#'
#' @param values Numbers: public spending.
#' @param rate The rate as a decimal, from `0` to `1`. Take it from the
#'   framework that sets one, and cite that framework.
#'
#' @return A numeric vector as long as `values`: `values * (1 + rate)`.
#'
#' @references HM Treasury (2026). The Green Book, paragraph 6.44 and Annex A.
#'
#' @family adjustments
#'
#' @export
#' @examples
#' # Under a framework that sets 20 percent
#' gb_metb(c(100, 200), rate = 0.20)
gb_metb <- function(values, rate) {
  .check_numbers(values, "values")
  if (missing(rate) || is.null(rate)) {
    cli::cli_abort(c(
      "{.arg rate} is needed: the Green Book sets no marginal excess tax burden.",
      "i" = "Take it from the framework you are following."
    ))
  }
  .check_between(rate, "rate", 0, 1, hint = "It is a decimal: use 0.2 for 20 percent.")
  values * (1 + rate)
}
