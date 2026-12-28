# Every bundled parameter is pinned here to the value its source publishes,
# with the source location, so that a refresh or an edit that drifts from
# the source fails. The discount factor fixture holds all 552 factors in
# HM Treasury's published tables:
#   gbsg-discounting-2026-10-annex-a   Discounting guidance (October 2026), Annex A
#   gbsg-discounting-2026-02-table-a1  Discounting guidance (February 2026), Table A.1
#   gbsg-discounting-2026-02-table-a2  Discounting guidance (February 2026), Table A.2 (health)
#   gbsg-discounting-2026-02-table-a3  Discounting guidance (February 2026), Table A.3 (reduced)
#   green-book-2022-table-6            Green Book (2022), Table 6
#   green-book-2022-table-7            Green Book (2022), Table 7 (health)
#   gbsg-intergenerational-2008        Intergenerational wealth transfers guidance (2008)
#   green-book-2003-long-term          Green Book (2003), Annex 6 long-term factors

test_that("discount factors reproduce every published HM Treasury table to 4 dp", {
  f <- utils::read.csv(test_path("fixtures", "published_discount_factors.csv"),
                       stringsAsFactors = FALSE)
  expect_equal(nrow(f), 552L)
  groups <- unique(f[, c("vintage", "schedule")])
  for (i in seq_len(nrow(groups))) {
    g <- f[f$vintage == groups$vintage[i] & f$schedule == groups$schedule[i], ]
    ours <- gb_discount_factor(g$year, schedule = groups$schedule[i],
                               vintage = groups$vintage[i])
    off <- abs(ours - g$published_factor) > 0.00005 + 1e-9
    expect_false(
      any(off),
      label = sprintf("%s %s factors off at years %s", groups$vintage[i],
                      groups$schedule[i], paste(g$year[off], collapse = ", "))
    )
  }
})

test_that("STPR rates match the published schedules", {
  # Discounting guidance (October 2026), paragraph 3.8.
  expect_equal(gb_stpr(c(1, 31, 76)), c(0.03, 0.025, 0.0225))
  # Green Book (2003), Table 6.1.
  expect_equal(gb_stpr(c(1, 31, 76, 126, 201, 301), vintage = "2003"),
               c(0.035, 0.03, 0.025, 0.02, 0.015, 0.01))
})

test_that("QALY and NICE values match their sources", {
  q <- utils::read.csv(system.file("extdata", "qaly.csv", package = "greenbook"),
                       stringsAsFactors = FALSE)
  # Green Book (October 2026), paragraph 8.57: GBP 70,000 in 2020-21 prices.
  expect_equal(q$value_gbp[q$scenario == "dhsc"], 70000)
  expect_equal(q$price_base[q$scenario == "dhsc"], "2020-21")
  # NICE PMG36 (updated 2 December 2026), sections 6.3.4 to 6.3.8.
  expect_equal(q$value_gbp[q$scenario == "nice_lower"], 25000)
  expect_equal(q$value_gbp[q$scenario == "nice_upper"], 35000)
  expect_true(all(is.na(q$base_year[q$scenario != "dhsc"])))
})

test_that("VPF matches TAG data book v2.04, Table A4.1.1", {
  v <- utils::read.csv(system.file("extdata", "vpf.csv", package = "greenbook"),
                       stringsAsFactors = FALSE)
  expect_equal(v$value_gbp[v$series == "central"], 2480451)
  expect_equal(v$value_gbp[v$series == "total"], 2649735)
  expect_equal(unique(v$price_base), 2023L)
  expect_equal(unique(v$value_year), 2023L)
})

test_that("optimism bias table matches Table 1 of the 2003 guidance", {
  ob <- utils::read.csv(system.file("extdata", "optimism_bias.csv", package = "greenbook"))
  rownames(ob) <- ob$category
  expected <- rbind(
    standard_buildings             = c(0.24, 0.02, 0.04, 0.01, NA, NA),
    non_standard_buildings         = c(0.51, 0.04, 0.39, 0.02, NA, NA),
    standard_civil_engineering     = c(0.44, 0.03, 0.20, 0.01, NA, NA),
    non_standard_civil_engineering = c(0.66, 0.06, 0.25, 0.03, NA, NA),
    equipment_development          = c(2.00, 0.10, 0.54, 0.10, NA, NA),
    outsourcing                    = c(NA, NA, NA, NA, 0.41, 0.00)
  )
  cols <- c("capex_upper", "capex_lower", "duration_upper", "duration_lower",
            "opex_upper", "opex_lower")
  expect_equal(unname(as.matrix(ob[rownames(expected), cols])), unname(expected))
})

test_that("WELLBY matches the 2021 wellbeing guidance, Box 7", {
  expect_equal(gb_wellby(1, 1, scenario = "low"), 10000)
  expect_equal(gb_wellby(1, 1), 13000)
  expect_equal(gb_wellby(1, 1, scenario = "high"), 16000)
})

test_that("carbon values match DESNZ data tables (October 2026), Table 3", {
  # 2025 prices, GBP per tCO2e, to the penny.
  expect_equal(gb_carbon_value(c(2020, 2025, 2030, 2050), "low"),
               c(144.74, 156.10, 168.35, 227.25))
  expect_equal(gb_carbon_value(c(2020, 2025, 2030, 2050)),
               c(289.47, 312.19, 336.70, 454.51))
  expect_equal(gb_carbon_value(c(2020, 2025, 2030, 2050), "high"),
               c(434.21, 468.29, 505.05, 681.76))
})

test_that("deflators match HM Treasury's October 2026 workbook", {
  # Calendar years, 2025 = 100: 2020 82.2004, 2022 87.4661, 2024 96.5672
  expect_equal(gb_deflator(2020, 2024), 96.5672 / 82.2004, tolerance = 1e-6)
  expect_equal(gb_rebase(c(1, 2), 2022, 2025), c(1, 2) * 100 / 87.4661, tolerance = 1e-6)
  expect_equal(gb_real(c(100, 110), c(2020, 2022), 2024),
               c(100 / 82.2004, 110 / 87.4661) * 96.5672, tolerance = 1e-6)
})

test_that("every bundled table has a line saying where it comes from", {
  files <- sub("[.]csv$", "", list.files(system.file("extdata", package = "greenbook")))
  versions <- gb_data_versions()
  expect_named(versions, c("dataset", "source", "last_updated", "notes"))
  expect_setequal(versions$dataset, setdiff(files, "data_versions"))
  expect_false(anyNA(as.Date(versions$last_updated)))
})
