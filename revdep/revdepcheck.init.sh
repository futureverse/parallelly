#! /usr/bin/env bash

## Missing or outdated LaTeX packages
false && R --quiet --no-save <<EOF
    tinytex::install_tinytex(force = TRUE)
    message("TeX root: ", tinytex::tinytex_root())
    tinytex::tlmgr_update()

    # R package ctsem
    tinytex::tlmgr_install(c(
      "apacite",
      "babel-english",
      "caption",
      "csquotes",
      "mathtools",
      "preprint",
      "preview"
    ))

    # R package WeightedCluster
    tinytex::tlmgr_install(c(
      "ae",
      "babel-french",
      "ntgclass",
      "pgf",
      "textpos"
    ))
EOF

## Non-default system dependencies
if command -v module &> /dev/null; then
    module try-load CBI htslib  ## iscream
fi    


## ---------------------------------------------------------------------
## Phase 1
## ---------------------------------------------------------------------

## Add packages to check
revdep/run.R --add-children

## Drop packages failing on CRAN (2026-04-16)
# revdep/run.R --rm fmeffects

## Drop packages no longer on CRAN (2026-03-07)
# revdep/run.R --rm ...

## Drop packages failing on Bioconductor (2026-09-24)
revdep/run.R --rm decoupleR

## Missing tools
revdep/run.R --rm proffer  # requires 'RProtoBuf' -> ProtoBuf library

## Errors for unknown reason
## 'iscream' fails with "error in evaluating the argument 'obj' in selecting a method
## for function 'unname': 'file_test("-x", bin)' is not TRUE" despite having 'tabix'
## on the PATH /2026-03-13 
revdep/run.R --rm iscream

## Too many threads
pkgs_threads=(COTAN)
if [[ ${#pkgs_threads[@]} -gt 0 ]]; then
    revdep/run.R --rm "${pkgs_threads[@]}"
fi

## Too many cores due to detectCores
pkgs_detectCores=()
if [[ ${#pkgs_detectCores[@]} -gt 0 ]]; then
    revdep/run.R --rm "${pkgs_detectCores[@]}"
fi

## Too many cores /2026-04-16
## FIXME: Some of these package should be moved to 'pkgs_treads'
pkgs_cores=(gtfs2emis gtfs2gps rtemis simIDM)
if [[ ${#pkgs_cores[@]} -gt 0 ]]; then
    revdep/run.R --rm "${pkgs_cores[@]}"
fi

## Requires sequential processing due to clashes, e.g. port and cache
pkgs_seq=(aramappings SimDesign TSEAL)
if [[ ${#pkgs_seq[@]} -gt 0 ]]; then
    revdep/run.R --rm "${pkgs_seq[@]}"
fi

## Run revdep check
revdep/run.R


## ---------------------------------------------------------------------
## Phase 2
## ---------------------------------------------------------------------
## Set: Too many cores
if [[ ${#pkgs_cores[@]} -gt 0 ]]; then
    revdep/run.R --add "${pkgs_cores[@]}"
    OMP_NUM_THREADS=4 NSLOTS=4 revdep/run.R
fi    

## Set: Too many threads
if [[ ${#pkgs_threads[@]} -gt 0 ]]; then
    revdep/run.R --add "${pkgs_threads[@]}"
    OMP_NUM_THREADS=4 revdep/run.R
fi

## Sequential
revdep/run.R --add "${pkgs_seq[@]}"
if [[ ${#pkgs_seq[@]} -gt 0 ]]; then
    R_REVDEPCHECK_NUM_WORKERS=1 NSLOTS=1 revdep/run.R
fi
