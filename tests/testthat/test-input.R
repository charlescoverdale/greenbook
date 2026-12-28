# Messy input stops at once, with a message that names the argument

expect_stop <- function(object, ...) expect_error(object, ..., class = "rlang_error")
app <- gb_appraise(c(100, 0), c(0, 150))

test_that("numbers must be numbers, complete, finite and not empty", {
  first <- list(
    years = gb_stpr, years = gb_discount_factor, values = gb_discount, cashflow = gb_npv,
    year = gb_carbon_value, income = gb_dist_weight, qalys = gb_qaly, values = gb_health_uplift,
    values = function(x) gb_metb(x, 0.2), values = function(x) gb_apply_ob(x, 0.2),
    values = function(x) gb_rebase(x, 2020, 2026), nominal_values = function(x) gb_real(x, 2020, 2026),
    persons = function(x) gb_wellby(1, x), npv = function(x) gb_eanc(x, 5),
    emissions = function(x) gb_carbon_npv(x, 2030), costs = function(x) gb_appraise(x, 1),
    benefits = function(x) gb_appraise(1, x), units_delivered = function(x) gb_cost_per_unit(app, x),
    recipient_income = function(x) gb_dist_weighted_npv(1, x)
  )
  for (i in seq_along(first)) {
    arg <- names(first)[i]
    for (bad in list("5", NULL, NA_real_, numeric(0), Inf, as.Date("2026-01-01"))) {
      expect_stop(first[[i]](bad), paste0("`", arg, "`"))
    }
  }
})

test_that("a single number must be a single number", {
  for (bad in list(1:2, "a", NULL, NA_real_)) {
    expect_stop(gb_deflator(bad, 2026), "`from`")
    expect_stop(gb_deflator(2020, bad), "`to`")
    expect_stop(gb_vpf(bad), "`year`")
    expect_stop(gb_dist_weight(1:3, eta = bad), "`eta`")
    expect_stop(gb_metb(1, bad), "`rate`")
    expect_stop(gb_apply_ob(1, bad), "`ob_pct`")
  }
})

test_that("price years must be calendar years the deflator covers", {
  for (bad in list("abc", NA_real_, c(2024, 2025), 2024.5, 24)) {
    expect_stop(gb_npv(1:3, base_year = bad), "`base_year`")
    expect_stop(gb_appraise(1:3, 1:3, base_year = bad), "`base_year`")
    expect_stop(gb_qaly(1, base_year = bad), "`base_year`")
    expect_stop(gb_wellby(1, 1, base_year = bad), "`base_year`")
    expect_stop(gb_carbon_value(2030, base_year = bad), "`base_year`")
  }
  expect_stop(gb_vpf(2050), "`year` must be between 1990 and 2031")
  expect_stop(gb_deflator(1989, 2026), "`from` must be between 1990 and 2031")
  expect_stop(gb_carbon_npv(1:2, 2019:2020), "`years` must be between 2020 and 2050")
})

test_that("calendar years are not taken for years of an appraisal", {
  for (vintage in c("2003", "2026-10")) {
    expect_stop(gb_npv(1:3, years = 2024:2026, vintage = vintage), "calendar years")
    expect_stop(gb_appraise(1:3, 1:3, years = 2024:2026, vintage = vintage), "calendar years")
  }
  expect_stop(gb_health_uplift(1:3, years = 2024:2026), "calendar years")
  expect_stop(gb_wellby(1, 1, years = 2025), "not a calendar year")
  expect_stop(gb_stpr(-1), "0 or more")
  expect_stop(gb_stpr(1.5), "whole years")
})

test_that("names must be spelled in full, and NULL is not the first of them", {
  expect_stop(gb_carbon_value(2030, scenario = NULL), "\"low\", \"central\", and \"high\"")
  expect_stop(gb_wellby(1, 1, scenario = NULL), "`scenario`")
  expect_stop(gb_optimism_bias(NULL), "`category`")
  expect_stop(gb_optimism_bias("non_standard_b"), "`category`")
  expect_stop(gb_optimism_bias("outsourcing", bound = NA), "`bound`")
  expect_stop(gb_stpr(5, "heath"), "It was \"heath\"")
  expect_stop(gb_stpr(5, vintage = 2003), "It was a number")
  expect_stop(gb_vpf(series = "wtp"), "`series`")
  expect_stop(gb_qaly(1, scenario = c("dhsc", "nice_lower")), "`scenario`")
  expect_stop(gb_carbon_npv(1, 2030, sign = "c"), "`sign`")
  expect_stop(gb_appraise(1, 1, ob = "school"), "`ob`")
  expect_stop(gb_compare(app, app, by = "irr"), "`by`")
  expect_stop(gb_dist_weight(1:3, reference = "mean"), "`reference`")
})

test_that("lengths must match", {
  expect_stop(gb_discount(1:3, years = 0:1), "same length, not 3 and 2")
  expect_stop(gb_npv(1:3, years = 0:1), "same length")
  expect_stop(gb_appraise(1:3, 1:2), "`costs` and `benefits`")
  expect_stop(gb_appraise(1:3, 1:3, other_costs = 1:2), "`other_costs`")
  expect_stop(gb_real(1:3, 2020:2021, 2026), "same length")
  expect_stop(gb_carbon_npv(1:3, 2030), "same length")
  expect_stop(gb_wellby(1:2, 1:3), "same length")
})

test_that("percentages typed as whole numbers stop", {
  expect_stop(gb_apply_ob(100, 24), "0.51 for 51 percent")
  expect_stop(gb_appraise(1, 1, ob = 51), "0.51 for 51 percent")
  expect_stop(gb_appraise(1, 1, ob = 0.5, ob_mitigation = 50), "0.5 for half")
  expect_stop(gb_health_uplift(1:3, rate = 2), "0.02 for 2 percent")
  expect_stop(gb_metb(1, 20), "0.2 for 20 percent")
})

test_that("figures the official tables do not have stop", {
  expect_stop(gb_optimism_bias("outsourcing"), "running costs only")
  expect_stop(gb_optimism_bias("standard_buildings", "opex"), "Only outsourcing")
  expect_stop(gb_appraise(1, 1, ob = "standard_buildings", ob_dimension = "duration"), "lengthens")
  expect_stop(gb_metb(100), "sets no marginal excess tax burden")
  expect_stop(gb_appraise(1, 1, metb = TRUE), "`metb_rate`")
})

test_that("impossible values stop, and doubtful ones warn", {
  expect_stop(gb_wellby(11, 1), "0 to 10 scale")
  expect_stop(gb_wellby(1, -5), "negative")
  expect_stop(gb_dist_weight(0), "more than zero")
  expect_stop(gb_dist_weight(1:3, eta = -1), "negative")
  expect_stop(gb_cost_per_unit(app, 0), "more than zero")
  expect_stop(gb_appraise(1, 1, ob = -0.1), "cannot be negative")
  expect_stop(gb_appraise(1, 1, metb = "yes"), "`metb`")
  expect_warning(gb_appraise(c(-100, 0), c(0, 150)), "count as benefits")
  expect_warning(gb_appraise(1, 1, ob_mitigation = 0.5), "ignored")
  expect_warning(gb_appraise(1, 1, metb_rate = 0.2), "ignored")
})

test_that("functions that take an appraisal say so", {
  expect_stop(gb_cost_per_unit(5, 1), "gb_appraise")
  expect_stop(gb_validate(NULL), "gb_appraise")
  expect_stop(gb_economic_case(5), "gb_appraise")
  expect_stop(gb_economic_case(app, recommendation = 1), "`recommendation`")
  expect_stop(gb_economic_case(app, non_monetised_impacts = "Noise"), "data frame")
  expect_stop(gb_compare(app), "at least two")
  expect_stop(gb_compare(list(app, app)), "do.call")
  expect_stop(gb_compare(a = app, a = app), "its own name")
})
