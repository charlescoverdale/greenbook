test_that("gb_schedule_table returns all bands by default", {
  tbl <- gb_schedule_table()
  expect_s3_class(tbl, "data.frame")
  expect_true(all(c("year_from", "year_to", "standard", "health", "reduced") %in% names(tbl)))
  expect_equal(nrow(tbl), 3L)
  expect_equal(tbl$year_to, c(30, 75, 125))
  old <- gb_schedule_table(vintage = "2003")
  expect_equal(nrow(old), 6L)
  expect_equal(old$year_to[6], Inf)
  # Health rates are published only to year 125.
  expect_equal(is.na(old$health), c(FALSE, FALSE, FALSE, TRUE, TRUE, TRUE))
})

test_that("gb_schedule_table narrows columns when schedule supplied", {
  tbl <- gb_schedule_table("health", vintage = "2003")
  expect_named(tbl, c("year_from", "year_to", "rate"))
  expect_equal(tbl$rate[1], 0.015)
  expect_error(gb_schedule_table("health"), "no health discount rate")
})

test_that("gb_schedule_table errors on invalid schedule", {
  expect_error(gb_schedule_table("nonsense"))
})

test_that("gb_data_versions returns vintage metadata", {
  v <- gb_data_versions()
  expect_s3_class(v, "data.frame")
  expect_true(all(c("dataset", "source", "last_updated", "notes") %in% names(v)))
  expect_true("stpr_schedule" %in% v$dataset)
  expect_true("gdp_deflator" %in% v$dataset)
})
