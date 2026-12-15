# Refresh the optimism bias ranges.
#
# Source: HM Treasury (2003), Supplementary Green Book Guidance: Optimism
# Bias, Table 1 "Recommended Adjustment Ranges", page 2. Prepared from
# Mott MacDonald (2002), Review of Large Public Procurement in the UK.
# Unchanged since 2003. Update only if HM Treasury publishes a new table.
#
# Table 1 gives an upper and a lower bound for works duration and for
# capital expenditure. Outsourcing is the exception: its duration
# entries are N/A, and its 41 percent and 0 percent bounds are measured
# for operating expenditure (the table's footnote). Paragraph 3.3: the
# upper bounds are the average optimism bias found at outline business
# case stage for traditionally procured projects.
#
# Descriptions paraphrase the project type definitions in paragraph 3.10.

ob <- data.frame(
  category = c(
    "standard_buildings",
    "non_standard_buildings",
    "standard_civil_engineering",
    "non_standard_civil_engineering",
    "equipment_development",
    "outsourcing"
  ),
  description = c(
    "Buildings without special design needs, e.g. offices, general hospitals, prisons",
    "Buildings with special design needs, e.g. specialist hospitals, refurbishments",
    "Facilities other than buildings without special design needs, e.g. most new roads",
    "Facilities other than buildings with special design needs, e.g. innovative rail",
    "Equipment and development, e.g. manufactured equipment, ICT development",
    "Facilities management services, e.g. ICT services, maintenance (operating expenditure)"
  ),
  capex_upper    = c(0.24, 0.51, 0.44, 0.66, 2.00, NA),
  capex_lower    = c(0.02, 0.04, 0.03, 0.06, 0.10, NA),
  duration_upper = c(0.04, 0.39, 0.20, 0.25, 0.54, NA),
  duration_lower = c(0.01, 0.02, 0.01, 0.03, 0.10, NA),
  opex_upper     = c(NA, NA, NA, NA, NA, 0.41),
  opex_lower     = c(NA, NA, NA, NA, NA, 0.00),
  stringsAsFactors = FALSE
)

write.csv(ob, "inst/extdata/optimism_bias.csv", row.names = FALSE)
