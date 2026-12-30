# Appraising, comparing, checking and printing

capital <- c(100, rep(0, 60))
running <- c(0, rep(10, 60))
benefits <- c(0, rep(17, 60))
factor <- 1 / cumprod(c(1, rep(1.03, 30), rep(1.025, 30)))

test_that("optimism bias is for `costs`, and not for `other_costs`", {
  app <- gb_appraise(capital, benefits, ob = "non_standard_buildings", other_costs = running)
  costs <- capital * 1.51 + running
  expect_equal(app$costs, costs)
  expect_equal(app$pv_costs, sum(costs * factor))
  expect_equal(app$pv_benefits, sum(benefits * factor))
  expect_equal(app$npv, sum((benefits - costs) * factor))
  expect_equal(app$bcr, app$pv_benefits / app$pv_costs)
  expect_equal(round(app$npv, 2), 46.56)
  # With every cost in one stream the uplift applies to all of it
  all_in <- gb_appraise(capital + running, benefits, ob = 0.51)
  expect_equal(round(all_in$npv, 2), -97.38)
  # A tax burden, where another framework sets one, is on all of the costs
  taxed <- gb_appraise(capital, benefits, ob = 0.51, other_costs = running, metb = TRUE, metb_rate = 0.2)
  expect_equal(taxed$costs, 1.2 * costs)
})

test_that("the optimism bias reported is the one applied, after mitigation", {
  app <- gb_appraise(c(100, 50, 0), c(0, 0, 200), ob = "non_standard_buildings",
                     ob_mitigation = 0.5, other_costs = 0)
  expect_equal(sum(app$costs) / 150 - 1, 0.255)
  expect_equal(app$optimism_bias, 0.255)
  expect_equal(app$optimism_bias_unmitigated, 0.51)
  expect_output(summary(app), "25.5 percent uplift")
  outsourced <- gb_appraise(c(100, 0), c(0, 200), ob = "outsourcing", ob_dimension = "opex", other_costs = 0)
  expect_equal(outsourced$costs, c(141, 0))
})

test_that("a published percentage used on every cost says so, once a session", {
  id <- "greenbook_ob_scope"
  rlang::reset_message_verbosity(id)
  on.exit(rlang::reset_message_verbosity(id))
  run <- function(...) gb_appraise(c(100, 0), c(0, 200), ...)
  expect_no_message(run(ob = "standard_buildings", other_costs = 0))
  expect_no_message(run(ob = 0.24))
  expect_message(app <- run(ob = "standard_buildings"), "capital costs")
  expect_no_message(run(ob = "standard_buildings"))
  expect_equal(gb_validate(app)$info[[1]]$check, "ob_scope")
})

test_that("a benefit-cost ratio needs costs", {
  expect_equal(gb_appraise(c(0, 0), c(0, 10))$bcr, NA_real_)
})

test_that("cost per unit is the present value of costs over the units", {
  app <- gb_appraise(c(100, 20), c(0, 0))
  expect_equal(gb_cost_per_unit(app, 50), (100 + 20 / 1.03) / 50)
  expect_warning(net <- gb_cost_per_unit(gb_npv(c(-100, 60, -10)), 50), "net cash flows")
  expect_equal(net, (100 + 10 / 1.03^2) / 50)
})

make <- function(...) gb_appraise(c(100, 0), c(0, 150), ...)

test_that("options are ranked, labelled and sorted as asked", {
  small <- gb_appraise(c(10, 0), c(0, 30))
  large <- gb_appraise(c(100, 0), c(0, 180))
  by_bcr <- gb_compare(large = large, small, by = "bcr")
  tbl <- by_bcr$summary_table
  expect_equal(tbl$option, c("large", "option_2"))
  expect_equal(tbl$npv, c(180, 30) / 1.03 - c(100, 10))
  expect_equal(tbl$bcr, c(180, 30) / 1.03 / c(100, 10))
  expect_equal(tbl$eanc, tbl$npv * 1.03)
  expect_equal(tbl$rank_npv, 1:2)
  expect_equal(tbl$rank_bcr, 2:1)
  expect_equal(c(by_bcr$preferred_npv, by_bcr$preferred_bcr), c("large", "option_2"))
  shown <- capture.output(suppressMessages(print(by_bcr)))
  expect_lt(grep("option_2", shown), grep("large", shown))
  # The Green Book says a ranking is not a choice
  headings <- function(x) paste(cli::cli_fmt(capture.output(print(x))), collapse = " ")
  expect_no_match(headings(by_bcr), "referred")
  # A net cash flow has no ratio, and one with only year 0 has no annual value
  nets <- gb_compare(gb_npv(5), gb_npv(c(1, 2)))$summary_table
  expect_equal(nets$bcr, c(NA_real_, NA_real_))
  expect_equal(is.na(nets$eanc), c(TRUE, FALSE))
})

test_that("options measured on different bases are flagged", {
  expect_no_warning(gb_compare(make(), make()))
  expect_no_warning(gb_compare(make(vintage = "2003"), make(vintage = "2022")))
  expect_warning(gb_compare(make(base_year = 2015), make(base_year = 2025)), "price year")
  expect_warning(gb_compare(make(base_year = 2025), make()), "no `base_year`")
  expect_warning(gb_compare(make(), make(vintage = "2003")), "discounting vintage")
  weighted <- gb_dist_weighted_npv(c(0, 150), c(15000, 15000), reference = 30000)
  expect_warning(gb_compare(make(), weighted), "distributional weights")
})

test_that("options of different lengths bring a message", {
  short <- gb_npv(c(-100, rep(20, 10)), base_year = 2026)
  long <- gb_npv(c(-100, rep(12, 60)), base_year = 2026)
  expect_message(gb_compare(short, long), "different lengths of time")
  expect_no_message(gb_compare(short, short))
})

checks <- function(x) vapply(x, `[[`, character(1), "check")

test_that("gb_validate() finds what is wrong", {
  good <- gb_validate(make(base_year = 2026))
  expect_true(good$pass)
  expect_length(c(good$errors, good$warnings, good$info), 0L)
  expect_equal(checks(gb_validate(make())$warnings), "base_year")

  broken <- make(base_year = 2026, ob = 0.51, metb = TRUE, metb_rate = 0.2)
  broken$npv <- broken$npv + 1
  broken$schedule <- "heath"
  broken$years <- 0:2
  broken$optimism_bias_unmitigated <- 51
  result <- gb_validate(broken)
  expect_false(result$pass)
  expect_setequal(checks(result$errors), c("length", "schedule", "npv_consistency"))
  expect_setequal(checks(result$warnings), c("ob_range", "metb"))
  expect_match(paste(cli::cli_fmt(print(result)), collapse = " "), "3 errors")

  long <- gb_validate(gb_npv(c(-1, rep(0, 110)), base_year = 2020, vintage = "2003"))
  expect_equal(checks(long$info), c("vintage", "horizon"))
  expect_false(gb_validate(structure(list(npv = 1), class = "gb_appraisal"))$pass)
})

test_that("rounding on a very large appraisal is not an error", {
  # 1e9 a year for 61 years, with cents
  costs <- 1e9 + 0.01 * (1:61)
  app <- gb_appraise(costs, rev(costs) * 1.1, base_year = 2026)
  expect_true(gb_validate(app)$pass)
  app$npv <- app$npv + 100
  expect_false(gb_validate(app)$pass)
})

test_that("an economic case prints your text as you wrote it", {
  case <- gb_economic_case(make(), critical_success_factors = "Fit {1 + 1}",
                           options_considered = "Option {B}",
                           non_monetised_impacts = data.frame(impact = "Noise", size = "Low"),
                           recommendation = "Fund {Option B}", vfm_statement = "High {x}")
  table <- capture.output(text <- cli::cli_fmt(print(case)))
  text <- paste(text, collapse = " ")
  for (words in c("Fit {1 + 1}", "Option {B}", "Fund {Option B}", "High {x}")) {
    expect_match(text, words, fixed = TRUE)
  }
  expect_match(paste(table, collapse = " "), "Noise")
})

test_that("reports say 60 years for 60 years, and round amounts properly", {
  app <- gb_appraise(capital, benefits, base_year = 2026)
  expect_output(summary(app), "60 years \\(year 0 to 60\\)")
  expect_match(format(app), "60 years")
  expect_match(paste(cli::cli_fmt(print(app)), collapse = " "), "Base year: 2026")
  money <- vapply(c(999999.9, 999999999, 999.99, -1500, 999400), greenbook:::.format_gbp, character(1))
  expect_equal(money, c("GBP 1.00m", "GBP 1.00bn", "GBP 1.0k", "GBP -1.5k", "GBP 999.4k"))
})
