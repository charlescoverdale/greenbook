#' One-page headline summary of an appraisal
#'
#' Returns the main figures of an appraisal in one object: NPV, BCR,
#' equivalent annual cost, payback year, optimism bias applied and vintage.
#' The Green Book's own summary metrics are NPV (which it calls net present
#' social value), BCR, return on public sector cost and net present unit
#' cost (Table 10). Payback and equivalent annual cost are not among them.
#'
#' @param appraisal A `gb_appraisal` object.
#'
#' @return A `gb_headline` object with elements `npv`, `bcr`,
#'   `eanc`, `payback_year`, `optimism_bias`, `metb_applied`,
#'   `vintage`, `base_year`, `horizon`. `payback_year` is the year from
#'   which cumulative present value stays above zero, or `NA` if it does
#'   not end above zero. `horizon` is the last year, because the Green Book
#'   counts horizons as additional to year 0 (paragraph 6.11). For an NPV
#'   with distributional weights, `eta` and `unweighted_npv` are there too.
#'
#' @family reporting
#' @seealso [gb_appraise()], [gb_to_latex()], [gb_to_excel()].
#'
#' @export
#' @examples
#' app <- gb_appraise(c(100, 0, 0, 0, 0), c(0, 30, 30, 30, 30))
#' gb_headline(app)
gb_headline <- function(appraisal) {
  if (!inherits(appraisal, "gb_appraisal")) {
    cli::cli_abort("{.arg appraisal} must be a {.cls gb_appraisal}.")
  }
  horizon <- .horizon(appraisal)
  payback_year <- .payback_year(appraisal$pv, appraisal$years)
  eanc <- tryCatch(gb_eanc(appraisal), error = function(e) NA_real_)

  out <- list(
    npv = appraisal$npv,
    bcr = appraisal$bcr %||% NA_real_,
    eanc = eanc,
    payback_year = payback_year,
    optimism_bias = appraisal$optimism_bias,
    metb_applied = isTRUE(appraisal$metb_applied),
    vintage = appraisal$vintage,
    base_year = appraisal$base_year,
    horizon = horizon
  )
  if (!is.null(appraisal$eta)) {
    out$eta <- appraisal$eta
    out$unweighted_npv <- appraisal$unweighted_npv
  }
  class(out) <- c("gb_headline", "list")
  out
}

# First year from which cumulative PV stays above zero, NA if it never does
.payback_year <- function(pv, years) {
  yrs <- sort(unique(years))
  by_year <- vapply(yrs, function(y) sum(pv[years == y]), numeric(1))
  not_yet <- which(cumsum(by_year) <= 0)
  if (length(not_yet) == 0L) return(yrs[1])
  if (max(not_yet) == length(yrs)) return(NA_integer_)
  yrs[max(not_yet) + 1L]
}

#' @export
print.gb_headline <- function(x, ...) {
  npv_str <- .format_gbp(x$npv)
  bcr_str <- if (!is.na(x$bcr)) sprintf("%.2f", x$bcr) else NA
  eanc_str <- if (!is.na(x$eanc)) .format_gbp(x$eanc) else NA
  ob_str <- if (!is.null(x$optimism_bias))
    .pct(x$optimism_bias) else NA
  cli::cli_h1("Appraisal headline")
  if (is.null(x$eta)) {
    cli::cli_text("NPV: {.val {npv_str}}")
  } else {
    cli::cli_text("NPV, distributionally weighted (eta {x$eta}): {.val {npv_str}}")
    if (!is.null(x$unweighted_npv)) {
      plain_str <- .format_gbp(x$unweighted_npv)
      cli::cli_text("NPV, unweighted: {.val {plain_str}}")
    }
  }
  if (!is.na(x$bcr)) cli::cli_text("BCR: {.val {bcr_str}}")
  if (!is.na(x$eanc)) cli::cli_text("EANC: {.val {eanc_str}}")
  if (!is.na(x$payback_year)) {
    cli::cli_text("Payback: year {.val {x$payback_year}}")
  } else {
    cli::cli_text("Payback: never (cumulative PV does not end above zero)")
  }
  if (!is.null(x$optimism_bias)) {
    cli::cli_text("Optimism bias applied: {ob_str}")
  }
  if (x$metb_applied) cli::cli_text("METB applied to costs")
  cli::cli_text("Horizon: {.val {x$horizon}} year{?s}")
  if (!is.null(x$base_year)) cli::cli_text("Base year: {.val {x$base_year}}")
  cli::cli_text("Vintage: Green Book {.val {x$vintage}}")
  invisible(x)
}

#' Cost per unit delivered
#'
#' Computes a cost-effectiveness ratio: the PV of costs per unit of
#' output. Compare it only between options that meet the same objective
#' (Green Book, paragraph 6.99).
#'
#' The Green Book's net present unit cost (NPUC, Table 10) is the same ratio
#' the other way up: quantifiable benefits divided by the PV of costs. Take
#' the reciprocal to get it.
#'
#' @param appraisal A `gb_appraisal` object from [gb_appraise()]. Objects
#'   that hold only net cashflows, as from [gb_npv()], have no separate
#'   costs, so the years with a negative net cashflow are used instead. That
#'   understates the costs when costs and benefits fall in the same year.
#' @param units_delivered Numeric scalar. The total quantity of the
#'   output being delivered (e.g. QALYs gained, tCO2e abated,
#'   WELLBYs added, jobs created).
#' @param unit Character. Label for the unit. Kept for the reader of the
#'   code: the function returns a plain number, so it is not shown.
#'
#' @return Numeric scalar: PV cost / units delivered, in GBP per
#'   unit.
#'
#' @references HM Treasury (2026). The Green Book: UK Government Guidance on
#'   Appraisal (October 2026), Table 10 and paragraph 6.99.
#'
#' @family reporting
#' @seealso [gb_appraise()].
#'
#' @export
#' @examples
#' app <- gb_appraise(c(100, 0, 0, 0, 0), c(0, 0, 0, 0, 0))
#' gb_cost_per_unit(app, units_delivered = 50, unit = "QALY")
gb_cost_per_unit <- function(appraisal, units_delivered, unit = "unit") {
  if (!inherits(appraisal, "gb_appraisal")) {
    cli::cli_abort("{.arg appraisal} must be a {.cls gb_appraisal}.")
  }
  validate_numeric(units_delivered, "units_delivered", require_positive = TRUE)
  if (length(units_delivered) != 1L) {
    cli::cli_abort("{.arg units_delivered} must be scalar.")
  }
  pv_costs <- appraisal$pv_costs %||% sum(pmax(-appraisal$pv, 0))
  pv_costs / units_delivered
}

# One decimal, so that 25.5 percent is not shown as 26
.pct <- function(x) sprintf("%.1f%%", 100 * x)

# Every line of the summary, for the LaTeX, Excel and Word exports alike.
# `value` is NA for lines that are not numbers; `text` is the line as printed.
.report_rows <- function(a) {
  out <- list()
  add <- function(metric, text, value = NA_real_, unit = "") {
    out[[length(out) + 1L]] <<- data.frame(
      metric = metric, value = as.numeric(value), unit = unit,
      text = as.character(text), stringsAsFactors = FALSE
    )
  }
  gbp <- function(metric, x) add(metric, .format_gbp(x), x, "GBP")
  pct <- function(metric, x) add(metric, .pct(x), 100 * x, "percent")

  if (is.null(a$eta)) {
    gbp("NPV", a$npv)
  } else {
    gbp("NPV, distributionally weighted", a$npv)
    if (!is.null(a$unweighted_npv)) gbp("NPV, unweighted", a$unweighted_npv)
    add("Distributional weights, eta", format(a$eta), a$eta)
  }
  if (!is.null(a$pv_costs)) gbp("PV costs", a$pv_costs)
  if (!is.null(a$pv_benefits)) gbp("PV benefits", a$pv_benefits)
  if (!is.null(a$bcr) && !is.na(a$bcr)) add("BCR", sprintf("%.2f", a$bcr), a$bcr)
  add("Schedule", a$schedule)
  add("Horizon", .years_text(.horizon(a)), .horizon(a), "years")
  if (is.null(a$base_year)) add("Base year", "not set") else add("Base year", a$base_year, a$base_year)
  add("Vintage", sprintf("Green Book %s", a$vintage))
  if (is.null(a$optimism_bias)) {
    add("Optimism bias", "none")
  } else {
    pct("Optimism bias", a$optimism_bias)
    if (!is.null(a$ob_mitigation) && a$ob_mitigation > 0) {
      pct("Optimism bias before mitigation", a$optimism_bias_unmitigated)
      pct("Mitigation", a$ob_mitigation)
    }
  }
  if (!isTRUE(a$metb_applied)) {
    add("METB", "none")
  } else if (is.null(a$metb_rate)) {
    add("METB", "applied to costs")
  } else {
    pct("METB", a$metb_rate)
  }
  if (!is.null(a$carbon_scenario)) add("Carbon values", sprintf("DESNZ, %s", a$carbon_scenario))
  do.call(rbind, out)
}

# The cash flow table behind the Excel and Word exports
.report_cashflow <- function(a) {
  out <- data.frame(year = a$years)
  if (!is.null(a$costs)) out$costs <- a$costs
  if (!is.null(a$benefits)) out$benefits <- a$benefits
  out$cashflow <- a$cashflow
  out$discount_factor <- gb_discount_factor(a$years, schedule = a$schedule,
                                            vintage = a$vintage %||% "2026-10")
  out$pv <- a$pv
  out
}

.check_out_file <- function(file, ext) {
  if (!is.character(file) || length(file) != 1L || is.na(file) ||
      !grepl(paste0("\\.", ext, "$"), file)) {
    cli::cli_abort("{.arg file} must end in {.val {paste0('.', ext)}}.")
  }
  if (!dir.exists(dirname(file))) {
    cli::cli_abort("The folder {.path {dirname(file)}} does not exist.")
  }
}

#' Render an appraisal as a LaTeX table
#'
#' One row for each summary figure: NPV (with and without distributional
#' weights when they were used), PV of costs and benefits, BCR, schedule,
#' horizon, price year, vintage, optimism bias and any METB.
#'
#' @param appraisal A `gb_appraisal` object.
#' @param caption Optional table caption. Written as given, so escape
#'   characters that are special in LaTeX, such as `&` and `%`.
#' @param label Optional LaTeX label for cross-referencing.
#'
#' @return A character scalar containing a LaTeX `tabular`
#'   environment. Wrap in `\\begin{table}...\\end{table}` for a
#'   floating table.
#'
#' @family reporting
#' @seealso [gb_to_excel()].
#'
#' @export
#' @examples
#' app <- gb_appraise(c(100, 0, 0, 0, 0), c(0, 30, 30, 30, 30))
#' cat(gb_to_latex(app, caption = "Worked example"))
gb_to_latex <- function(appraisal, caption = NULL, label = NULL) {
  if (!inherits(appraisal, "gb_appraisal")) {
    cli::cli_abort("{.arg appraisal} must be a {.cls gb_appraisal}.")
  }

  tbl <- .report_rows(appraisal)
  rows <- sprintf("%s & %s \\\\", tbl$metric, gsub("%", "\\\\%", tbl$text))

  body <- paste(rows, collapse = "\n")
  preamble <- "\\begin{tabular}{ll}\n\\hline\nMetric & Value \\\\\n\\hline\n"
  closing <- "\n\\hline\n\\end{tabular}"

  out <- paste0(preamble, body, closing)
  if (!is.null(caption) || !is.null(label)) {
    cap <- if (!is.null(caption)) sprintf("\\caption{%s}\n", caption) else ""
    lab <- if (!is.null(label)) sprintf("\\label{%s}\n", label) else ""
    out <- sprintf("\\begin{table}[h]\n\\centering\n%s\n%s%s\\end{table}",
                   out, cap, lab)
  }
  out
}

#' Export an appraisal to Excel
#'
#' Writes a workbook with three sheets. `Summary` has one row for each figure,
#' with the number itself in `value`, its unit, and the text as printed.
#' `Cashflow` has the costs and benefits (after any uplift), net cash flow,
#' discount factor and present value of each year. `Provenance` is
#' [gb_data_versions()].
#'
#' @param appraisal A `gb_appraisal` object.
#' @param file Output file path (must end in `.xlsx`). The folder must exist.
#'   A file already there is replaced.
#'
#' @return Invisibly, the file path.
#'
#' @details
#' Requires the `openxlsx` package (in Suggests). Install with
#' `install.packages("openxlsx")` if not present.
#'
#' @family reporting
#' @seealso [gb_to_latex()], [gb_to_word()].
#'
#' @export
#' @examples
#' \donttest{
#' if (requireNamespace("openxlsx", quietly = TRUE)) {
#'   app <- gb_appraise(c(100, 0, 0, 0, 0), c(0, 30, 30, 30, 30))
#'   tmp <- tempfile(fileext = ".xlsx")
#'   gb_to_excel(app, tmp)
#' }
#' }
gb_to_excel <- function(appraisal, file) {
  if (!requireNamespace("openxlsx", quietly = TRUE)) {
    cli::cli_abort(
      "Package {.pkg openxlsx} is required for {.fn gb_to_excel}. Install with {.code install.packages('openxlsx')}."
    )
  }
  if (!inherits(appraisal, "gb_appraisal")) {
    cli::cli_abort("{.arg appraisal} must be a {.cls gb_appraisal}.")
  }
  .check_out_file(file, "xlsx")

  summary_df <- .report_rows(appraisal)
  names(summary_df)[names(summary_df) == "text"] <- "as_printed"
  cashflow_df <- .report_cashflow(appraisal)
  provenance <- gb_data_versions()

  wb <- openxlsx::createWorkbook()
  openxlsx::addWorksheet(wb, "Summary")
  openxlsx::addWorksheet(wb, "Cashflow")
  openxlsx::addWorksheet(wb, "Provenance")
  openxlsx::writeData(wb, "Summary", summary_df)
  openxlsx::setColWidths(wb, "Summary", cols = seq_along(summary_df), widths = "auto")
  openxlsx::writeData(wb, "Cashflow", cashflow_df)
  openxlsx::writeData(wb, "Provenance", provenance)
  openxlsx::saveWorkbook(wb, file, overwrite = TRUE)

  invisible(file)
}

#' Export an appraisal to Word
#'
#' Writes a Word document with a table of the summary figures and a table of
#' the cash flows by year.
#'
#' @param appraisal A `gb_appraisal` object.
#' @param file Output file path (must end in `.docx`). The folder must exist.
#'   A file already there is replaced.
#'
#' @return Invisibly, the file path.
#'
#' @details
#' Requires the `officer` and `flextable` packages (both in Suggests).
#'
#' @family reporting
#' @seealso [gb_to_latex()], [gb_to_excel()].
#'
#' @export
#' @examples
#' \donttest{
#' if (requireNamespace("officer", quietly = TRUE) &&
#'     requireNamespace("flextable", quietly = TRUE)) {
#'   app <- gb_appraise(c(100, 0, 0, 0, 0), c(0, 30, 30, 30, 30))
#'   tmp <- tempfile(fileext = ".docx")
#'   gb_to_word(app, tmp)
#' }
#' }
gb_to_word <- function(appraisal, file) {
  if (!requireNamespace("officer", quietly = TRUE) ||
      !requireNamespace("flextable", quietly = TRUE)) {
    cli::cli_abort(
      "Packages {.pkg officer} and {.pkg flextable} are required for {.fn gb_to_word}."
    )
  }
  if (!inherits(appraisal, "gb_appraisal")) {
    cli::cli_abort("{.arg appraisal} must be a {.cls gb_appraisal}.")
  }
  .check_out_file(file, "docx")

  rows <- .report_rows(appraisal)
  summary_df <- data.frame(Metric = rows$metric, Value = rows$text, stringsAsFactors = FALSE)

  doc <- officer::read_docx()
  doc <- officer::body_add_par(doc, "Green Book Appraisal", style = "heading 1")
  doc <- flextable::body_add_flextable(doc, flextable::autofit(flextable::flextable(summary_df)))
  doc <- officer::body_add_par(doc, "")
  doc <- officer::body_add_par(doc, "Cashflow", style = "heading 2")
  cashflow_df <- .report_cashflow(appraisal)
  cashflow_df$discount_factor <- round(cashflow_df$discount_factor, 4)
  cashflow_df$year <- as.character(cashflow_df$year)
  labels <- c(year = "Year", costs = "Costs", benefits = "Benefits", cashflow = "Net",
              discount_factor = "Discount factor", pv = "PV")
  names(cashflow_df) <- labels[names(cashflow_df)]
  money <- setdiff(names(cashflow_df), c("Year", "Discount factor"))
  digits <- if (max(abs(unlist(cashflow_df[money]))) >= 1e4) 0 else 2
  table <- flextable::flextable(cashflow_df)
  table <- flextable::colformat_double(table, j = money, digits = digits)
  table <- flextable::colformat_double(table, j = "Discount factor", digits = 4)
  doc <- flextable::body_add_flextable(doc, flextable::autofit(table))
  print(doc, target = file)

  invisible(file)
}
