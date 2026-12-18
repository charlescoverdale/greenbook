# Refresh the Value of Preventing a Fatality.
#
# Source: DfT Transport Analysis Guidance (TAG) data book, Table A4.1.1
# "Average value of prevention per casualty by severity and element of
# cost". Page: https://www.gov.uk/government/publications/tag-data-book
#
# TAG publishes one price base and one value year (v2.04, December 2026: 2023
# prices and 2023 values). Only those published figures are bundled.
# gb_vpf() rebases them to other price years with gb_deflator(); it does
# not uprate them for growth in real income between value years, which
# TAG does with real GDP per head (see the notes to Table A4.1.1).
#
# Columns of the fatal row: net output, willingness to pay, medical and
# ambulance, total. The willingness-to-pay element is the "central"
# series; "total" is the sum of all three elements.

library(readxl)

# Latest TAG data book attachment URL (update on each release).
url <- "https://assets.publishing.service.gov.uk/media/6b22b57179d576f302ed27fd/tag-data-book-v2-04.xlsm"
release <- "v2.04 (December 2026)"

local_file <- tempfile(fileext = ".xlsm")
download.file(url, local_file, mode = "wb", quiet = TRUE)

raw <- read_excel(local_file, sheet = "A4.1.1", col_names = FALSE,
                  .name_repair = "minimal", n_max = 60)
cells <- as.data.frame(raw, stringsAsFactors = FALSE)

# Price base and value year from the sheet's unit line, for example
# "£ (2023 prices and 2023 values)". Stop rather than guess.
unit_line <- grep("prices and [0-9]{4} values", unlist(cells), value = TRUE)[1]
if (is.na(unit_line)) stop("Could not find the price base line in sheet A4.1.1.")
price_base <- as.integer(sub(".*\\(([0-9]{4}) prices.*", "\\1", unit_line))
value_year <- as.integer(sub(".*and ([0-9]{4}) values.*", "\\1", unit_line))

# Locate the header cells by text, then read the fatal row.
find_col <- function(pattern) {
  hits <- which(sapply(cells, function(col) any(grepl(pattern, col))))
  if (length(hits) != 1L) stop("Expected one column matching ", pattern)
  hits
}
wtp_col <- find_col("^Willingness")
total_col <- find_col("^Total$")
fatal_row <- which(cells[[1]] == "Fatal")
if (length(fatal_row) != 1L) stop("Expected one 'Fatal' row in sheet A4.1.1.")

vpf <- data.frame(
  series = c("central", "total"),
  value_gbp = round(as.numeric(c(cells[fatal_row, wtp_col],
                                 cells[fatal_row, total_col]))),
  price_base = price_base,
  value_year = value_year,
  source = paste0("DfT TAG data book ", release, ", Table A4.1.1, fatal casualty, ",
                  c("willingness to pay", "total (net output, willingness to pay, medical and ambulance)"))
)

write.csv(vpf, "inst/extdata/vpf.csv", row.names = FALSE)
