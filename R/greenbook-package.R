#' greenbook: HM Treasury Green Book Cost-Benefit Analysis Primitives
#'
#' Implements cost-benefit analysis primitives from HM Treasury Green Book
#' guidance: the kinked Social Time Preference Rate (STPR), discount factors,
#' net present value, equivalent annual cost, and GDP-deflator rebasing.
#' Pure computation, no network access. [gb_data_versions()] gives the source
#' and date of every bundled parameter table.
#'
#' @keywords internal
"_PACKAGE"

# cli's cli_abort(), cli_warn() and cli_inform() call rlang, which cli only suggests
#' @importFrom cli cli_abort cli_inform cli_warn cli_text cli_h1
#' @importFrom rlang abort
#' @importFrom stats median
#' @importFrom utils read.csv
NULL
