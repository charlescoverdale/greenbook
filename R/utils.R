# Internal helpers (not exported)

`%||%` <- function(a, b) if (is.null(a)) b else a

# Years from first to last, whatever order the rows are in or how many are left out
.horizon <- function(x) as.integer(max(x$years) - min(x$years) + 1)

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
