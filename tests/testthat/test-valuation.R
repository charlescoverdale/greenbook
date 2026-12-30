# Using the official values: prices, weights and optimism bias

test_that("values move to another price year with the deflator alone", {
  up <- gb_deflator(2019, 2026)
  expect_equal(gb_wellby(0.5, 200, 3, base_year = 2026), 0.5 * 200 * 3 * 13000 * up)
  expect_equal(gb_vpf(2026, series = "total"), 2649735 * gb_deflator(2023, 2026))
  expect_equal(gb_qaly(2.5, base_year = 2026), 2.5 * 70000 * gb_deflator(2020, 2026))
  expect_equal(gb_carbon_value(2030, "high", base_year = 2026), 505.05 * gb_deflator(2025, 2026))
  expect_equal(gb_vpf(), 2480451)
})

test_that("income_ratio applies the guidance's rule for real GDP per head", {
  # HM Treasury (2021), page 57: value x deflators x (GDP per head / GDP per head in 2019)^1.3
  # TAG data book v2.04, Annual Parameters: 151.576 in 2019, 151.578 in 2023, 154.852 in 2026
  ratio <- 154.852 / 151.576
  expect_equal(gb_wellby(1, 1, base_year = 2026, income_ratio = ratio), 13000 * gb_deflator(2019, 2026) * ratio^1.3)
  expect_equal(round(gb_wellby(1, 1, base_year = 2026, income_ratio = ratio)), 17567)
  # TAG unit A4.1, 2.2.13 and 2.2.14: 1.25 on willingness to pay, 1 on the rest
  ratio <- 154.852 / 151.578
  up <- gb_deflator(2023, 2026)
  expect_equal(gb_vpf(2026, income_ratio = ratio), 2480451 * ratio^1.25 * up)
  expect_equal(gb_vpf(2026, "total", income_ratio = ratio), (2480451 * ratio^1.25 + (2649735 - 2480451) * ratio) * up)
  expect_equal(gb_vpf(income_ratio = 1), gb_vpf())
  # The data book itself uses 1.3 (Table A4.1.1). The help says what difference that makes.
  expect_equal(round(100 * (ratio^1.3 / ratio^1.25 - 1), 1), 0.1)
  # The first year of the deflator: 100 in 1990 against 151.576 in 2019 (TAG data book v2.04)
  ratio <- 100 / 151.576
  expect_equal(gb_wellby(1, 1, base_year = 1990, income_ratio = ratio), 13000 * gb_deflator(2019, 1990) * ratio^1.3)
  expect_equal(gb_vpf(1990, income_ratio = ratio), 2480451 * gb_deflator(2023, 1990) * ratio^1.25)
  expect_error(gb_wellby(1, 1, base_year = 2026, income_ratio = 2.16), "near 1")
  expect_error(gb_vpf(2026, income_ratio = 0.0216), "near 1")
  expect_error(gb_vpf(2026, income_ratio = c(1, 1.02)), "single number")
})

test_that("incomes in thousands against a median in pounds are noticed", {
  expect_warning(gb_dist_weight(20000, reference = 35), "same units")
  expect_no_warning(gb_dist_weight(c(9000, 150000), reference = 35000))
})

test_that("the printed discount rates carry the dates they were in force", {
  expect_output(summary(gb_npv(c(-1, 2), schedule = "health", vintage = "2003")), "before 28 October 2026")
  expect_output(summary(gb_npv(c(-1, 2))), "from 28 October 2026")
})

test_that("NICE's range has no price year", {
  expect_equal(gb_qaly(2, scenario = "nice_lower"), 50000)
  expect_warning(value <- gb_qaly(1, scenario = "nice_upper", base_year = 2026), "no price year")
  expect_equal(value, 35000)
})

test_that("health effects rise by 2 percent a year from year 0", {
  # Green Book (October 2026), paragraph 8.58
  expect_equal(gb_health_uplift(rep(100, 3)), 100 * 1.02^(0:2))
  expect_equal(gb_health_uplift(100, years = 10), 100 * 1.02^10)
})

test_that("emissions are valued year by year and discounted from the first", {
  app <- gb_carbon_npv(c(10, 20), 2030:2031, scenario = "low")
  expect_equal(app$npv, -(10 * 168.35 + 20 * gb_carbon_value(2031, "low") / 1.03))
  expect_equal(gb_carbon_npv(c(10, 20), 2030:2031, scenario = "low", sign = "benefit")$npv, -app$npv)
  expect_equal(app$base_year, 2025)
  expect_equal(gb_carbon_npv(10, 2030, base_year = 2024)$base_year, 2024)
  # The way the help gives to discount to an earlier year
  earlier <- gb_npv(-c(10, 20) * gb_carbon_value(2030:2031, "low"), years = 2030:2031 - 2026)
  expect_equal(earlier$npv, app$npv / 1.03^4)
  expect_error(gb_carbon_value(2051), "1.5 percent a year")
})

test_that("weights follow the Green Book formula", {
  # Green Book (October 2026), paragraph 7.11
  expect_equal(gb_dist_weight(c(17500, 35000, 70000), reference = 35000), c(2, 1, 0.5)^1.25)
  expect_equal(gb_dist_weight(17500, income_data = c(10000, 35000, 90000)), 2^1.25)
  expect_equal(gb_dist_weight(17500, eta = 1.3, reference = 35000), 2^1.3)
  expect_warning(alone <- gb_dist_weight(c(1, 2, 4)), "not with the country")
  expect_no_warning(expect_equal(gb_dist_weight(c(1, 2, 4), eta = 0), c(1, 1, 1)))
  expect_equal(alone, c(2, 1, 0.5)^1.25)
})

test_that("a weighted NPV holds and shows the unweighted one too", {
  # Green Book (October 2026), paragraph 7.13
  app <- gb_dist_weighted_npv(rep(30, 5), rep(17500, 5), reference = 35000)
  plain <- sum(30 / 1.03^(0:4))
  expect_equal(app$unweighted_npv, plain)
  expect_equal(app$npv, plain * 2^1.25)
  shown <- paste(cli::cli_fmt(print(app)), collapse = " ")
  expect_match(shown, "distributionally weighted")
  expect_match(shown, "unweighted: \"GBP 141.5\"")
  expect_output(summary(app), "NPV unweighted: GBP 141.5")
})

test_that("only the group's own gains and losses are weighted", {
  # Green Book (October 2026), paragraph 7.12: change in income for group x weight.
  # The taxpayer pays 100, and people on 15,000 gain 22 a year for four years.
  gains <- c(0, 22, 22, 22, 22)
  gain <- gb_dist_weighted_npv(gains, rep(15000, 5), reference = 35000)
  by_hand <- (35 / 15)^1.25 * sum(gains / 1.03^(0:4)) - 100
  expect_equal(gain$npv - gb_npv(100)$npv, by_hand)
  expect_gt(by_hand, 0)
  # Net figures weight the taxpayer's 100 as well, and turn the sign round
  expect_warning(net <- gb_dist_weighted_npv(c(-100, 22, 22, 22, 22), rep(15000, 5), reference = 35000),
                 "1 figure in `cashflow` is below zero")
  expect_lt(net$npv, 0)
  expect_no_warning(gb_dist_weighted_npv(gains, rep(15000, 5), reference = 35000))
})

test_that("weights that do not follow the Green Book are flagged", {
  expect_warning(same <- gb_dist_weight(c(15000, 15000)), "nothing to compare")
  expect_equal(same, c(1, 1))
  expect_warning(gb_dist_weighted_npv(1:2, c(1, 2) * 1e4), "not with the country")
  expect_warning(gb_dist_weighted_npv(1:2, c(1, 2) * 1e4, reference = 15000, vintage = "2003"), "used 1.3")
  expect_no_warning(gb_dist_weighted_npv(1:2, c(1, 2) * 1e4, reference = 15000, vintage = "2003", eta = 1.3))
  expect_warning(gb_dist_weight(1:3, reference = 2, income_data = 1:9), "ignored")
})

test_that("optimism bias and a tax burden raise values as described", {
  expect_equal(gb_apply_ob(c(100, 50), 0.51), c(151, 75.5))
  expect_equal(gb_apply_ob(100, 0.51, mitigation = 0.5), 125.5)
  expect_equal(gb_apply_ob(100, -0.1), 90)
  expect_equal(gb_metb(c(100, 200), rate = 0.2), c(120, 240))
})
