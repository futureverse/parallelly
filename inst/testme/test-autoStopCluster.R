library(parallelly)

message("*** autoStopCluster() ...")

## Test with debug = FALSE
cl <- makeClusterPSOCK(1L)
print(cl)
cl <- autoStopCluster(cl)
print(cl)
stopifnot(!is.null(attr(cl, "gcMe")))

## Test that it doesn't add a second finalizer
cl <- autoStopCluster(cl)
print(cl)
stopifnot(!is.null(attr(cl, "gcMe")))

rm(list = "cl")
gc()


## Test with debug = TRUE
## Capture output from finalizer
f <- tempfile()
con <- file(f, open = "w")
sink(con, type = "message")
cl <- makeClusterPSOCK(1L)

opts <- options(parallelly.debug = TRUE)
cl <- autoStopCluster(cl, debug = TRUE)
rm(list = "cl")
gc()
sink(type = "message")
close(con)
output <- readLines(f, warn = FALSE)
unlink(f)
print(output)
options(opts)

stopifnot(any(grepl("Finalizing cluster", output)))


## The finalizer of an already stopped cluster must not touch connections
## that have since been given the same connection index
message("- stale connection indices")
cl <- makeClusterPSOCK(1L, autoStop = TRUE)
index <- as.integer(cl[[1]][["con"]])
parallel::stopCluster(cl)

## Open files until one of them gets the index of the stopped node
files <- character(0L)
cons <- list()
repeat {
  file <- tempfile()
  con <- file(file, open = "wb")
  files <- c(files, file)
  cons <- c(cons, list(con))
  if (as.integer(con) >= index) break
}
rm(list = "cl")
invisible(gc())
for (con in cons) close(con)
stopifnot(all(file.size(files) == 0))
unlink(files)


## Nodes that are still running are stopped, also when others already are
message("- partly stopped cluster")
cl <- makeClusterPSOCK(2L, autoStop = TRUE)
con <- cl[[2]][["con"]]
parallel::stopCluster(cl[1])
stopifnot(isConnectionValid(con))
rm(list = "cl")
invisible(gc())
stopifnot(!isConnectionValid(con))


message("*** autoStopCluster() ... DONE")
