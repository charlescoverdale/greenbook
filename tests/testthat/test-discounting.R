# Sums checked by hand. The published discount factors are in test-published-values.R

test_that("only later years use the lower rate when it steps down", {
  # Guidance on discounting (October 2026), paragraph 3.9
  expect_equal(gb_discount_factor(c(0, 1, 30, 31, 76)),
               1 / c(1, 1.03, 1.03^30, 1.03^30 * 1.025, 1.03^30 * 1.025^45 * 1.0225))
  expect_equal(sum(gb_discount_factor(1:30)), (1 - 1.03^-30) / 0.03)
  rates <- c(rep(0.035, 30), rep(0.03, 45), rep(0.025, 25))
  expect_equal(sum(gb_discount_factor(1:100, vintage = "2003")), sum(1 / cumprod(1 + rates)))
})

test_that("years can be given in any order, with gaps, or as calendar years", {
  expect_equal(gb_discount_factor(c(31, 0, 5)), 1 / c(1.03^30 * 1.025, 1, 1.03^5))
  expect_equal(gb_discount_factor(2026:2028, base_year = 2026), 1.03^-(0:2))
  expect_equal(gb_npv(c(150, -100), years = c(10, 0))$npv, 150 / 1.03^10 - 100)
})

test_that("health and reduced rates are fixed shares of the standard rate", {
  years <- c(15, 50, 100)
  standard <- gb_stpr(years, vintage = "2003")
  expect_equal(gb_stpr(years, "health", "2003") / standard, rep(3 / 7, 3))
  expect_equal(gb_stpr(years, "reduced", "2003") / standard, rep(6 / 7, 3))
})

test_that("the October 2026 rates stop where the guidance stops", {
  expect_error(gb_stpr(126), "beyond year 125")
  expect_error(gb_stpr(5, "health"), "no health discount rate")
  expect_error(gb_stpr(5, "reduced"), "without pure time preference")
  expect_error(gb_stpr(126, "health", "2003"), "only to year 125")
  expect_warning(old_name <- gb_stpr(5, "catastrophic", "2003"), "now called")
  expect_equal(old_name, gb_stpr(5, "reduced", "2003"))
})

test_that("an edition of the Green Book means the rates it used", {
  for (edition in c("2018", "2020", "2022", "2026-02")) expect_equal(gb_stpr(5, vintage = edition), 0.035)
  expect_equal(gb_stpr(5, vintage = "2026"), 0.03)
})

test_that("gb_npv() adds up discounted values and keeps what it was given", {
  app <- gb_npv(c(-100, rep(30, 5)), base_year = 2026)
  expect_equal(app$npv, -100 + sum(30 / 1.03^(1:5)))
  expect_equal(sum(app$pv), app$npv)
  expect_named(app, c("npv", "cashflow", "years", "pv", "schedule", "base_year", "vintage"))
  old <- gb_npv(c(-100, 50), schedule = "health", vintage = "2022")
  expect_equal(old$npv, -100 + 50 / 1.015)
  expect_equal(old$vintage, "2022")
})

test_that("an equivalent annual value has the same present value", {
  # GBP 10 a year in years 1 to 5 is GBP 10 a year
  expect_equal(gb_eanc(gb_npv(rep(-10, 5), years = 1:5)), -10)
  expect_equal(gb_eanc(50, years = 10), 50 / sum(1.03^-(1:10)))
  # The last year counts, not the number of values
  gaps <- gb_npv(c(-100, 50, 50), years = c(0, 5, 10))
  expect_equal(gb_eanc(gaps), gaps$npv / sum(1.03^-(1:10)))
  # An appraisal brings its own rates
  old <- gb_npv(c(-100, 60, 60), vintage = "2003")
  expect_equal(gb_eanc(old), old$npv / sum(1.035^-(1:2)))
  expect_warning(gb_eanc(old, vintage = "2026-10"), "ignored")
})
