test_that("gb_wellby central value matches HMT 2019 figure", {
  out <- gb_wellby(1, persons = 1, years = 1)
  expect_equal(out, 13000)
})

test_that("gb_wellby low and high scenarios match HMT range", {
  expect_equal(gb_wellby(1, persons = 1, years = 1, scenario = "low"), 10000)
  expect_equal(gb_wellby(1, persons = 1, years = 1, scenario = "high"), 16000)
})

test_that("gb_wellby scales linearly", {
  expect_equal(gb_wellby(0.5, 200, 3), 0.5 * 200 * 3 * 13000)
})

test_that("gb_wellby uplifts to other base years via deflator", {
  v_2019 <- gb_wellby(1, 1, 1, base_year = 2019)
  v_2024 <- gb_wellby(1, 1, 1, base_year = 2024)
  factor <- gb_deflator(2019, 2024)
  expect_equal(v_2024, v_2019 * factor, tolerance = 1e-6)
})

test_that("gb_wellby errors on bad scenario", {
  expect_error(gb_wellby(1, 1, scenario = "wrong"))
})

test_that("gb_vpf returns the TAG v2.03 figures in 2023 prices", {
  # TAG data book v2.03 (May 2026), Table A4.1.1, fatal row: willingness to
  # pay 2,483,359.51 (cell E27); total 2,652,796.19 (cell G27).
  expect_equal(gb_vpf(), 2483360)
  expect_equal(gb_vpf(2023), 2483360)
  expect_equal(gb_vpf(series = "total"), 2652796)
})

test_that("gb_vpf rebases the price year with the deflator only", {
  expect_equal(gb_vpf(2025), 2483360 * gb_deflator(2023, 2025))
  expect_equal(gb_vpf(2018, series = "total"),
               2652796 * gb_deflator(2023, 2018))
})

test_that("gb_vpf errors outside the deflator range and on bad input", {
  expect_error(gb_vpf(1950))
  expect_error(gb_vpf(2050))
  expect_error(gb_vpf(c(2020, 2024)))
  expect_error(gb_vpf(series = "wrong"))
})

test_that("gb_qaly default is the Green Book GBP 70,000 in 2020-21 prices", {
  expect_equal(gb_qaly(1), 70000)
  # Green Book (October 2026) paragraph 8.57: 2020-21 prices, rebased from
  # calendar 2020. Before 0.3.0 this was treated as 2024 prices (about
  # GBP 72,488 in 2025 prices).
  expect_equal(gb_qaly(1, base_year = 2025), 70000 * gb_deflator(2020, 2025))
  expect_gt(gb_qaly(1, base_year = 2025), 85000)
})

test_that("gb_qaly NICE thresholds match the March 2026 manual and are not rebased", {
  expect_equal(gb_qaly(1, scenario = "nice_lower"), 25000)
  expect_equal(gb_qaly(1, scenario = "nice_upper"), 35000)
  expect_warning(
    out <- gb_qaly(1, scenario = "nice_upper", base_year = 2025),
    "not in a price base"
  )
  expect_equal(out, 35000)
})

test_that("gb_qaly scales linearly", {
  expect_equal(gb_qaly(2.5), 2.5 * 70000)
  expect_equal(gb_qaly(c(1, 2, 3)), c(70000, 140000, 210000))
})

test_that("gb_qaly rebases via deflator", {
  v_2024 <- gb_qaly(1, base_year = 2024)
  v_2020 <- gb_qaly(1, base_year = 2020)
  factor <- gb_deflator(2024, 2020)
  expect_equal(v_2020, v_2024 * factor, tolerance = 1e-6)
  expect_equal(v_2020, 70000)
})

test_that("gb_qaly errors on bad scenario", {
  expect_error(gb_qaly(1, scenario = "wrong"))
})

test_that("gb_health_uplift applies 2 percent a year from year 0", {
  # Green Book (October 2026) paragraph 8.58.
  expect_equal(gb_health_uplift(c(100, 100, 100)), 100 * 1.02^(0:2))
  expect_equal(gb_health_uplift(100, years = 10), 100 * 1.02^10)
  expect_equal(gb_health_uplift(c(1, 1), rate = 0), c(1, 1))
})

test_that("gb_health_uplift validates its input", {
  expect_error(gb_health_uplift(c(1, 2), years = 0))
  expect_error(gb_health_uplift(1, years = -1))
  expect_error(gb_health_uplift(1, rate = c(0.01, 0.02)))
})
