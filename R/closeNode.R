## R reuses the indices of closed connections. This means that the connection
## of a cluster node that has already been closed might refer to a completely
## different connection, which must be neither closed nor written to. The
## 'parallel' methods for socket nodes do not protect against this.

closeNode.RichSOCKnode <- function(node) {
  con <- node[["con"]]
  ## Already closed?
  if (inherits(con, "connection") && !isConnectionValid(con)) {
    return(invisible(NULL))
  }
  NextMethod()
}


#' @rawNamespace if (getRversion() >= "4.4") importFrom(parallel,sendData)
#' @rawNamespace if (getRversion() >= "4.4") S3method(sendData,RichSOCKnode)
sendData.RichSOCKnode <- function(node, data) {
  con <- node[["con"]]
  if (inherits(con, "connection")) {
    valid <- isConnectionValid(con)
    if (!valid) stop("invalid connection: ", attr(valid, "reason"))
  }
  NextMethod()
}


## The generic function closeNode() is an internal function of the 'parallel'
## package, and so is sendData() in R (< 4.4.0). Because of this, their methods
## have to be registered when the package is loaded.
registerNodeMethods <- function() {
  ns <- getNamespace("parallel")
  methods <- list(closeNode = closeNode.RichSOCKnode)
  if (getRversion() < "4.4") {
    methods[["sendData"]] <- sendData.RichSOCKnode
  }
  for (name in names(methods)) {
    if (exists(name, mode = "function", envir = ns, inherits = FALSE)) {
      registerS3method(name, "RichSOCKnode", methods[[name]], envir = ns)
    }
  }
}
