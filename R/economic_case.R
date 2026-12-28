#' Lay out the economic case of a business case
#'
#' Prints an appraisal under the headings of the economic case, the second of
#' the five cases HM Treasury asks for in a business case, beside the text you
#' write for the other headings. It does no sums and judges nothing.
#'
#' @param appraisal An appraisal from [gb_appraise()] or [gb_npv()], or a
#'   comparison from [gb_compare()].
#' @param critical_success_factors,options_considered Text, one item for each
#'   factor or option.
#' @param non_monetised_impacts A data frame of effects with no money value, for
#'   example with columns for the impact, its direction and its size. It is
#'   printed as it is.
#' @param recommendation The preferred option and why, as one piece of text.
#' @param vfm_statement Your judgement of value for money, as one piece of text.
#'
#' @return A `gb_economic_case`: a list of what you gave. Print it for the
#'   layout.
#'
#' @details
#' The Green Book also asks for sensitivity tests and switching values for the
#' preferred option (paragraph 6.103). For the first, run [gb_appraise()] again
#' with other values. There is no function here for the second.
#'
#' @references HM Treasury (2026). Guidance on developing business cases
#'   for projects and programmes.
#'   \url{https://www.gov.uk/government/publications/guidance-on-developing-business-cases}
#'
#' @family appraisal
#'
#' @export
#' @examples
#' app <- gb_appraise(costs = c(100, 0, 0, 0, 0), benefits = c(0, 30, 30, 30, 30))
#' gb_economic_case(
#'   app,
#'   critical_success_factors = c("Strategic fit", "Affordability"),
#'   options_considered = c("Business as usual", "Do minimum", "Do maximum"),
#'   recommendation = "Do maximum: the only option that meets both factors."
#' )
gb_economic_case <- function(appraisal,
                             critical_success_factors = NULL,
                             options_considered = NULL,
                             non_monetised_impacts = NULL,
                             recommendation = NULL,
                             vfm_statement = NULL) {
  if (!inherits(appraisal, c("gb_appraisal", "gb_comparison"))) {
    cli::cli_abort("{.arg appraisal} must come from {.fn gb_appraise}, {.fn gb_npv} or {.fn gb_compare}, not {.obj_type_friendly {appraisal}}.")
  }
  .check_text(critical_success_factors, "critical_success_factors")
  .check_text(options_considered, "options_considered")
  .check_text(recommendation, "recommendation", one = TRUE)
  .check_text(vfm_statement, "vfm_statement", one = TRUE)
  if (!is.null(non_monetised_impacts) && !is.data.frame(non_monetised_impacts)) {
    cli::cli_abort("{.arg non_monetised_impacts} must be a data frame, not {.obj_type_friendly {non_monetised_impacts}}.")
  }

  out <- list(
    appraisal = appraisal,
    critical_success_factors = critical_success_factors,
    options_considered = options_considered,
    non_monetised_impacts = non_monetised_impacts,
    recommendation = recommendation,
    vfm_statement = vfm_statement
  )
  class(out) <- c("gb_economic_case", "list")
  out
}

.check_text <- function(x, arg, one = FALSE, call = parent.frame()) {
  if (is.null(x)) return(invisible(NULL))
  if (!is.character(x)) cli::cli_abort("{.arg {arg}} must be text, not {.obj_type_friendly {x}}.", call = call)
  if (anyNA(x)) cli::cli_abort("{.arg {arg}} has missing values.", call = call)
  if (one && length(x) != 1L) {
    cli::cli_abort("{.arg {arg}} must be one piece of text, not {length(x)}.", call = call)
  }
  invisible(x)
}

#' @export
print.gb_economic_case <- function(x, ...) {
  bullets <- function(title, items) {
    cli::cli_h2(title)
    if (is.null(items)) cli::cli_alert_info("Not specified")
    for (item in items) cli::cli_li("{item}")
  }
  text <- function(title, words) {
    if (is.null(words)) return()
    cli::cli_h2(title)
    cli::cli_text("{words}")
  }

  cli::cli_h1("Economic Case (Five Case Model)")
  bullets("Critical success factors", x$critical_success_factors)
  bullets("Options considered", x$options_considered)
  cli::cli_h2("Monetised summary")
  print(x$appraisal)
  if (!is.null(x$non_monetised_impacts)) {
    cli::cli_h2("Non-monetised impacts")
    print(x$non_monetised_impacts, row.names = FALSE)
  }
  text("Value for money", x$vfm_statement)
  text("Recommendation", x$recommendation)
  invisible(x)
}
