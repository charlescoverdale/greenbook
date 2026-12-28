#' Where each bundled table comes from
#'
#' Lists every table of official values in the package: the document it was
#' taken from, with its edition, and when its values in the package last
#' changed. An appraisal records which discount rates it used, but not the
#' editions of the other tables. To reproduce one later, note the package
#' version as well.
#'
#' @return A data frame with one row for each table and the columns `dataset`,
#'   `source` (the document and its edition), `last_updated` (when the values in
#'   this package last changed, not when the document came out) and `notes`.
#'
#' @family lookups
#'
#' @export
#' @examples
#' gb_data_versions()[c("dataset", "source")]
gb_data_versions <- function() {
  .read_table("data_versions")
}
