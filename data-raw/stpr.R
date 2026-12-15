# Refresh STPR schedule.
#
# Two vintages are bundled, one row per band:
#
# "2026-10": HM Treasury, Green Book supplementary guidance: discounting
#   (updated 28 October 2026), paragraph 3.8. 3.00% for years 1 to 30,
#   2.50% for 31 to 75, 2.25% for 76 to 125. Paragraph 3.10 says not to
#   discount beyond year 125, and paragraph 3.2 says not to use different
#   rates for different types of proposal. The health discount rate is
#   replaced by a 2% a year uplift to future real health values (Green
#   Book, October 2026, paragraph 8.58; see gb_health_uplift()), and the
#   sensitivity test with pure time preference excluded is no longer
#   recommended (HM Treasury response, October 2026). So this vintage has
#   no health or reduced schedule.
#
# "2003": the schedule in force from the 2003 Green Book until October
#   2026 (carried unchanged through the 2018, 2022 and February 2026
#   editions). Standard: 3.5% declining to 1.0% (Green Book 2003, Table
#   6.1). Health: 1.500%, 1.286%, 1.071% for years 1 to 30, 31 to 75 and
#   76 to 125 (February 2026 discounting guidance, Table 3.A), published
#   only to year 125. Reduced (pure time preference excluded): 3.00%,
#   2.57%, 2.14%, 1.71%, 1.29%, 0.86% (Table 3.B).
#
# The health and reduced rates are stored unrounded, as 3/7 and 6/7 of
# the standard rate. HM Treasury computed its published discount factor
# tables (February 2026 guidance, Tables A.2 and A.3; Green Book 2022,
# Table 7) from the unrounded rates; the printed rates are roundings.
# With the rounded rates, 28 of the 61 factors in Table A.2 differ in the
# fourth decimal place.
#
# Year 0 is the base year and is never discounted, so the first band of
# each vintage starts at 0. The last 2003 band is open-ended (301+).

stpr_2026 <- data.frame(
  vintage   = "2026-10",
  year_from = c(0L, 31L, 76L),
  year_to   = c(30, 75, 125),
  standard  = c(0.030, 0.025, 0.0225),
  health    = NA_real_,
  reduced   = NA_real_
)

standard_2003 <- c(0.035, 0.030, 0.025, 0.020, 0.015, 0.010)

stpr_2003 <- data.frame(
  vintage   = "2003",
  year_from = c(0L, 31L, 76L, 126L, 201L, 301L),
  year_to   = c(30, 75, 125, 200, 300, Inf),
  standard  = standard_2003,
  health    = c(standard_2003[1:3] * 3 / 7, NA, NA, NA),
  reduced   = standard_2003 * 6 / 7
)

stpr <- rbind(stpr_2026, stpr_2003)

write.csv(stpr, "inst/extdata/stpr_schedule.csv", row.names = FALSE)
