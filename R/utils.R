
isFALSE <- function(x) {
  is.logical(x) && length(x) == 1L && !is.na(x) && !x
}

stop_if_not <- function(...) {
  res <- list(...)
  for (ii in 1L:length(res)) {
    res_ii <- .subset2(res, ii)
    if (length(res_ii) != 1L || is.na(res_ii) || !res_ii) {
        mc <- match.call()
        call <- deparse(mc[[ii + 1]], width.cutoff = 60L)
        if (length(call) > 1L) call <- paste(call[1L], "....")
        stopf("%s is not TRUE", sQuote(call), call. = FALSE, domain = NA)
    }
  }
  
  NULL
}

## From R.utils 2.0.2 (2015-05-23)
hpaste <- function(..., sep = "", collapse = ", ", lastCollapse = NULL, maxHead = if (missing(lastCollapse)) 3 else Inf, maxTail = if (is.finite(maxHead)) 1 else Inf, abbreviate = "...") {
  if (is.null(lastCollapse)) lastCollapse <- collapse

  # Build vector 'x'
  x <- paste(..., sep = sep)
  n <- length(x)

  # Nothing todo?
  if (n == 0) return(x)
  if (is.null(collapse)) return(x)

  # Abbreviate?
  if (n > maxHead + maxTail + 1) {
    head <- x[seq_len(maxHead)]
    tail <- rev(rev(x)[seq_len(maxTail)])
    x <- c(head, abbreviate, tail)
    n <- length(x)
  }

  if (!is.null(collapse) && n > 1) {
    if (lastCollapse == collapse) {
      x <- paste(x, collapse = collapse)
    } else {
      xT <- paste(x[1:(n-1)], collapse = collapse)
      x <- paste(xT, x[n], sep = lastCollapse)
    }
  }

  x
} # hpaste()


trim <- function(s) {
  sub("[\t\n\f\r ]+$", "", sub("^[\t\n\f\r ]+", "", s))
} # trim()


## From R.utils 2.7.0 (2018-08-26)
queryRCmdCheck <- function(...) {
  evidences <- list()

  # Command line arguments
  args <- commandArgs()

  evidences[["vanilla"]] <- is.element("--vanilla", args)

  # Check the working directory
  pwd <- getwd()
  dirname <- basename(pwd)
  parent <- basename(dirname(pwd))
  pattern <- ".+[.]Rcheck$"

  # Is 'R CMD check' checking tests?
  evidences[["tests"]] <- (
    grepl(pattern, parent) && grepl("^tests(|_.*)$", dirname)
  )

  # Is the current working directory as expected?
  evidences[["pwd"]] <- (evidences[["tests"]] || grepl(pattern, dirname))

  # Is 'R CMD check' checking examples?
  evidences[["examples"]] <- is.element("CheckExEnv", search())
  
  # SPECIAL: win-builder?
  evidences[["win-builder"]] <- (.Platform[["OS.type"]] == "windows" && grepl("Rterm[.]exe$", args[1]))

  if (evidences[["win-builder"]]) {
    n <- length(args)
    if (all(c("--no-save", "--no-restore", "--no-site-file", "--no-init-file") %in% args)) {
      evidences[["vanilla"]] <- TRUE
    }

    if (grepl(pattern, parent)) {
      evidences[["pwd"]] <- TRUE
    }
  }

  if (!evidences$vanilla || !evidences$pwd) {
    res <- "notRunning"
  } else if (evidences$tests) {
    res <- "checkingTests"
  } else if (evidences$examples) {
    res <- "checkingExamples"
  } else {
    res <- "notRunning"
  }

  attr(res, "evidences") <- evidences
  
  res
}

inRCmdCheck <- function() { queryRCmdCheck() != "notRunning" }

inRCmdVignette <- function() {
  r_cmd <- Sys.getenv("R_CMD", NA_character_)
  if (is.na(r_cmd)) return(FALSE)
  args <- commandArgs()
  if (length(args) != 6) return(FALSE)
  truth <- c(r_cmd, "--no-echo", "--no-restore", "--vanilla", "-e", "tools::buildVignettes(dir~+~=~+~'.',~+~tangle~+~=~+~TRUE)")
  all(args == truth)
}

commaq <- function(x, sep = ", ") paste(sQuote(x), collapse = sep)


# Assert that 'Rscript --version' can be called and works
#' @importFrom utils file_test
assert_system_is_supported <- local({
  results <- list()

  ## utils::osVersion is only available in R (>= 3.5.0)
  osVersion <- function() {
    ns <- getNamespace("utils")
    if (exists("osVersion", envir = ns, inherits = TRUE)) {
      osVersion <- get("osVersion", envir = ns, inherits = TRUE)
      osVersion
    } else {
      "<unknown operating system>"
    }
  }
  
  function(method = "Rscript --version") {
    method <- match.arg(method)
    result <- results[[method]]
    if (is.logical(result)) return(result)
    
    if (method == "Rscript --version") {
      bin <- "Rscript"
      if (.Platform[["OS.type"]] == "windows") bin <- sprintf("%s.exe", bin)
      bin <- file.path(R.home("bin"), bin)
      if (!file_test("-f", bin)) {
        stop(sprintf("[INTERNAL ERROR]: %s:::assert_system_is_supported(method = \"%s\") failed, because file %s does not exists", .packageName, method, sQuote(bin)))
      } else if (!file_test("-x", bin)) {
        stop(sprintf("[INTERNAL ERROR]: %s:::assert_system_is_supported(method = \"%s\") failed, because %s is not an executable file", .packageName, method, sQuote(bin)))
      }
      
      out <- system2(bin, args = "--version", stdout = TRUE, stderr = TRUE)
      status <- attr(out, "status")
      if (!is.null(status)) {
        errmsg <- paste(c(attr(out, "errmsg"), ""), collapse = "")
        stop(sprintf("The assertion test that system2(\"%s\", args = \"--version\", stdout = TRUE) works on your system (R %s on platform %s and %s) failed with a non-zero exit code (%s). It might be that your account or operating system does not allow this. The captured output was %s and the reported error was %s", bin, getRversion(), R.version$platform, osVersion(), status, sQuote(out), sQuote(errmsg)))
      }

      if (!grepl(getRversion(), out, fixed = TRUE)) {
        stop(sprintf("[INTERNAL ERROR]: %s:::assert_system_is_supported(method = \"%s\") failed, because the output of %s does not contain the expected R version (%s): %s", .packageName, sQuote(method), sQuote(method), getRversion(), sQuote(out)))
      }
    }
    
    results[[method]] <<- TRUE
    
    TRUE
  }
})

## Below are CRAN packages that are known to call future::availableCores(),
## future::availableWorkers(), future::makeClusterPSOCK(), or
## future::supportsMulticore() in their package code. When 'R CMD check' is
## run on a newer version of one of these packages, such calls produce a
## defunct error in order to force use of 'parallelly' versions.
##
## IMPORTANT: Refresh the versions from tools::CRAN_package_db() right
## before submitting 'parallelly' to CRAN.  If a package listed here has
## been released with a newer version that still calls future::<fcn>(),
## it would produce an error in its CRAN checks and in the reverse-
## dependency checks of 'parallelly'.
##
## Last updated: 2026-12-02
future_reexport_known_packages <- c(
  ## future::availableCores()
  ARPALData              = "2.0.1",
  BatchGetSymbols        = "2.6.4",
  blavaan                = "0.6-1",
  deseats                = "1.1.3",
  elevatr                = "0.99.1",
  esemifar               = "2.0.2",
  fEGarch                = "1.0.7",
  genBaRcode             = "1.2.8",
  gloBFPr                = "2.0.0",
  heterogen              = "1.2.33",
  highMLR                = "1.0.1",
  LipidMS                = "3.1.3",
  LLMR                   = "0.9.0",
  metaGE                 = "1.2.2",
  nflseedR               = "2.0.2",
  POMADE                 = "0.2.1",
  R4GoodPersonalFinances = "1.2.0",
  readsdr                = "0.3.0",
  SemNetCleaner          = "2.0.0",
  skpr                   = "1.9.2",
  SmoothPLS              = "0.1.5",
  smoots                 = "1.1.5",
  startR                 = "3.0.0",
  TriDimRegression       = "1.0.3",
  VIM                    = "7.3.1",
  xpect                  = "1.2",
  ## future::makeClusterPSOCK()
  eatRep                 = "0.15.3",
  ## future::supportsMulticore()
  BayesFBHborrow         = "2.0.22",
  GeoModels              = "2.3.0",
  LandComp               = "0.0.5",
  polarisR               = "0.1.4",
  WMAP                   = "1.3.2"
)

## Returns the name of the package calling future::<fcn>(), if that is a
## package in 'known' that is currently being checked by 'R CMD check' and
## whose version is newer than the one in 'known'.  Otherwise, NULL.
future_reexport_defunct_package <- function(envir, known = future_reexport_known_packages) {
  pkg <- Sys.getenv("_R_CHECK_PACKAGE_NAME_", "")
  if (!nzchar(pkg)) return(NULL)
  if (!is.element(pkg, names(known))) return(NULL)
  last <- known[[pkg]]
  ns <- topenv(envir)
  if (!isNamespace(ns)) return(NULL)
  if (!identical(getNamespaceName(ns)[[1]], pkg)) return(NULL)
  version <- getNamespaceVersion(ns)[[1]]
  if (package_version(version) <= package_version(last)) return(NULL)
  structure(pkg, version = version, last = last)
}

warn_future_reexport_deprecation <- local({
  already_warned <- new.env(parent = emptyenv())
  
  function(name) {
    action <- getOption2(sprintf("parallelly.future.reexports.%s", name), NULL)
    if (is.null(action)) {
      action <- getOption2("parallelly.future.reexports", NULL)
    }
    explicit <- !is.null(action)
    if (!explicit) action <- "deprecated"
    action <- match.arg(action, choices = c("deprecated", "defunct", "ignore"))
    if (action == "ignore") return()
  
    call <- sys.call(sys.parent())
    if (is.call(call) && is.call(call[[1]])) {
      env <- call[[1]]
      if (is.symbol(env[[1]]) && as.character(env[[1]]) %in% c("::", ":::") &&
          is.symbol(env[[2]]) && as.character(env[[2]]) == "future") {
        msg <- sprintf("future::%s() is deprecated. Please use the identical parallelly::%s() instead", name, name)

        ## Escalate to defunct for known packages, if a newer version than
        ## the one on CRAN is checked, unless an option is set explicitly
        if (!explicit) {
          defunct_pkg <- future_reexport_defunct_package(parent.frame(2L))
          if (!is.null(defunct_pkg)) {
            action <- "defunct"
            msg <- sprintf("future::%s() is defunct in %s %s, which is newer than %s %s on CRAN. Please use the identical parallelly::%s() instead", name, sQuote(defunct_pkg), attr(defunct_pkg, "version"), sQuote(defunct_pkg), attr(defunct_pkg, "last"), name)
          }
        }
        
        calls <- sys.calls()
        ## Drop the current warn_future_reexport_deprecation() call
        if (length(calls) > 0) calls <- calls[-length(calls)]
        
        if (length(calls) > 0) {
          for (kk in seq_along(calls)) {
            c <- calls[[kk]]
            if (kk < length(calls)) c <- c[1]
            c_str <- paste(deparse(c), collapse = " ")
            
            if (!grepl("::", c_str)) {
              pkg <- tryCatch({
                f <- sys.function(kk)
                if (is.function(f)) {
                  env <- environment(f)
                  if (isNamespace(env)) environmentName(env) else ""
                } else ""
              }, error = function(e) "")
              if (nzchar(pkg)) {
                c_str <- sprintf("%s::%s", pkg, c_str)
              }
            }
            
            calls[[kk]] <- c_str
          }
          calls <- paste(calls, collapse = " -> ")
          msg <- sprintf("%s [%s]", msg, calls)
        }
  
        if (action == "deprecated") {
          if (!is.null(already_warned[[msg]])) return()
          already_warned[[msg]] <- TRUE
          .Deprecated(msg = msg)
        } else if (action == "defunct") {
          .Defunct(msg = msg)
        }
      }
    }
  }
})
