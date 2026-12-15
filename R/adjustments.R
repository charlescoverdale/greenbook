#' Apply a marginal excess tax burden to public expenditure
#'
#' Uplifts expenditure by a user-supplied rate to reflect the welfare
#' cost of raising the money through distortionary taxation.
#'
#' @section Not part of Green Book appraisal:
#' No edition of the Green Book sets a marginal excess tax burden
#' (METB). The 2018 and 2022 editions leave the cost of raising public
#' funds out of shortlist appraisal (paragraph 5.9), and the 2026
#' edition says these costs should not generally be included, because
#' most proposals are funded from budgets fixed in advance (paragraph
#' 6.44). Its one exception, private finance model options, is handled
#' by discounting costs at a gilt rate as an extra sensitivity (Annex A),
#' not by an uplift.
#'
#' So this function has no default rate. Use it only for an appraisal
#' framework that sets a rate, and cite that framework. Before version
#' 0.3.0 it defaulted to 20 percent and returned 30 percent for
#' `vintage = "2003"`; neither value appears in any Green Book edition.
#'
#' @param values Numeric vector of expenditure values.
#' @param rate Numeric scalar. The METB rate as a decimal, between 0
#'   and 1. Required.
#' @param vintage Defunct. Supplying it is an error, because no Green
#'   Book edition sets a rate.
#'
#' @return A numeric vector the same length as `values`, with the
#'   uplift applied: `values * (1 + rate)`.
#'
#' @references HM Treasury (2026). The Green Book: Central Government
#'   Guidance on Appraisal and Evaluation, paragraph 6.44 and Annex A.
#'
#'   HM Treasury (2022). The Green Book, paragraph 5.9.
#'
#' @family adjustments
#' @seealso [gb_appraise()].
#'
#' @export
#' @examples
#' # A framework that sets a 20 percent rate
#' gb_metb(c(100, 200), rate = 0.20)
gb_metb <- function(values, rate, vintage = NULL) {
  validate_numeric(values, "values")

  if (!is.null(vintage)) {
    cli::cli_abort(c(
      "{.arg vintage} is defunct: no Green Book edition sets a marginal excess tax burden.",
      "i" = "The 2018 and 2022 editions leave the cost of raising public funds out of appraisal (paragraph 5.9); the 2026 edition says it should not generally be included (paragraph 6.44).",
      "i" = "Supply {.arg rate} from the appraisal framework that sets one."
    ))
  }
  if (missing(rate) || is.null(rate)) {
    cli::cli_abort(c(
      "{.arg rate} is required: the Green Book sets no marginal excess tax burden.",
      "i" = "Supply the rate set by the appraisal framework you are following."
    ))
  }

  validate_numeric(rate, "rate")
  if (length(rate) != 1L) cli::cli_abort("{.arg rate} must be scalar.")
  if (rate < 0 || rate > 1) cli::cli_abort("{.arg rate} must be in [0, 1].")

  values * (1 + rate)
}
