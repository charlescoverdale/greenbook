#' Compare multiple appraisal options
#'
#' Builds a side-by-side comparison of two or more `gb_appraisal`
#' objects. Returns a `gb_comparison` with a summary table, the rank of
#' each option by NPV and by BCR, and the option with the highest of each.
#'
#' @param ... `gb_appraisal` objects to compare. Pass as named
#'   arguments to control labels (e.g. `do_minimum = app1`). They should
#'   share a price year, discounting vintage and schedule; if they do not, a
#'   warning says what differs.
#' @param by Character. The rank the printed table is sorted by: `"npv"`
#'   (default) or `"bcr"`. `summary_table` itself keeps the order given.
#'
#' @return A `gb_comparison` object: a list with class
#'   `c("gb_comparison", "list")` and elements `options`,
#'   `summary_table` (NPV, BCR, equivalent annual cost, PV costs, PV
#'   benefits and both ranks), `preferred_npv` and `preferred_bcr` (the
#'   options with the highest NPV and the highest BCR), and `by`.
#'
#' @details
#' HM Treasury's business case guidance asks for around five shortlisted
#' options. Business as usual, the benchmark for the others, and the do
#' minimum must both be among them (paragraph 8.45).
#'
#' The ranks are a starting point, not a choice of preferred option. The
#' Green Book calls them an "initial ranking" that is "not sufficient on its
#' own", and says not to judge value for money with BCR thresholds
#' (paragraphs 6.95 to 6.97). HM Treasury's own worked example prefers an
#' option with neither the highest NPV nor the highest BCR.
#'
#' @references
#' HM Treasury (2026). The Green Book: UK Government Guidance on Appraisal
#' (October 2026), paragraphs 6.92 to 6.99.
#'
#' HM Treasury (2026). Guidance on developing business cases for projects
#' and programmes, paragraphs 8.45 and 8.65.
#' \url{https://www.gov.uk/government/publications/guidance-on-developing-business-cases}
#'
#' HM Treasury (2026). Green Book supplementary guidance: examples of
#' appraisal calculations, chapter 9.
#'
#' @family appraisal
#' @seealso [gb_appraise()], [gb_economic_case()].
#'
#' @export
#' @examples
#' do_minimum <- gb_appraise(c(50, 0, 0, 0, 0), c(0, 20, 20, 20, 20))
#' do_max <- gb_appraise(c(150, 0, 0, 0, 0), c(0, 50, 50, 50, 50))
#' gb_compare(do_minimum = do_minimum, do_max = do_max)
gb_compare <- function(..., by = "npv") {
  by <- match.arg(by, c("npv", "bcr"))
  options <- list(...)
  if (length(options) < 2L) {
    cli::cli_abort("{.fn gb_compare} requires at least two appraisals.")
  }
  names(options) <- .fill_names(options, "option_")
  for (i in seq_along(options)) {
    if (!inherits(options[[i]], "gb_appraisal")) {
      cli::cli_abort("All inputs must be {.cls gb_appraisal} objects.")
    }
  }
  .warn_basis(options, "options")

  rows <- lapply(seq_along(options), function(i) {
    a <- options[[i]]
    eanc <- tryCatch(gb_eanc(a), error = function(e) NA_real_)
    data.frame(
      option = names(options)[i],
      npv = a$npv,
      bcr = a$bcr %||% NA_real_,
      eanc = eanc,
      pv_costs = a$pv_costs %||% NA_real_,
      pv_benefits = a$pv_benefits %||% NA_real_,
      stringsAsFactors = FALSE
    )
  })
  tbl <- do.call(rbind, rows)

  tbl$rank_npv <- rank(-tbl$npv, ties.method = "min", na.last = "keep")
  tbl$rank_bcr <- rank(-tbl$bcr, ties.method = "min", na.last = "keep")

  preferred_npv <- tbl$option[which.max(tbl$npv)]
  preferred_bcr <- if (any(!is.na(tbl$bcr))) tbl$option[which.max(tbl$bcr)] else NA_character_

  out <- list(
    options = options,
    summary_table = tbl,
    preferred_npv = preferred_npv,
    preferred_bcr = preferred_bcr,
    by = by
  )
  class(out) <- c("gb_comparison", "list")
  out
}

#' @export
print.gb_comparison <- function(x, ...) {
  cli::cli_h1("Green Book option comparison")
  cli::cli_text("{.val {length(x$options)}} options compared, sorted by {.field {x$by}}")
  cli::cli_text("Highest NPV: {.val {x$preferred_npv}}")
  if (!is.na(x$preferred_bcr)) {
    cli::cli_text("Highest BCR: {.val {x$preferred_bcr}}")
  }
  cat("\n")
  print(.sorted_options(x), row.names = FALSE)
  invisible(x)
}

.sorted_options <- function(x) {
  x$summary_table[order(x$summary_table[[paste0("rank_", x$by)]]), ]
}

#' @export
summary.gb_comparison <- function(object, ...) {
  cat("Green Book option comparison\n")
  cat("----------------------------\n")
  cat(sprintf("Options    : %d\n", length(object$options)))
  cat(sprintf("Sorted by  : %s\n", object$by))
  cat(sprintf("Highest NPV: %s\n", object$preferred_npv))
  if (!is.na(object$preferred_bcr)) {
    cat(sprintf("Highest BCR: %s\n", object$preferred_bcr))
  }
  cat("\n")
  print(.sorted_options(object), row.names = FALSE)
  invisible(object)
}
