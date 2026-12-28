# Internal helpers (not exported)

`%||%` <- function(a, b) if (is.null(a)) b else a

# ---- Checks on what the user passed -----------------------------------------
# Each stops with a message that names the argument and says what it allows.

# Numbers: at least one, none missing, none infinite
.check_numbers <- function(x, arg, one = FALSE, call = parent.frame()) {
  if (!is.numeric(x)) {
    cli::cli_abort("{.arg {arg}} must be {if (one) 'a number' else 'numbers'}, not {.obj_type_friendly {x}}.", call = call)
  }
  if (length(x) == 0L) cli::cli_abort("{.arg {arg}} is empty.", call = call)
  if (one && length(x) != 1L) {
    cli::cli_abort("{.arg {arg}} must be a single number, not {length(x)} of them.", call = call)
  }
  if (anyNA(x)) cli::cli_abort("{.arg {arg}} has missing values.", call = call)
  if (any(is.infinite(x))) cli::cli_abort("{.arg {arg}} must be finite.", call = call)
  invisible(x)
}

.check_between <- function(x, arg, min, max, hint = NULL, call = parent.frame()) {
  .check_numbers(x, arg, one = TRUE, call = call)
  if (x < min || x > max) {
    cli::cli_abort(c("{.arg {arg}} must be between {min} and {max}, not {x}.", "i" = hint), call = call)
  }
  invisible(x)
}

# Whole numbers of years
.check_years <- function(x, arg, one = FALSE, min = -Inf, call = parent.frame()) {
  .check_numbers(x, arg, one = one, call = call)
  if (any(x != round(x))) cli::cli_abort("{.arg {arg}} must be whole years.", call = call)
  if (any(x < min)) cli::cli_abort("{.arg {arg}} must be {min} or more.", call = call)
  invisible(x)
}

# Years counted from the start of an appraisal
.check_count <- function(x, arg = "years", call = parent.frame()) {
  .check_years(x, arg, min = 0, call = call)
  if (any(x >= 1900)) {
    cli::cli_abort(c(
      "{.arg {arg}} must count from the start of the appraisal (0, 1, 2, ...), not calendar years.",
      "i" = "Subtract the first year, for example {.code years - min(years)}."
    ), call = call)
  }
  invisible(x)
}

.check_price_year <- function(x, arg = "base_year", call = parent.frame()) {
  if (is.null(x)) return(invisible(NULL))
  .check_years(x, arg, one = TRUE, call = call)
  if (x < 1900 || x > 2100) {
    cli::cli_abort("{.arg {arg}} must be a calendar year such as 2026, not {x}.", call = call)
  }
  invisible(x)
}

.check_same_length <- function(x, y, arg_x, arg_y, call = parent.frame()) {
  if (length(x) != length(y)) {
    cli::cli_abort("{.arg {arg_x}} and {.arg {arg_y}} must have the same length, not {length(x)} and {length(y)}.", call = call)
  }
}

# One of a set of names. match.arg() would read NULL as the first name and
# accept part of a name.
.choose <- function(x, choices, arg, call = parent.frame()) {
  if (!is.character(x) || length(x) != 1L || !x %in% choices) {
    given <- if (is.character(x) && length(x) == 1L) "{.val {x}}" else "{.obj_type_friendly {x}}"
    cli::cli_abort(c("{.arg {arg}} must be one of {.val {choices}}.", "x" = paste0("It was ", given, ".")),
                   call = call)
  }
  x
}

.check_flag <- function(x, arg, call = parent.frame()) {
  if (!isTRUE(x) && !isFALSE(x)) {
    cli::cli_abort("{.arg {arg}} must be {.code TRUE} or {.code FALSE}.", call = call)
  }
  invisible(x)
}

.check_appraisal <- function(x, arg = "appraisal", call = parent.frame()) {
  if (!inherits(x, "gb_appraisal")) {
    cli::cli_abort("{.arg {arg}} must be an appraisal, from {.fn gb_appraise} or {.fn gb_npv}, not {.obj_type_friendly {x}}.", call = call)
  }
  invisible(x)
}

# ---- Bundled tables ----------------------------------------------------------

.read_table <- function(name) {
  utils::read.csv(system.file("extdata", paste0(name, ".csv"), package = "greenbook", mustWork = TRUE),
                  stringsAsFactors = FALSE)
}

# GDP deflator index for calendar years. `arg` is the argument the years came from.
.deflator_index <- function(years, arg, call = parent.frame()) {
  tbl <- .read_table("gdp_deflator")
  found <- match(years, tbl$year)
  if (anyNA(found)) {
    cli::cli_abort(
      "{.arg {arg}} must be between {min(tbl$year)} and {max(tbl$year)}, the years the bundled GDP deflator covers.",
      call = call
    )
  }
  tbl$value[found]
}

# A published value in the prices of the year the user asked for
.in_prices_of <- function(value, published, to, arg = "base_year", call = parent.frame()) {
  .check_price_year(to, arg, call = call)
  if (is.null(to) || to == published) return(value)
  value * (.deflator_index(to, arg, call = call) / .deflator_index(published, arg, call = call))
}

# ---- Printing ----------------------------------------------------------------

# Time horizon in years. The Green Book counts it as additional to year 0 (paragraph 6.11)
.horizon <- function(x) as.integer(max(x$years))
.years_text <- function(n) sprintf("%d %s", n, if (n == 1L) "year" else "years")

# House style for money: "GBP 45.0m"
.format_gbp <- function(x, digits = 1) {
  if (length(x) != 1L || !is.finite(x)) return(format(x))
  # Compare the rounded figure, so 999,999.90 is "GBP 1.00m" not "GBP 1000.0k"
  if (round(abs(x) / 1e6, 2) >= 1000) return(sprintf("GBP %.2fbn", x / 1e9))
  if (round(abs(x) / 1e3, 1) >= 1000) return(sprintf("GBP %.2fm", x / 1e6))
  if (round(abs(x), digits) >= 1000) return(sprintf("GBP %.1fk", x / 1e3))
  sprintf(paste0("GBP %.", digits, "f"), x)
}
