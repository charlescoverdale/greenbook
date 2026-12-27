# Faults found on the second reading, December 2026, and HM Treasury's own
# worked examples.

quiet_ob <- function(expr) suppressMessages(expr)

test_that("the uplift is for capital costs when running costs are given apart", {
  capital <- c(100, rep(0, 60)); running <- c(0, rep(10, 60)); benefits <- c(0, rep(17, 60))
  factor <- 1 / cumprod(c(1, rep(1.03, 30), rep(1.025, 30)))
  app <- gb_appraise(capital, benefits, ob = "non_standard_buildings", other_costs = running)
  costs <- capital * 1.51 + running
  expect_equal(app$pv_costs, sum(costs * factor))
  expect_equal(app$npv, sum((benefits - costs) * factor))
  expect_equal(round(app$npv, 2), 46.56)
  expect_equal(round(app$bcr, 3), 1.107)
  expect_equal(app$costs, costs)
  # All costs in one stream: the uplift still applies to everything given
  all_in <- quiet_ob(gb_appraise(capital + running, benefits, ob = "non_standard_buildings"))
  expect_equal(round(all_in$npv, 2), -97.38)
  # The same by hand
  by_hand <- gb_appraise(gb_apply_ob(capital, 0.51) + running, benefits)
  expect_equal(by_hand$npv, app$npv)

  sweep <- gb_sensitivity_ob(capital, benefits, ob = "non_standard_buildings", other_costs = running)
  expect_equal(sweep$npv[1], app$npv)
  expect_equal(sweep$npv[5], sum((benefits - capital - running) * factor))
  expect_equal(gb_appraise(capital, benefits, ob = 0.51, other_costs = 0)$npv,
               gb_appraise(capital, benefits, ob = 0.51)$npv)
  # METB, where a framework sets one, is on all of the costs
  expect_equal(gb_appraise(capital, benefits, ob = 0.51, other_costs = running, metb = TRUE,
                           metb_rate = 0.2)$costs, 1.2 * costs)
  expect_error(gb_appraise(capital, benefits, ob = 0.51, other_costs = 1:3), "same length")
})

test_that("using a published percentage on every cost says so, once a session", {
  id <- "greenbook_ob_scope"
  rlang::reset_message_verbosity(id)
  on.exit(rlang::reset_message_verbosity(id))
  run <- function(...) gb_appraise(c(100, 0), c(0, 200), ob = "standard_buildings", ...)
  expect_no_message(run(other_costs = 0))
  expect_no_message(gb_appraise(c(100, 0), c(0, 200), ob = 0.24))
  expect_message(app <- run(), "capital costs")
  expect_no_message(run())
  notes <- vapply(gb_validate(app)$info, `[[`, character(1), "check")
  expect_true("ob_scope" %in% notes)
  expect_false("ob_scope" %in% vapply(gb_validate(run(other_costs = 0))$info, `[[`, character(1), "check"))
})

test_that("works duration percentages cannot raise costs", {
  expect_error(gb_appraise(c(100, 0), c(0, 150), ob = "equipment_development",
                           ob_dimension = "duration"), "lengthens the programme")
  expect_error(gb_sensitivity_ob(c(100, 0), c(0, 150), ob = "standard_buildings",
                                 ob_dimension = "duration"), "lengthens the programme")
  expect_equal(gb_appraise(c(100, 0), c(0, 200), ob = "outsourcing", ob_dimension = "opex",
                           other_costs = 0)$costs, c(141, 0))
})

test_that("percentages typed as whole numbers stop", {
  expect_error(gb_apply_ob(100, 24), "0.51 for 51 percent")
  expect_error(gb_appraise(c(100, 0), c(0, 200), ob = 51), "0.51 for 51 percent")
  expect_error(gb_appraise(c(100, 0), c(0, 200), ob = -0.1), "cannot be negative")
  expect_error(gb_health_uplift(1:3, rate = 2), "0.02 for 2 percent")
  expect_error(gb_health_uplift(1:3, rate = -0.02), "between 0 and 1")
  expect_equal(gb_apply_ob(100, 2), 300)       # equipment and development, 200 percent
  expect_equal(gb_apply_ob(100, -0.1), 90)     # benefits can be lowered
})

test_that("calendar years stop in every function that counts from year 0", {
  expect_error(gb_health_uplift(1:3, years = 2025:2027), "calendar years")
  expect_error(gb_wellby(1, 1, years = 2025), "not a calendar year")
})

test_that("ignored arguments are reported", {
  expect_warning(gb_appraise(c(100, 0), c(0, 200), ob_mitigation = 0.5), "ignored")
  expect_warning(gb_appraise(c(100, 0), c(0, 200), metb_rate = 0.2), "ignored")
})

test_that("impossible wellbeing inputs stop", {
  expect_error(gb_wellby(11, 1), "0 to 10 scale")
  expect_error(gb_wellby(1, -5), "negative")
  expect_error(gb_wellby(1:2, 1:3), "same length")
  expect_equal(gb_wellby(1:2, 10), c(130000, 260000))
})

make <- function(...) gb_appraise(c(100, 0), c(0, 150), ...)

test_that("projects in different prices or vintages are not added together", {
  expect_error(gb_place_based(a = make(base_year = 2015), b = make(base_year = 2025)),
               "2015 and 2025")
  expect_error(gb_place_based(a = make(vintage = "2003"), b = make()), "different editions")
  # Names for the same vintage
  expect_no_warning(gb_place_based(a = make(vintage = "2003"), b = make(vintage = "2022")))
  expect_warning(gb_place_based(a = make(base_year = 2025), b = make()), "no `base_year`")
  expect_warning(gb_place_based(a = make(vintage = "2003"),
                                b = make(vintage = "2003", schedule = "health")), "discount schedule")
  expect_no_warning(same <- gb_place_based(a = make(base_year = 2025), b = make(base_year = 2025)))
  expect_equal(same$aggregate_npv, 2 * (150 / 1.03 - 100))
})

test_that("options and stages on different bases are flagged", {
  expect_warning(gb_compare(a = make(base_year = 2015), b = make(base_year = 2025)), "price year")
  expect_warning(gb_compare(a = make(), b = make(vintage = "2003")), "discounting vintage")
  expect_warning(gb_progression(make(vintage = "2003"), make()), "discounting vintage")
  expect_warning(gb_progression(make(base_year = 2025), make()), "no `base_year`")
  weighted <- gb_dist_weighted_npv(c(-100, 150), c(15000, 15000), reference = 30000)
  expect_warning(gb_compare(a = make(), b = weighted), "distributional weights")
  expect_no_warning(gb_compare(a = make(), b = make()))
  expect_no_warning(gb_progression(make()))
})

test_that("the comparison is sorted as asked and does not name a preferred option", {
  small <- gb_appraise(c(10, 0), c(0, 30)); large <- gb_appraise(c(100, 0), c(0, 180))
  by_bcr <- gb_compare(large = large, small = small, by = "bcr")
  by_npv <- gb_compare(small = small, large = large)
  text <- function(x) c(capture.output(print(x)), cli::cli_fmt(print(x)))
  first <- function(x) which(grepl("^ *(small|large) ", x))
  o <- capture.output(suppressMessages(print(by_bcr)))
  expect_match(o[first(o)][1], "small")
  o <- capture.output(suppressMessages(print(by_npv)))
  expect_match(o[first(o)][1], "large")
  expect_equal(by_bcr$summary_table$option, c("large", "small"))
  expect_no_match(paste(cli::cli_fmt(print(by_npv)), collapse = " "), "Preferred")
  expect_output(summary(by_npv), "Highest NPV: large")
})

weighted <- function() gb_dist_weighted_npv(rep(30, 5), rep(15000, 5),
                                            income_data = seq(10000, 100000, length.out = 10))

test_that("a weighted NPV is labelled and shown with the unweighted one", {
  w <- weighted()
  plain <- 30 * sum(1.03^-(0:4))
  expect_equal(w$unweighted_npv, plain)
  expect_equal(w$npv, plain * (55000 / 15000)^1.25)
  shown <- paste(cli::cli_fmt(print(w)), collapse = " ")
  expect_match(shown, "distributionally weighted")
  expect_match(shown, "unweighted: \"GBP 141.5\"")
  expect_output(summary(w), "NPV unweighted: GBP 141.5")
  expect_match(paste(cli::cli_fmt(print(gb_headline(w))), collapse = " "), "unweighted")
  tex <- gb_to_latex(w)
  expect_match(tex, "NPV, distributionally weighted & GBP 718.0", fixed = TRUE)
  expect_match(tex, "NPV, unweighted & GBP 141.5", fixed = TRUE)
})

test_that("weights with an older vintage need the older elasticity", {
  expect_warning(gb_dist_weighted_npv(1:2, c(1, 2) * 1e4, vintage = "2003"), "used 1.3")
  expect_no_warning(gb_dist_weighted_npv(1:2, c(1, 2) * 1e4, vintage = "2022", eta = 1.3))
  expect_error(gb_dist_weight(1:3, eta = -1), "negative")
})

test_that("a 60-year appraisal is reported as 60 years", {
  app <- gb_appraise(c(100, rep(0, 60)), c(0, rep(5, 60)))
  expect_equal(gb_headline(app)$horizon, 60L)
  expect_match(gb_to_latex(app), "60 years")
  expect_match(format(app), "60 years")
})

test_that("base_year must be one year", {
  for (bad in list("abc", NA_real_, c(2024, 2025), 2024.5)) {
    expect_error(gb_npv(1:3, base_year = bad))
    expect_error(gb_appraise(1:3, 1:3, base_year = bad))
  }
  expect_error(gb_npv(numeric(0)), "empty")
  expect_error(gb_appraise(numeric(0), numeric(0)), "empty")
})

test_that("the Excel workbook holds numbers, with nothing left out", {
  skip_if_not_installed("openxlsx")
  app <- gb_appraise(c(1e6, 0, 0), c(0, 8e5, 9e5), ob = 0.51, ob_mitigation = 0.5, metb = TRUE,
                     metb_rate = 0.2, base_year = 2026, other_costs = c(0, 1e4, 1e4))
  f <- tempfile(fileext = ".xlsx")
  on.exit(unlink(f))
  gb_to_excel(app, f)
  s <- openxlsx::read.xlsx(f, "Summary")
  expect_type(s$value, "double")
  v <- stats::setNames(s$value, s$metric)
  expect_equal(unname(v[c("NPV", "PV costs", "PV benefits", "BCR")]),
               c(app$npv, app$pv_costs, app$pv_benefits, app$bcr))
  expect_equal(unname(v[c("Optimism bias", "Optimism bias before mitigation", "Mitigation",
                          "METB", "Horizon", "Base year")]), c(25.5, 51, 50, 20, 2, 2026))
  cash <- openxlsx::read.xlsx(f, "Cashflow")
  expect_equal(cash$benefits - cash$costs, cash$cashflow)
  expect_equal(sum(cash$cashflow * cash$discount_factor), app$npv)
  expect_equal(sum(cash$pv), app$npv)
  expect_error(gb_to_excel(app, file.path(tempdir(), "no-such-folder", "a.xlsx")), "does not exist")
})

test_that("the LaTeX table compiles in principle: percent signs are escaped", {
  tex <- gb_to_latex(gb_appraise(c(100, 0), c(0, 200), ob = 0.51, ob_mitigation = 0.5))
  expect_match(tex, "Optimism bias & 25.5\\% \\\\", fixed = TRUE)
  expect_no_match(tex, "[^\\\\]%")
})

test_that("carbon after 2050 points to the official rule", {
  expect_error(gb_carbon_value(2051), "1.5 percent a year")
  err <- tryCatch(gb_carbon_value(2019), error = conditionMessage)
  expect_no_match(err, "1.5 percent")
})

test_that("a register with no risks has no loss, whatever type its columns are", {
  none <- data.frame(id = NA, description = NA, probability = NA, impact_gbp = NA)[0, ]
  app <- gb_appraise(c(100, 0), c(0, 150))
  expect_equal(gb_risk_register(none)$expected_value, 0)
  none$category <- character()
  expect_output(suppressMessages(print(gb_risk_register(none))), "0 rows")
  expect_equal(gb_risk_register(none, app)$risk_adjusted_npv, app$npv)
})

test_that("figures quoted in the help pages are right", {
  # gb_wellby(): thirty years of one WELLBY a year
  expect_equal(gb_wellby(1, 1, years = 30), 390000)
  expect_equal(round(sum(gb_discount(gb_wellby(rep(1, 30), 1), schedule = "health", vintage = "2003"))),
               316889)
  expect_equal(round(13000 * sum(1.015^-(0:29))), 316889)
  # gb_vpf(): the total is 7 percent higher; uprating adds about 60 percent over 60 years
  expect_equal(round(100 * (gb_vpf(series = "total") / gb_vpf() - 1)), 7)
  up <- sum(gb_discount(gb_health_uplift(rep(1, 61)))) / sum(gb_discount(rep(1, 61)))
  expect_equal(round(100 * (up - 1), -1), 60)
  # gb_health_uplift(): 10 QALYs a year for 30 years, now and under the 2003 health schedule
  ten <- gb_qaly(rep(10, 30))
  expect_equal(round(sum(gb_discount(gb_health_uplift(ten))) / 1e6, 1), 18.3)
  expect_equal(round(sum(gb_discount(ten, schedule = "health", vintage = "2003")) / 1e6, 1), 17.1)
  # gb_risk_register(): GBP 30m in year 30
  expect_equal(round(30 * gb_discount_factor(30), 1), 12.4)
  # gb_carbon_value(): stopping at 2050 loses half of 60 years from 2026
  y <- 2026:2086
  value <- c(gb_carbon_value(2026:2050), gb_carbon_value(2050) * 1.015^(2051:2086 - 2050))
  pv <- gb_discount(value)
  expect_equal(round(sum(pv[y <= 2050]) / sum(pv), 1), 0.5)
  # gb_qaly(): HM Treasury's financial-year deflator, October 2026 (2020-21 82.3141, 2025-26 100)
  expect_equal(round(70000 * 100 / 82.3141), 85040)
  expect_equal(round(gb_qaly(1, base_year = 2025)), 85158)
})

# ---- HM Treasury's worked examples -------------------------------------------

test_that("Green Book (2026) Table 8: GBP 1,000 a year for six years", {
  expect_equal(round(gb_discount(rep(1000, 6))), c(1000, 971, 943, 915, 888, 863))
})

test_that("HM Treasury's worked example, Option Willow, chapters 3 and 4", {
  # Green Book supplementary guidance: examples of appraisal calculations (June 2026).
  # It uses the discount rates in force before October 2026. GBP thousand.
  benefits <- c(0, 783, 783, 784, 785, 786)
  costs <- c(2000, 206, 209, 212, 216, 220)
  app <- gb_appraise(costs, benefits, vintage = "2003")
  expect_equal(round(gb_discount(benefits, vintage = "2003")), c(0, 757, 731, 707, 684, 662))
  expect_equal(round(gb_discount(costs, vintage = "2003")), c(2000, 199, 195, 191, 188, 185))
  expect_equal(round(app$pv_benefits), 3540)
  # Published as 2,959 from rows already rounded, and 2,958 in chapter 5; and 581 or 582
  expect_true(round(app$pv_costs) %in% 2958:2959)
  expect_true(round(app$npv) %in% 581:582)
  expect_equal(round(app$bcr, 2), 1.20)
  # Chapter 6: the initial investment that brings the NPV to zero
  switching <- app$pv_benefits - sum(gb_discount(costs, vintage = "2003")[-1])
  expect_true(round(switching) %in% 2581:2582)
})

test_that("HM Treasury's worked example, Option Spruce, chapters 7 and 8", {
  upper <- gb_optimism_bias("non_standard_civil_engineering")
  expect_equal(gb_apply_ob(100, upper), 166)
  # A GBP 30m risk is prevented, which leaves GBP 36m of the GBP 66m
  expect_equal(gb_apply_ob(100, upper, mitigation = 30 / 66) - 100, 36)
})

test_that("the 2003 guidance's hospital examples", {
  # Example 1: 5 + 3 + 23 * 0.4 + 6 + 1, "approximately 24 percent"
  managed <- (5 + 3 + 23 * 0.4 + 6 + 1) / 100
  ob <- gb_optimism_bias("non_standard_buildings")
  expect_equal(gb_apply_ob(100, ob), 151)
  expect_equal(round(gb_apply_ob(100, ob, mitigation = managed)), 139)
  # Example 2: 28 months, 39 percent, 23.8 percent managed
  months <- gb_optimism_bias("non_standard_buildings", "duration")
  expect_equal(round(gb_apply_ob(28, months), 1), 38.9)
  expect_equal(round(gb_apply_ob(28, months, mitigation = 0.238), 1), 36.3)
  # Combined project: 30 percent non-standard, 70 percent standard
  expect_equal(0.3 * ob + 0.7 * gb_optimism_bias("standard_buildings"), 0.321)
})

test_that("DESNZ worked examples (November 2026), Table 5.1 and Box 5.3", {
  expect_equal(round(gb_discount(gb_carbon_value(2026:2028))), c(317, 312, 308))
  expect_equal(round(gb_carbon_npv(rep(1e4, 10), 2026:2035, sign = "benefit")$npv / 1e6, 2), 29.73)
})

test_that("the wellbeing guidance's example", {
  expect_equal(gb_wellby(0.2, 1), 2600)
  expect_equal(gb_wellby(0.2, 1, scenario = "low"), 2000)
  expect_equal(gb_wellby(0.2, 1, scenario = "high"), 3200)
})

test_that("deflators match HM Treasury's October 2026 workbook", {
  # Calendar years, 2025 = 100: 2020 82.2004, 2022 87.4661, 2024 96.5672
  expect_equal(gb_deflator(2020, 2024), 96.5672 / 82.2004, tolerance = 1e-6)
  expect_equal(gb_rebase(c(1, 2), 2022, 2025), c(1, 2) * 100 / 87.4661, tolerance = 1e-6)
  expect_equal(gb_real(c(100, 110), c(2020, 2022), 2024),
               c(100 / 82.2004, 110 / 87.4661) * 96.5672, tolerance = 1e-6)
})
