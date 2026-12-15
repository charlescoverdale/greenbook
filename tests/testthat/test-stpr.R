test_that("gb_stpr defaults to the October 2026 schedule", {
  expect_equal(gb_stpr(0), 0.030)
  expect_equal(gb_stpr(1), 0.030)
  expect_equal(gb_stpr(30), 0.030)
  expect_equal(gb_stpr(31), 0.025)
  expect_equal(gb_stpr(75), 0.025)
  expect_equal(gb_stpr(76), 0.0225)
  expect_equal(gb_stpr(125), 0.0225)
})

test_that("gb_stpr 2026-10 matches the published discount factors", {
  # Annex A of the October 2026 supplementary guidance on discounting
  expect_equal(round(gb_discount_factor(1), 4), 0.9709)
  expect_equal(round(gb_discount_factor(30), 4), 0.4120)
  expect_equal(round(gb_discount_factor(31), 4), 0.4019)
  expect_equal(round(gb_discount_factor(75), 4), 0.1356)
  expect_equal(round(gb_discount_factor(76), 4), 0.1326)
  expect_equal(round(gb_discount_factor(100), 4), 0.0778)
})

test_that("gb_stpr 2026-10 refuses to discount beyond year 125", {
  expect_error(gb_stpr(126), "125-year horizon")
  expect_error(gb_discount_factor(0:130), "125-year horizon")
})

test_that("gb_stpr 2026-10 has no health or reduced schedule", {
  expect_error(gb_stpr(0, "health"), "gb_health_uplift")
  expect_error(gb_stpr(0, "reduced"), "no reduced")
})

test_that("gb_stpr 2003 vintage keeps the earlier schedule", {
  expect_equal(gb_stpr(0, vintage = "2003"), 0.035)
  expect_equal(gb_stpr(30, vintage = "2003"), 0.035)
  expect_equal(gb_stpr(31, vintage = "2003"), 0.030)
  expect_equal(gb_stpr(76, vintage = "2003"), 0.025)
  expect_equal(gb_stpr(126, vintage = "2003"), 0.020)
  expect_equal(gb_stpr(201, vintage = "2003"), 0.015)
  expect_equal(gb_stpr(301, vintage = "2003"), 0.010)
  # The last band (301+) is open-ended.
  expect_equal(gb_stpr(c(1000, 5000), vintage = "2003"), c(0.010, 0.010))
})

test_that("gb_stpr 2003 vintage supports health and reduced", {
  # February 2026 discounting guidance, Table 3.A: 1.500%, 1.286%, 1.071%.
  # Stored unrounded as 3/7 of the standard rate.
  expect_equal(gb_stpr(c(0, 31, 76), "health", vintage = "2003"),
               c(0.035, 0.030, 0.025) * 3 / 7)
  expect_equal(round(gb_stpr(c(31, 76), "health", vintage = "2003"), 5),
               c(0.01286, 0.01071))
  # Table 3.B: pure time preference excluded, 6/7 of the standard rate.
  expect_equal(gb_stpr(c(0, 31, 76, 126, 201, 301), "reduced", vintage = "2003"),
               c(0.035, 0.030, 0.025, 0.020, 0.015, 0.010) * 6 / 7)
  expect_equal(round(gb_stpr(c(31, 76, 126, 201, 301), "reduced", vintage = "2003"), 4),
               c(0.0257, 0.0214, 0.0171, 0.0129, 0.0086))
})

test_that("gb_stpr 2003 health schedule stops at year 125", {
  expect_equal(gb_stpr(125, "health", vintage = "2003"), 0.025 * 3 / 7)
  expect_error(gb_stpr(126, "health", vintage = "2003"), "no published rate")
})

test_that("gb_stpr accepts the old catastrophic name for reduced, with a warning", {
  expect_warning(
    out <- gb_stpr(c(0, 31), "catastrophic", vintage = "2003"),
    "now called"
  )
  expect_equal(out, gb_stpr(c(0, 31), "reduced", vintage = "2003"))
})

test_that("gb_stpr maps edition labels onto discounting vintages", {
  for (v in c("2018", "2020", "2022", "2026-02")) {
    expect_equal(gb_stpr(0, vintage = v), 0.035)
  }
  expect_equal(gb_stpr(0, vintage = "2026"), 0.030)
  expect_error(gb_stpr(0, vintage = "1999"), "Unknown discounting vintage")
  expect_error(gb_stpr(0, vintage = c("2003", "2026")), "single character")
})

test_that("gb_stpr is vectorised", {
  out <- gb_stpr(c(10, 30, 31, 75, 76))
  expect_equal(out, c(0.030, 0.030, 0.025, 0.025, 0.0225))
  expect_length(out, 5L)
})

test_that("gb_stpr errors on invalid input", {
  expect_error(gb_stpr(-1), "must be >= 0")
  expect_error(gb_stpr(1.5), "integer-valued")
  expect_error(gb_stpr("abc"), "must be a numeric")
  expect_error(gb_stpr(NA_real_), "NA")
  expect_error(gb_stpr(0, schedule = "wrong"))
})
