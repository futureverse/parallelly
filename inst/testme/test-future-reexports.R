#' @tags future-reexports

message("*** future re-exports ...")

future_reexport_defunct_package <- parallelly:::future_reexport_defunct_package
known_packages <- parallelly:::future_reexport_known_packages

## All known versions must be valid package versions
stopifnot(
  is.character(known_packages),
  !anyNA(known_packages),
  !is.null(names(known_packages)),
  !anyDuplicated(names(known_packages))
)
invisible(package_version(known_packages))

oenv <- Sys.getenv("_R_CHECK_PACKAGE_NAME_", NA_character_)

## Environment whose top-level environment is the 'parallelly' namespace
ns <- getNamespace("parallelly")
version <- getNamespaceVersion(ns)[[1]]
envir <- new.env(parent = ns)

message("- future_reexport_defunct_package() ...")

Sys.unsetenv("_R_CHECK_PACKAGE_NAME_")
pkg <- future_reexport_defunct_package(envir, known = c(parallelly = "0.0.1"))
stopifnot(is.null(pkg))

Sys.setenv("_R_CHECK_PACKAGE_NAME_" = "parallelly")
pkg <- future_reexport_defunct_package(envir, known = c(parallelly = "0.0.1"))
str(pkg)
stopifnot(
  identical(as.character(pkg), "parallelly"),
  identical(attr(pkg, "version"), version),
  identical(attr(pkg, "last"), "0.0.1")
)

## Not newer than the recorded version
pkg <- future_reexport_defunct_package(envir, known = c(parallelly = version))
stopifnot(is.null(pkg))

## Not a known package
pkg <- future_reexport_defunct_package(envir, known = c(foo = "0.0.1"))
stopifnot(is.null(pkg))

## Called from another package than the one being checked
Sys.setenv("_R_CHECK_PACKAGE_NAME_" = "tools")
pkg <- future_reexport_defunct_package(envir, known = c(parallelly = "0.0.1", tools = "0.0.1"))
stopifnot(is.null(pkg))

## Not called from a package
Sys.setenv("_R_CHECK_PACKAGE_NAME_" = "parallelly")
pkg <- future_reexport_defunct_package(globalenv(), known = c(parallelly = "0.0.1"))
stopifnot(is.null(pkg))


message("- future::availableCores() from a known package ...")

## Emulate future::availableCores(), without depending on 'future'
envir[["::"]] <- function(pkg, name) {
  get(as.character(substitute(name)), envir = getNamespace("parallelly"), mode = "function")
}
expr <- quote(future::availableCores())

set_known <- function(value) {
  utils::assignInNamespace("future_reexport_known_packages", value, ns = "parallelly")
}

## A newer version than the known one is checked => defunct
set_known(c(parallelly = "0.0.1"))
Sys.setenv("_R_CHECK_PACKAGE_NAME_" = "parallelly")
res <- tryCatch(eval(expr, envir = envir), error = identity)
print(res)
stopifnot(inherits(res, "error"), grepl("defunct", conditionMessage(res)))

## ... unless option 'parallelly.future.reexports' is set
options(parallelly.future.reexports = "ignore")
n <- eval(expr, envir = envir)
stopifnot(is.numeric(n))
options(parallelly.future.reexports = NULL)

## Not during 'R CMD check' of the package => deprecated
Sys.unsetenv("_R_CHECK_PACKAGE_NAME_")
res <- tryCatch(eval(expr, envir = envir), warning = identity)
print(res)
stopifnot(inherits(res, "warning"), grepl("deprecated", conditionMessage(res)))

## The known version is checked => deprecated
## (call via local() to avoid a repeated warning being skipped)
set_known(c(parallelly = version))
Sys.setenv("_R_CHECK_PACKAGE_NAME_" = "parallelly")
res <- tryCatch(local(eval(expr, envir = envir)), warning = identity)
print(res)
stopifnot(inherits(res, "warning"), grepl("deprecated", conditionMessage(res)))

set_known(known_packages)

if (is.na(oenv)) {
  Sys.unsetenv("_R_CHECK_PACKAGE_NAME_")
} else {
  Sys.setenv("_R_CHECK_PACKAGE_NAME_" = oenv)
}

message("*** future re-exports ... DONE")
