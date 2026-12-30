#' Compare options
#'
#' Puts two or more appraisals side by side, with their net present value (NPV),
#' benefit-cost ratio (BCR) and equivalent annual value, and ranks them.
#'
#' @param ... Two or more appraisals from [gb_appraise()] or [gb_npv()]. Name
#'   them to label the options: `gb_compare(small = a, large = b)`. A warning
#'   says so if their price years, discount rates or weights differ, and a
#'   message if they run for different lengths of time.
#' @param by How to sort the printed table: `"npv"` (default) or `"bcr"`.
#'
#' @return A `gb_comparison`: a list with `options`, `summary_table`,
#'   `preferred_npv` and `preferred_bcr` (the options with the highest NPV and
#'   BCR) and `by`. `summary_table` is a data frame with one row for each
#'   option, in the order given, and the columns `option`, `npv`, `bcr`, `eanc`
#'   (see [gb_eanc()]), `pv_costs`, `pv_benefits`, `rank_npv` and `rank_bcr`.
#'   `bcr`, `pv_costs` and `pv_benefits` are `NA` for an appraisal from
#'   [gb_npv()], which has no separate costs. `eanc` is `NA` for one with only
#'   year 0.
#'
#' @details
#' The ranks are a starting point, not a choice. The Green Book calls them an
#' "initial ranking" that is "not sufficient on its own", and says not to judge
#' value for money by BCR thresholds (paragraphs 6.95 to 6.97). In HM Treasury's
#' own worked example the preferred option has neither the highest NPV nor the
#' highest BCR.
#'
#' Business as usual and the do minimum should both be among the options. HM
#' Treasury's guidance on business cases asks for around five (paragraph 8.45).
#'
#' @references
#' HM Treasury (2026). The Green Book, paragraphs 6.92 to 6.99.
#'
#' HM Treasury (2026). Guidance on developing business cases for projects
#' and programmes, paragraphs 8.45 and 8.65.
#' \url{https://www.gov.uk/government/publications/guidance-on-developing-business-cases}
#'
#' HM Treasury (2026). Green Book supplementary guidance: examples of
#' appraisal calculations, chapter 9.
#'
#' @family appraisal
#'
#' @export
#' @examples
#' small <- gb_appraise(costs = c(50, 0, 0, 0, 0), benefits = c(0, 20, 20, 20, 20))
#' large <- gb_appraise(costs = c(150, 0, 0, 0, 0), benefits = c(0, 50, 50, 50, 50))
#' gb_compare(small = small, large = large)
gb_compare <- function(..., by = "npv") {
  .choose(by, c("npv", "bcr"), "by")
  options <- list(...)
  if (!all(vapply(options, inherits, logical(1), "gb_appraisal"))) {
    cli::cli_abort(c(
      "Every option must be an appraisal, from {.fn gb_appraise} or {.fn gb_npv}.",
      "i" = "If yours are in a list, use {.code do.call(gb_compare, options)}."
    ))
  }
  if (length(options) < 2L) cli::cli_abort("Give at least two appraisals to compare.")

  labels <- names(options) %||% rep("", length(options))
  unnamed <- is.na(labels) | labels == ""
  labels[unnamed] <- paste0("option_", seq_along(options))[unnamed]
  if (anyDuplicated(labels)) cli::cli_abort("Each option needs its own name.")
  names(options) <- labels
  .warn_basis(options)
  if (length(unique(vapply(options, .horizon, integer(1)))) > 1L) {
    cli::cli_inform(c(
      "i" = "These options run for different lengths of time, so a higher NPV may only mean a longer life. Compare {.field eanc}, the value for each year, as well."
    ))
  }

  field <- function(name) {
    vapply(options, function(a) as.numeric(a[[name]] %||% NA_real_), numeric(1), USE.NAMES = FALSE)
  }
  tbl <- data.frame(
    option = labels,
    npv = field("npv"),
    bcr = field("bcr"),
    eanc = vapply(options, function(a) if (.horizon(a) > 0L) gb_eanc(a) else NA_real_,
                  numeric(1), USE.NAMES = FALSE),
    pv_costs = field("pv_costs"),
    pv_benefits = field("pv_benefits"),
    stringsAsFactors = FALSE
  )
  tbl$rank_npv <- rank(-tbl$npv, ties.method = "min", na.last = "keep")
  tbl$rank_bcr <- rank(-tbl$bcr, ties.method = "min", na.last = "keep")

  out <- list(
    options = options,
    summary_table = tbl,
    preferred_npv = tbl$option[which.max(tbl$npv)],
    preferred_bcr = if (all(is.na(tbl$bcr))) NA_character_ else tbl$option[which.max(tbl$bcr)],
    by = by
  )
  class(out) <- c("gb_comparison", "list")
  out
}

# Warn when the options were not measured on the same basis
.warn_basis <- function(options, call = parent.frame()) {
  differ <- function(get) length(unique(lapply(options, get))) > 1L
  price <- lapply(options, function(a) a$base_year)
  basis <- c(
    "price year" = length(unique(unlist(price))) > 1L,
    "discounting vintage" = differ(function(a) .stpr_vintage(a$vintage)),
    "discount schedule" = differ(function(a) a$schedule),
    "distributional weights" = differ(function(a) as.numeric(a$eta %||% 0)),
    "marginal excess tax burden" = differ(function(a) as.numeric(a$metb_rate %||% 0))
  )
  if (any(basis)) {
    cli::cli_warn(c(
      "These options differ in {names(basis)[basis]}, so their NPVs cannot be compared.",
      "i" = "Appraise them again on one basis first."
    ), call = call)
  } else if (any(lengths(price) == 0L) && any(lengths(price) > 0L)) {
    cli::cli_warn("Some of these options have no {.arg base_year}, so nothing can tell whether their prices match.",
                  call = call)
  }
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
