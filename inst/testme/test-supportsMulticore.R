library(parallelly)

message("*** supportsMulticore() ...")

## Test supportsMulticore()
message("- supportsMulticore() ...")
res <- supportsMulticore()
print(res)
stopifnot(is.logical(res))

options(parallelly.fork.enable = TRUE)
res <- supportsMulticore()
print(res)
stopifnot(
  if (.Platform[["OS.type"]] == "windows") isFALSE(res) else isTRUE(res)
)
options(parallelly.fork.enable = NULL)

options(parallelly.fork.enable = FALSE)
res <- supportsMulticore()
print(res)
stopifnot(isFALSE(res))
options(parallelly.fork.enable = NULL)

Sys.setenv(R_PARALLELLY_FORK_ENABLE = "true")
res <- supportsMulticore()
print(res)
stopifnot(
  if (.Platform[["OS.type"]] == "windows") isFALSE(res) else isTRUE(res)
)

Sys.unsetenv("R_PARALLELLY_FORK_ENABLE")
message("- supportsMulticore() ... DONE")


## Test supportsMulticoreAndRStudio()
message("- supportsMulticoreAndRStudio() ...")

## When not in RStudio
res <- supportsMulticoreAndRStudio()
print(res)
stopifnot(isTRUE(res))


## When in RStudio Console (not supported)
Sys.setenv(RSTUDIO = "1")
res <- supportsMulticoreAndRStudio()
print(res)
stopifnot(isFALSE(res))
Sys.unsetenv("RSTUDIO")

## When in RStudio Terminal (supported)
Sys.setenv(RSTUDIO = "1")
Sys.setenv(RSTUDIO_TERM = "1")
res <- supportsMulticoreAndRStudio()
print(res)
stopifnot(isTRUE(res))

opts <- options(parallelly.supportsMulticore.disableOn = "rstudio_terminal")
res <- supportsMulticoreAndRStudio()
print(res)
stopifnot(isFALSE(res))
options(opts)

Sys.unsetenv("RSTUDIO")
Sys.unsetenv("RSTUDIO_TERM")

## Quiet warning
options(parallelly.supportsMulticore.unstable = "quiet")
Sys.setenv(RSTUDIO = "1")
res <- supportsMulticoreAndRStudio()
print(res)
stopifnot(isFALSE(res))
Sys.unsetenv("RSTUDIO")
options(parallelly.supportsMulticore.unstable = NULL)

message("- supportsMulticoreAndRStudio() ... DONE")


message("- Documentation mentions security considerations for PSOCK and FORK clusters ...")
use_local_man <- utils::file_test("-d", "man") &&
  utils::file_test("-f", "DESCRIPTION") &&
  identical(unname(read.dcf("DESCRIPTION", fields = "Package")[1L, 1L]), "parallelly")
db <- if (use_local_man) tools::Rd_db(dir = ".") else tools::Rd_db("parallelly")
for (name in c("makeClusterPSOCK.Rd", "supportsMulticore.Rd")) {
  rd <- db[[name]]
  stopifnot(!is.null(rd))
  issues <- tools::checkRd(rd)
  if (length(issues) > 0L) stop(paste(issues, collapse = "\n"))
  txt <- paste(utils::capture.output(
    tools::Rd2txt(rd, options = list(underline_titles = FALSE))
  ), collapse = "\n")
  stopifnot(
    grepl("Security", txt, ignore.case = TRUE),
    grepl("authentication", txt, ignore.case = TRUE),
    grepl("man-in-the-middle", txt, ignore.case = TRUE),
    grepl("INADDR_ANY", txt, fixed = TRUE),
    grepl("firewall", txt, ignore.case = TRUE),
    grepl("FORK", txt, fixed = TRUE)
  )
  if (name == "makeClusterPSOCK.Rd") {
    stopifnot(
      grepl("Connection timeout", txt, fixed = TRUE),
      grepl("setup_strategy", txt, fixed = TRUE)
    )
  }
}
message("- Documentation mentions security considerations for PSOCK and FORK clusters ... DONE")


message("*** supportsMulticore() ... DONE")
