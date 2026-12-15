test_that("gb_metb has no default rate: the Green Book sets none", {
  expect_error(gb_metb(100), "rate.*required")
  expect_error(gb_metb(100, rate = NULL), "rate.*required")
})

test_that("gb_metb applies a supplied rate", {
  expect_equal(gb_metb(100, rate = 0.20), 120)
  expect_equal(gb_metb(c(100, 200), rate = 0.20), c(120, 240))
  expect_equal(gb_metb(100, rate = 0.10), 110)
  expect_equal(gb_metb(100, rate = 0), 100)
})

test_that("gb_metb vintage is defunct", {
  # No Green Book edition (2003, 2018, 2022, 2026) sets a METB.
  for (v in c("2003", "2018", "2022", "2026")) {
    expect_error(gb_metb(100, rate = 0.2, vintage = v), "defunct")
  }
})

test_that("gb_metb errors on out-of-range rate", {
  expect_error(gb_metb(100, rate = -0.1))
  expect_error(gb_metb(100, rate = 1.5))
})

test_that("gb_metb errors on non-scalar rate", {
  expect_error(gb_metb(100, rate = c(0.1, 0.2)))
})
