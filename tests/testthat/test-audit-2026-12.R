# Each test pins a fault found in the December 2026 audit.

test_that("reported optimism bias is the uplift applied after mitigation", {
  costs <- c(100, 50, 0, 0)
  benefits <- c(0, 0, 90, 90)
  app <- gb_appraise(costs, benefits, ob = "non_standard_buildings", ob_mitigation = 0.5)
  expect_equal(app$optimism_bias, sum(app$costs) / sum(costs) - 1)
  expect_equal(app$optimism_bias, 0.255)
  expect_equal(app$optimism_bias_unmitigated, 0.51)
  expect_equal(app$ob_mitigation, 0.5)
  expect_equal(gb_headline(app)$optimism_bias, 0.255)
  expect_output(summary(app), "25.5 percent")

  fbc <- gb_appraise(costs, benefits, ob = "non_standard_buildings", ob_mitigation = 0.9)
  expect_equal(gb_progression(app, fbc)$evolution$ob_pct, c(0.255, 0.051))
  expect_null(gb_appraise(costs, benefits)$optimism_bias)
})

test_that("the optimism bias range check still sees the figure before mitigation", {
  app <- gb_appraise(c(100, 0), c(0, 200), ob = 0.51, ob_mitigation = 0.99, base_year = 2024)
  app$optimism_bias_unmitigated <- 51
  checks <- vapply(gb_validate(app)$warnings, `[[`, character(1), "check")
  expect_true("ob_range" %in% checks)
})

test_that("gb_place_based() refuses projects with no PV costs and benefits", {
  a <- gb_appraise(c(100, 0, 0), c(0, 80, 80))
  b <- gb_npv(c(-500, 10, 10))
  expect_error(gb_place_based(a = a, b = b), "PV costs and benefits")
  both <- gb_place_based(a = a, a2 = a)
  expect_equal(both$aggregate_npv, 2 * a$npv)
})

test_that("equivalent annual cost uses the years given", {
  # GBP 10 a year in years 1 to 5 is GBP 10 a year
  expect_equal(gb_eanc(gb_npv(rep(-10, 5), years = 1:5)), -10)
  gaps <- gb_npv(c(-100, 50, 50), years = c(0, 5, 10))
  annuity <- sum(1.03^-(1:10))
  expect_equal(gb_eanc(gaps), gaps$npv / annuity)
  app <- gb_appraise(rep(10, 5), rep(0, 5), years = 1:5)
  expect_equal(gb_headline(app)$eanc, -10)
  expect_equal(gb_compare(a = app, b = app)$summary_table$eanc, c(-10, -10))
  # Unchanged for the default years
  flat <- gb_npv(c(-100, 30, 30, 30, 30, 30))
  expect_equal(gb_eanc(flat), flat$npv / sum(1.03^-(1:5)))
})

test_that("horizon is the last year, additional to year 0", {
  app <- gb_appraise(c(100, 0, 0), c(0, 60, 60), years = c(0, 5, 10))
  expect_equal(gb_headline(app)$horizon, 10L)
  expect_equal(gb_headline(gb_appraise(c(100, 0, 0), c(0, 60, 60)))$horizon, 2L)
  expect_match(gb_to_latex(app), "10 years")
})

test_that("gb_carbon_npv() records the price year of the values it used", {
  expect_equal(gb_carbon_npv(rep(100, 3), 2030:2032)$base_year, 2025)
  expect_equal(gb_carbon_npv(rep(100, 3), 2030:2032, base_year = 2024)$base_year, 2024)
})

test_that("the documented way to discount carbon to an earlier year works", {
  yrs <- 2030:2032
  app <- gb_npv(-100 * gb_carbon_value(yrs), years = yrs - 2024)
  expect_equal(app$npv, gb_carbon_npv(rep(100, 3), yrs)$npv / 1.03^6)
})

test_that("calendar years stop, whichever vintage", {
  for (v in c("2003", "2026-10")) {
    expect_error(gb_npv(c(-100, 60, 60), years = 2022:2024, vintage = v), "calendar years")
    expect_error(gb_appraise(c(100, 0, 0), c(0, 60, 60), years = 2022:2024, vintage = v),
                 "calendar years")
  }
  expect_equal(gb_discount_factor(2024:2026, base_year = 2024), 1.03^-(0:2))
})

test_that("payback ignores row order and gains that are later lost", {
  a <- gb_appraise(c(100, 0, 0), c(0, 60, 60), years = 0:2)
  b <- gb_appraise(c(0, 0, 100), c(60, 60, 0), years = c(1, 2, 0))
  expect_equal(gb_headline(a)$payback_year, 2)
  expect_equal(gb_headline(b)$payback_year, 2)
  lost <- gb_appraise(c(0, 100, 0, 0), c(10, 0, 20, 20))
  expect_true(is.na(gb_headline(lost)$payback_year))
  regained <- gb_appraise(c(0, 100, 0, 0), c(10, 0, 60, 60))
  expect_equal(gb_headline(regained)$payback_year, 3)
  expect_equal(gb_headline(gb_appraise(c(0, 0), c(5, 5)))$payback_year, 0)
})

test_that("gb_validate() allows for rounding on very large appraisals only", {
  set.seed(1)
  bad <- vapply(1:50, function(i) {
    app <- gb_appraise(runif(61, 0.5e9, 1.5e9), runif(61, 0.5e9, 1.5e9), base_year = 2024)
    !gb_validate(app)$pass
  }, logical(1))
  expect_equal(sum(bad), 0L)
  app <- gb_appraise(rep(1e9, 61), rep(1.1e9, 61), base_year = 2024)
  app$npv <- app$npv + 100
  expect_false(gb_validate(app)$pass)
})

test_that("risk categories add up when some are missing", {
  risks <- data.frame(id = 1:3, description = letters[1:3], category = factor(c("a", NA, NA)),
                      probability = 0.5, impact_gbp = c(200, 200, 200))
  reg <- gb_risk_register(risks)
  expect_equal(sum(reg$by_category$expected_loss), reg$expected_value)
  expect_setequal(reg$by_category$category, c("a", "uncategorised"))
  expect_true(anyNA(reg$risks$category))
  risks$category <- NA
  expect_equal(gb_risk_register(risks)$by_category$expected_loss, 300)
})

test_that("identical incomes with no reference warn", {
  expect_warning(w <- gb_dist_weight(c(15000, 15000)), "nothing to compare")
  expect_equal(w, c(1, 1))
  expect_warning(gb_dist_weighted_npv(rep(30, 5), rep(15000, 5)), "nothing to compare")
  expect_no_warning(gb_dist_weight(15000, reference = 35000))
  expect_no_warning(gb_dist_weight(15000, income_data = c(20000, 35000, 60000)))
  expect_no_warning(gb_dist_weight(c(10000, 20000, 30000)))
})

test_that("the Word export shows optimism bias and METB", {
  skip_if_not_installed("officer")
  skip_if_not_installed("flextable")
  app <- gb_appraise(c(100, 0), c(0, 200), ob = 0.3, metb = TRUE, metb_rate = 0.2)
  f <- tempfile(fileext = ".docx")
  on.exit(unlink(f))
  gb_to_word(app, f)
  txt <- officer::docx_summary(officer::read_docx(f))$text
  expect_true(all(c("Optimism bias", "30.0%", "METB", "20.0%", "PV costs") %in% txt))
})

test_that("braces in user text are printed, not run", {
  app <- gb_appraise(c(100, 0), c(0, 200))
  ec <- gb_economic_case(app, critical_success_factors = "Fit {1 + 1}",
                         options_considered = "Option {B}",
                         recommendation = "Fund {Option B}", vfm_statement = "High {x}")
  out <- paste(cli::cli_fmt(suppressMessages(print(ec))), collapse = " ")
  for (s in c("Fit {1 + 1}", "Option {B}", "Fund {Option B}", "High {x}")) {
    expect_true(grepl(s, out, fixed = TRUE), info = s)
  }
})

test_that("names given to only some options are kept", {
  a <- gb_appraise(c(100, 0), c(0, 200))
  expect_equal(gb_compare(base = a, a)$summary_table$option, c("base", "option_2"))
  expect_equal(gb_place_based(a, east = a)$per_project$project, c("project_1", "east"))
})

test_that("amounts just below a unit round up to the next one", {
  expect_equal(greenbook:::.format_gbp(999999.9), "GBP 1.00m")
  expect_equal(greenbook:::.format_gbp(999999999), "GBP 1.00bn")
  expect_equal(greenbook:::.format_gbp(999.99), "GBP 1.0k")
  expect_equal(greenbook:::.format_gbp(-1500), "GBP -1.5k")
  expect_equal(greenbook:::.format_gbp(999400), "GBP 999.4k")
})
