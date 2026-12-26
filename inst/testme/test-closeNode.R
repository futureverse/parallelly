library(parallelly)

message("*** Cluster nodes with already closed connections ...")

## R reuses the indices of closed connections. Assert that a connection that
## has the same index as an already closed connection of a cluster node is
## neither closed nor written to.

closeNode <- parallelly:::importParallel("closeNode")

## Call fcn() while another connection has connection index 'index'
with_reused_index <- function(index, fcn) {
  files <- character(0L)
  cons <- list()
  on.exit({
    for (con in cons) if (isConnectionValid(con)) close(con)
    unlink(files)
  })
  
  repeat {
    file <- tempfile()
    con <- file(file, open = "wb")
    files <- c(files, file)
    cons <- c(cons, list(con))
    if (as.integer(con) >= index) break
  }
  stopifnot(as.integer(con) == index)

  res <- tryCatch(fcn(), error = identity)

  for (con in cons) {
    stopifnot(isConnectionValid(con))
    close(con)
  }
  stopifnot(all(file.size(files) == 0))
  res
}

for (useXDR in c(FALSE, TRUE)) {
  message(sprintf("- useXDR = %s", useXDR))

  cl <- makeClusterPSOCK(1L, useXDR = useXDR, autoStop = FALSE)
  node <- cl[[1]]
  index <- as.integer(node[["con"]])

  ## A working cluster is not affected
  stopifnot(identical(parallel::clusterEvalQ(cl, 42L), list(42L)))

  parallel::stopCluster(cl)
  stopifnot(!isConnectionValid(node[["con"]]))

  message("  - closeNode()")
  closeNode(node)
  res <- with_reused_index(index, function() closeNode(node))
  stopifnot(!inherits(res, "error"))

  message("  - stopCluster()")
  res <- tryCatch(parallel::stopCluster(cl), error = identity)
  stopifnot(inherits(res, "error"))
  res <- with_reused_index(index, function() parallel::stopCluster(cl))
  print(res)
  stopifnot(
    inherits(res, "error"),
    grepl("invalid connection", conditionMessage(res))
  )
}

## Skip on MS Windows, because terminated workers leave temporary files behind
if (!on_windows) {
  message("- killNode()")
  cl <- makeClusterPSOCK(1L, autoStop = FALSE)
  node <- cl[[1]]
  index <- as.integer(node[["con"]])
  ## The connection is closed, but the worker is still running, because
  ## it is busy
  sendCall <- parallelly:::importParallel("sendCall")
  sendCall(node, Sys.sleep, list(30))
  close(node[["con"]])
  res <- with_reused_index(index, function() killNode(node))
  print(res)
  stopifnot(isTRUE(res))
}

message("*** Cluster nodes with already closed connections ... DONE")
