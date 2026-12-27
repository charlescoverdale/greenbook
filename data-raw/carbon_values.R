# Refresh DESNZ Carbon Values for Appraisal.
#
# Source: DESNZ "Valuation of Energy Use and Greenhouse Gas
# Emissions for Appraisal" (updated 2 November 2026), Data tables
# 1 to 18 (October 2026), Table 3.
# Page: https://www.gov.uk/government/publications/valuation-of-energy-use-and-greenhouse-gas-emissions-for-appraisal
#
# One series replaced separate traded and non-traded values in September
# 2021 ("Valuation of greenhouse gas emissions: for policy appraisal and
# evaluation"). The October 2026 tables put the November 2023 path in 2025
# prices, converted with the ONS September 2026 GDP deflator series.

library(readxl)

url <- "https://assets.publishing.service.gov.uk/media/6ae35a4b83b993d8d93eb791/data_tables_1-18-oct-2026.xlsx"

local_file <- tempfile(fileext = ".xlsx")
download.file(url, local_file, mode = "wb", quiet = TRUE)

raw <- read_excel(local_file, sheet = "Table 3", col_names = FALSE,
                  .name_repair = "minimal")

# Read the price base from the sheet title, for example "Table 3: Carbon
# values and sensitivities 2010-2100 for appraisal, 2025£/tCO2e". GOV.UK
# can serve a new workbook at an old asset URL (the November 2023 URL now
# returns the October 2026 file), so never hard-code it.
title <- grep("^Table 3", raw[[1]], value = TRUE)[1]
price_base <- as.integer(sub(".*\\b([0-9]{4})[^0-9]{0,2}\u00a3/tCO2e.*", "\\1", title))
if (is.na(price_base)) stop("Could not read the price base from: ", title)

years <- suppressWarnings(as.integer(raw[[1]]))
year_rows <- which(!is.na(years))

carbon_long <- do.call(rbind, lapply(year_rows, function(i) {
  data.frame(
    year = years[i],
    base_year = price_base,
    series = "consolidated",
    scenario = c("low", "central", "high"),
    value_gbp_per_tco2e = round(c(
      as.numeric(raw[[2]][i]),
      as.numeric(raw[[3]][i]),
      as.numeric(raw[[4]][i])
    ), 2)
  )
}))
carbon_long <- carbon_long[!is.na(carbon_long$value_gbp_per_tco2e), ]

write.csv(carbon_long, "inst/extdata/carbon_values.csv", row.names = FALSE)
