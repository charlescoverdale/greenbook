#' Aggregate sub-projects into a place-based business case
#'
#' Combines multiple `gb_appraisal` objects into a single portfolio
#' appraisal, for a place where several projects are delivered together.
#'
#' HM Treasury's guidance on place-based business cases (October 2026,
#' Annex A) asks for each project to be appraised on its own, and then the
#' whole package. It measures package synergy as the net present social
#' value of the package less the sum of the projects' own values. Here that
#' is `aggregate_npv - sum(per_project$npv)`. The `synergy` argument is a
#' shortcut that is not in the guidance: it raises or lowers total benefits
#' by a percentage. Where the projects change each other's costs or
#' benefits, appraise the package itself with [gb_appraise()].
#'
#' The guidance then adjusts the package for displacement, substitution and
#' leakage, to reach values for the UK as a whole (paragraphs A.13 to A.16).
#' This function does not: put those effects in each project first. The
#' guidance also says that a package does not always need a cost-benefit
#' analysis of its own (paragraph A.1).
#'
#' The projects must share a price year and a discounting vintage, because
#' their present values are added together. If they do not, it stops.
#'
#' @param ... `gb_appraisal` objects representing sub-projects, made with
#'   [gb_appraise()] so that each carries its PV costs and PV benefits.
#'   Pass as named arguments to label each.
#' @param place Character scalar. Place name (e.g. `"Greater
#'   Manchester"`). Optional.
#' @param synergy Numeric scalar in `[-0.5, 0.5]`. Optional uplift
#'   applied to aggregate benefits to capture cross-project synergy
#'   or drag. Default `0` (additive aggregation).
#'
#' @return A `gb_place_based` object with elements `projects`,
#'   `place`, `aggregate_npv`, `aggregate_bcr`, `per_project`,
#'   `synergy`.
#'
#' @references HM Treasury (2026). Developing place-based business cases,
#'   Annex A, paragraphs A.1 to A.16.
#'   \url{https://www.gov.uk/government/publications/guidance-on-developing-place-based-business-cases}
#'
#' @family appraisal
#' @seealso [gb_appraise()], [gb_compare()].
#'
#' @export
#' @examples
#' transport <- gb_appraise(c(100, 0, 0, 0, 0), c(0, 30, 30, 30, 30))
#' housing <- gb_appraise(c(50, 0, 0, 0, 0), c(0, 20, 20, 20, 20))
#' skills <- gb_appraise(c(20, 20, 0, 0, 0), c(0, 0, 15, 15, 15))
#' gb_place_based(transport = transport, housing = housing,
#'                skills = skills, place = "Example City")
gb_place_based <- function(..., place = NULL, synergy = 0) {
  validate_numeric(synergy, "synergy")
  if (length(synergy) != 1L) cli::cli_abort("{.arg synergy} must be scalar.")
  if (synergy < -0.5 || synergy > 0.5) {
    cli::cli_abort("{.arg synergy} must be in [-0.5, 0.5].")
  }

  projects <- list(...)
  if (length(projects) < 1L) {
    cli::cli_abort("{.fn gb_place_based} requires at least one project.")
  }
  names(projects) <- .fill_names(projects, "project_")
  for (i in seq_along(projects)) {
    if (!inherits(projects[[i]], "gb_appraisal")) {
      cli::cli_abort("All inputs must be {.cls gb_appraisal} objects.")
    }
  }

  no_pv <- vapply(projects, function(a) {
    is.null(a$pv_costs) || is.null(a$pv_benefits)
  }, logical(1))
  if (any(no_pv)) {
    cli::cli_abort(c(
      "{.val {names(projects)[no_pv]}} {?has/have} no PV costs and benefits to add up.",
      "i" = "Objects from {.fn gb_npv}, {.fn gb_carbon_npv} and {.fn gb_dist_weighted_npv} hold net cashflows only.",
      "i" = "Build each project with {.fn gb_appraise}, passing costs and benefits separately."
    ))
  }

  differ <- .basis_differences(projects)
  if (differ[["price year"]]) {
    found <- sort(unique(unlist(lapply(projects, function(a) a$base_year))))
    cli::cli_abort(c(
      "The projects are in the prices of different years ({found}), so their values cannot be added.",
      "i" = "Rebase the costs and benefits of each with {.fn gb_rebase} before appraising it."
    ))
  }
  if (differ[["discounting vintage"]]) {
    cli::cli_abort(c(
      "The projects were discounted under different editions of the guidance, so their values cannot be added.",
      "i" = "Appraise them all with the same {.arg vintage}."
    ))
  }
  other <- intersect(names(differ)[differ], c("discount schedule", "marginal excess tax burden"))
  if (length(other) > 0L) cli::cli_warn("These projects differ in {other}. Check that they belong in one total.")
  if (differ[["price year stated"]]) {
    cli::cli_warn("Some of these projects have no {.arg base_year}, so greenbook cannot tell whether their prices match.")
  }

  rows <- lapply(seq_along(projects), function(i) {
    a <- projects[[i]]
    data.frame(
      project = names(projects)[i],
      npv = a$npv,
      bcr = a$bcr %||% NA_real_,
      pv_costs = a$pv_costs %||% NA_real_,
      pv_benefits = a$pv_benefits %||% NA_real_,
      stringsAsFactors = FALSE
    )
  })
  tbl <- do.call(rbind, rows)

  total_pv_costs <- sum(tbl$pv_costs)
  total_pv_benefits <- sum(tbl$pv_benefits) * (1 + synergy)
  aggregate_npv <- total_pv_benefits - total_pv_costs
  aggregate_bcr <- if (total_pv_costs > 0) total_pv_benefits / total_pv_costs else NA_real_

  out <- list(
    projects = projects,
    place = place,
    aggregate_npv = aggregate_npv,
    aggregate_bcr = aggregate_bcr,
    per_project = tbl,
    synergy = synergy
  )
  class(out) <- c("gb_place_based", "list")
  out
}

#' @export
print.gb_place_based <- function(x, ...) {
  npv_str <- .format_gbp(x$aggregate_npv)
  bcr_str <- sprintf("%.2f", x$aggregate_bcr)
  syn_str <- sprintf("%+.0f%%", 100 * x$synergy)
  n_proj <- nrow(x$per_project)
  cli::cli_h1("Place-based business case")
  if (!is.null(x$place)) cli::cli_text("Place: {.field {x$place}}")
  cli::cli_text("Projects: {.val {n_proj}}")
  cli::cli_text("Aggregate NPV: {.val {npv_str}}")
  if (!is.na(x$aggregate_bcr)) {
    cli::cli_text("Aggregate BCR: {.val {bcr_str}}")
  }
  if (x$synergy != 0) {
    cli::cli_text("Synergy uplift: {.val {syn_str}}")
  }
  cat("\n")
  print(x$per_project, row.names = FALSE)
  invisible(x)
}
