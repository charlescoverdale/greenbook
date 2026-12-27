#' Optimism bias sensitivity sweep
#'
#' Shows how NPV and BCR change with the share of optimism bias that has
#' been mitigated. The 2003 guidance asks for sensitivity tests around the
#' adjustment (paragraph 3.18), and for running costs, where it has no
#' percentage to offer, a check of how much they could rise before the
#' proposal stops being worthwhile (paragraph 4.1).
#'
#' @param costs Numeric vector of the cost values the uplift applies to. For
#'   HM Treasury's percentages, capital costs only: pass running costs as
#'   `other_costs`. See [gb_appraise()].
#' @param benefits Numeric vector of benefit values.
#' @param ob Either a category name or a numeric OB percentage as a decimal.
#' @param mitigations Numeric vector in `[0, 1]`. Mitigation
#'   fractions to test. Default `c(0, 0.25, 0.5, 0.75, 1.0)`. The last
#'   removes the uplift completely, which goes below the lower bound the
#'   guidance aims for (paragraph 3.15).
#' @param ... Passed to `gb_appraise()`, for example `other_costs`.
#'
#' @return A `gb_sensitivity_ob` object: a list with elements
#'   `mitigations`, `table` (a data frame with columns `mitigation`, `npv`,
#'   `bcr` and `pv_costs`), `npv` and `bcr`.
#'
#' @references HM Treasury (2003). Supplementary Green Book Guidance:
#'   Optimism Bias, paragraphs 3.15, 3.18 and 4.1.
#'
#' @family appraisal
#' @seealso [gb_appraise()], [gb_apply_ob()].
#'
#' @export
#' @examples
#' costs <- c(100, 50, 50, 0, 0, 0, 0, 0, 0, 0)
#' benefits <- c(0, 0, 0, 30, 30, 30, 30, 30, 30, 30)
#' gb_sensitivity_ob(costs, benefits, ob = "non_standard_buildings",
#'                   other_costs = 0)
gb_sensitivity_ob <- function(costs, benefits,
                              ob,
                              mitigations = c(0, 0.25, 0.5, 0.75, 1.0),
                              ...) {
  validate_numeric(mitigations, "mitigations")
  if (length(mitigations) == 0L) cli::cli_abort("{.arg mitigations} is empty.")
  if (any(mitigations < 0 | mitigations > 1)) {
    cli::cli_abort("{.arg mitigations} must all be in [0, 1].")
  }

  results <- lapply(mitigations, function(m) {
    app <- gb_appraise(costs, benefits, ob = ob, ob_mitigation = m, ...)
    data.frame(
      mitigation = m,
      npv = app$npv,
      bcr = app$bcr %||% NA_real_,
      pv_costs = app$pv_costs %||% NA_real_,
      stringsAsFactors = FALSE
    )
  })
  tbl <- do.call(rbind, results)

  out <- list(
    mitigations = mitigations,
    table = tbl,
    npv = tbl$npv,
    bcr = tbl$bcr
  )
  class(out) <- c("gb_sensitivity_ob", "list")
  out
}

#' @export
print.gb_sensitivity_ob <- function(x, ...) {
  cli::cli_h1("Optimism bias sensitivity")
  cat("\n")
  print(x$table, row.names = FALSE)
  invisible(x)
}
