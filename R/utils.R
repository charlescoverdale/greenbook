# Internal helpers (not exported)

`%||%` <- function(a, b) if (is.null(a)) b else a

# Time horizon in years. The Green Book counts it as additional to year 0 (paragraph 6.11)
.horizon <- function(x) as.integer(max(x$years))
.years_text <- function(n) sprintf("%d %s", n, if (n == 1L) "year" else "years")

# Compare what a set of appraisals was measured in. Their values can be added or
# ranked only when these agree.
.basis_differences <- function(apps) {
  price <- lapply(apps, function(a) a$base_year)
  vintage <- vapply(apps, function(a) {
    v <- a$vintage %||% "2026-10"
    tryCatch(.stpr_vintage(v), error = function(e) as.character(v)[1])
  }, character(1))
  differ <- function(x) length(unique(x)) > 1L
  c(
    "price year" = differ(unlist(price)),
    "discounting vintage" = differ(vintage),
    "discount schedule" = differ(vapply(apps, function(a) a$schedule %||% "standard", character(1))),
    "distributional weights" = differ(vapply(apps, function(a) as.numeric(a$eta %||% 0), numeric(1))),
    "marginal excess tax burden" = differ(vapply(apps, function(a) as.numeric(a$metb_rate %||% 0), numeric(1))),
    "price year stated" = any(lengths(price) == 0L) && any(lengths(price) > 0L)
  )
}

# Warn when appraisals being compared were not measured on the same basis
.warn_basis <- function(apps, what) {
  d <- .basis_differences(apps)
  bad <- setdiff(names(d)[d], "price year stated")
  if (length(bad) > 0L) {
    cli::cli_warn(c(
      "These {what} differ in {bad}, so their NPVs cannot be compared.",
      "i" = "Appraise them again on one basis first."
    ))
  } else if (d[["price year stated"]]) {
    cli::cli_warn("Some of these {what} have no {.arg base_year}, so greenbook cannot tell whether their prices match.")
  }
  invisible(d)
}

# Label only the unnamed elements of a list
.fill_names <- function(x, prefix) {
  nm <- names(x) %||% rep("", length(x))
  blank <- is.na(nm) | !nzchar(nm)
  nm[blank] <- paste0(prefix, seq_along(x))[blank]
  nm
}

# Path to bundled CSV in inst/extdata
.gb_extdata <- function(file) {
  path <- system.file("extdata", file, package = "greenbook")
  if (!nzchar(path)) {
    cli::cli_abort("Bundled data file {.val {file}} not found in greenbook extdata.")
  }
  path
}

# Lazy readers for bundled tables
.read_stpr <- function() {
  utils::read.csv(.gb_extdata("stpr_schedule.csv"))
}

.read_deflator <- function() {
  utils::read.csv(.gb_extdata("gdp_deflator.csv"))
}

.read_data_versions <- function() {
  utils::read.csv(.gb_extdata("data_versions.csv"))
}

.read_optimism_bias <- function() {
  utils::read.csv(.gb_extdata("optimism_bias.csv"), stringsAsFactors = FALSE)
}

.read_wellby <- function() {
  utils::read.csv(.gb_extdata("wellby.csv"), stringsAsFactors = FALSE)
}

.read_vpf <- function() {
  utils::read.csv(.gb_extdata("vpf.csv"), stringsAsFactors = FALSE)
}

.read_qaly <- function() {
  utils::read.csv(.gb_extdata("qaly.csv"), stringsAsFactors = FALSE)
}

.read_carbon <- function() {
  utils::read.csv(.gb_extdata("carbon_values.csv"), stringsAsFactors = FALSE)
}

# A price base year: one whole number, or NULL
validate_base_year <- function(base_year) {
  if (is.null(base_year)) return(invisible(NULL))
  validate_numeric(base_year, "base_year")
  if (length(base_year) != 1L) cli::cli_abort("{.arg base_year} must be a single year.")
  validate_year(base_year, "base_year", min_year = 0L)
}

# Validate numeric vector input
validate_numeric <- function(x, arg = "x", allow_na = FALSE, require_positive = FALSE) {
  if (!is.numeric(x)) {
    cli::cli_abort("{.arg {arg}} must be a numeric vector.")
  }
  if (!allow_na && anyNA(x)) {
    cli::cli_abort("{.arg {arg}} contains {.val NA} values.")
  }
  if (require_positive && any(x <= 0, na.rm = TRUE)) {
    cli::cli_abort("{.arg {arg}} must be strictly positive.")
  }
  invisible(x)
}

# Validate year vector
validate_year <- function(years, arg = "years", min_year = 0L, max_year = NULL) {
  validate_numeric(years, arg = arg)
  if (any(years < min_year)) {
    cli::cli_abort("{.arg {arg}} must be >= {min_year}.")
  }
  if (!is.null(max_year) && any(years > max_year)) {
    cli::cli_abort("{.arg {arg}} must be <= {max_year}.")
  }
  if (any(years != as.integer(years))) {
    cli::cli_abort("{.arg {arg}} must be integer-valued.")
  }
  invisible(years)
}

# GBP formatter for print methods. Charles's house style: "GBP 45m" / "GBP 250k".
.format_gbp <- function(x, digits = 1) {
  if (length(x) != 1L || !is.finite(x)) return(format(x))
  # Compare the rounded figure, so 999,999.90 is "GBP 1.00m" not "GBP 1000.0k"
  if (round(abs(x) / 1e6, 2) >= 1000) return(sprintf("GBP %.2fbn", x / 1e9))
  if (round(abs(x) / 1e3, 1) >= 1000) return(sprintf("GBP %.2fm", x / 1e6))
  if (round(abs(x), digits) >= 1000) return(sprintf("GBP %.1fk", x / 1e3))
  sprintf(paste0("GBP %.", digits, "f"), x)
}
