# Worked examples that HM Treasury and DESNZ publish, and the figures quoted in the help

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

test_that("figures quoted in the help pages are right", {
  # gb_wellby(): thirty years of one WELLBY a year
  expect_equal(gb_wellby(1, 1, years = 30), 390000)
  expect_equal(round(sum(gb_discount(gb_wellby(rep(1, 30), 1), schedule = "health", vintage = "2003"))),
               316889)
  expect_equal(round(13000 * sum(1.015^-(0:29))), 316889)
  expect_equal(round(sum(gb_discount(gb_wellby(rep(1, 30), 1)))), 262450)
  expect_equal(round(sum(gb_discount(gb_health_uplift(gb_wellby(rep(1, 30), 1))))), 339762)
  # gb_vpf(): the total is 7 percent higher; uprating adds about 60 percent over 60 years
  expect_equal(round(100 * (gb_vpf(series = "total") / gb_vpf() - 1)), 7)
  up <- sum(gb_discount(gb_health_uplift(rep(1, 61)))) / sum(gb_discount(rep(1, 61)))
  expect_equal(round(100 * (up - 1), -1), 60)
  # gb_health_uplift(): 10 QALYs a year for 30 years, now and under the 2003 health schedule
  ten <- gb_qaly(rep(10, 30))
  expect_equal(round(sum(gb_discount(gb_health_uplift(ten))) / 1e6, 1), 18.3)
  expect_equal(round(sum(gb_discount(ten, schedule = "health", vintage = "2003")) / 1e6, 1), 17.1)
  # gb_carbon_value(): stopping at 2050 loses half of 60 years from 2026
  y <- 2026:2086
  value <- c(gb_carbon_value(2026:2050), gb_carbon_value(2050) * 1.015^(2051:2086 - 2050))
  pv <- gb_discount(value)
  expect_equal(round(sum(pv[y <= 2050]) / sum(pv), 1), 0.5)
  # gb_qaly(): HM Treasury's financial-year deflator, October 2026 (2020-21 82.3141, 2025-26 100)
  expect_equal(round(70000 * 100 / 82.3141), 85040)
  expect_equal(round(gb_qaly(1, base_year = 2025)), 85158)
})
