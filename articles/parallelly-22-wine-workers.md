# Parallel Workers Running MS Windows via Wine

## Introduction

This vignette shows how to set up parallel workers running R for MS
Windows via Wine (<https://www.winehq.org/>) on Linux and macOS. This
can be useful when we need to run R code or call R packages that work
only on MS Windows.

The below instructions assume that you already have Wine installed. They
have been verified with Wine 11.0.

### Install R for MS Windows 11

To install R for MS Windows in Wine, first configure Wine to use Windows
11;

``` sh
$ winecfg /v win11
$ winecfg /v
win11
```

Then, install [R for
Windows](https://cran.r-project.org/bin/windows/base/) in Wine, by:

``` sh
$ wget https://cran.r-project.org/bin/windows/base/R-4.6.2-win.exe
$ wine R-4.6.2-win.exe /SILENT
```

Finally, verify that R is available in Wine;

``` sh
$ wine "C:/Program Files/R/R-4.6.2/bin/x64/Rscript.exe" --version
...
Rscript (R) version 4.6.2 (2026-10-29)
```

## Examples

### Example: Parallel workers running MS Windows via Wine

This example shows how to launch one worker running in Wine for Linux on
the local machine.

\
`cl`` ``<-`` `[`makeClusterPSOCK`](https://parallelly.futureverse.org/reference/makeClusterPSOCK.md)`(`\
`  ``1L``,`\
`  rscript ``=`` `[`c`](https://rdrr.io/r/base/c.html)`(`\
`    ``## Silence Wine warnings`\
`    ``"WINEDEBUG=fixme-all"``,`\
`    ``"LC_ALL=en_US.UTF-8"``,`\
`    ``## Don't pass LC_* and R_LIBS* environments from host to Wine`\
`    `[`sprintf`](https://rdrr.io/r/base/sprintf.html)`(``"%s="``, `[`grep`](https://rdrr.io/r/base/grep.html)`(``"^(LC_|R_LIBS)"``, `[`names`](https://rdrr.io/r/base/names.html)`(`[`Sys.getenv`](https://rdrr.io/r/base/Sys.getenv.html)`(``)``)``, value ``=`` ``TRUE``)``)``,`\
`    ``"wine"``,`\
`    ``"C:/Program Files/R/R-4.6.2/bin/x64/Rscript.exe"`\
`  ``)`\
`)`\
[`print`](https://rdrr.io/r/base/print.html)`(``cl``)`\
`#> Socket cluster with 1 node on host 'localhost'`\
`#> (R version 4.6.2 (2026-10-29 ucrt), platform x86_64-w64-mingw32)`

### Example: Installing packages in Wine

We can install R packages as usual, e.g.

\
`void`` ``<-`` ``parallel``::`[`clusterEvalQ`](https://rdrr.io/r/parallel/clusterApply.html)`(``cl``[``1``]``, ``{`` `\
`  `[`chooseCRANmirror`](https://rdrr.io/r/utils/chooseCRANmirror.html)`(``ind ``=`` ``1L``)`` `\
`  `[`install.packages`](https://rdrr.io/r/utils/install.packages.html)`(``"future"``)`\
`}``)`

## Appendix

### Using a personal package library in Wine

When using Wine, the system package library - the last one reported by
[`.libPaths()`](https://rdrr.io/r/base/libPaths.html) - is owned by the
users that installed R in Wine. This means that is *not* write protected
for most users and any package can be installed there.

Sometimes its preferred to install packages to a personal package
library. To do this, all we have to do is pre-create the personal
package library in Wine. This can be done as:

\
`void`` ``<-`` ``parallel``::`[`clusterEvalQ`](https://rdrr.io/r/parallel/clusterApply.html)`(``cl``[``1``]``, ``{`` `\
`  `[`dir.create`](https://rdrr.io/r/base/files2.html)`(`[`Sys.getenv`](https://rdrr.io/r/base/Sys.getenv.html)`(``"R_LIBS_USER"``)``, recursive ``=`` ``TRUE``)`` `\
`}``)`

To validate that the personal package library exists, *restart the
cluster*. Then call:

``` r
parallel::clusterEvalQ(cl[1], { .libPaths() })
[1] "C:/users/alice/AppData/Local/R/win-library/4.6"
[2] "C:/PROG~FBU/R/R-46~QPJ.2/library"
```

The first directory is the personal package library.

### Wine and R warnings

It might be that Wine produces warnings like:

```plain
0128:fixme:font:find_matching_face Untranslated charset 255
```

and R for Windows produces a warning on:

```plain
During startup - Warning message:
Using locale code page other than 65001 ("UTF-8") may cause problems.
```

These are typically harmless. Environment variable setting
`WINEDEBUG=fixme-all` should take care of the first one, and
`LC_ALL=en_US.UTF-8` the second one.

### Windows-only CRAN packages

A small number of the CRAN packages install only on MS Windows. Here is
how to see which they are:

\
`db`` ``<-`` `[`read.dcf`](https://rdrr.io/r/base/dcf.html)`(`[`url`](https://rdrr.io/r/base/connections.html)`(``"https://cran.r-project.org/src/contrib/PACKAGES"``)``)`\
`db`` ``<-`` `[`as.data.frame`](https://rdrr.io/r/base/as.data.frame.html)`(``db``)`\
`win_only`` ``<-`` `[`subset`](https://rdrr.io/r/base/subset.html)`(``db``, ``OS_type`` ``==`` ``"windows"``)`\
[`print`](https://rdrr.io/r/base/print.html)`(``win_only``$``Package``)`

As of 2026-12-21, this outputs:

``` r
 [1] "BiplotGUI"         "blatr"             "excel.link" 
 [4] "hespdiv"           "KeyboardSimulator" "MDSGUI"
 [7] "MediaNews"         "R2PPT"             "R2wd"
[10] "RDesk"             "rFUSION"           "RWinEdt"
[13] "spectrino"         "taskscheduleR"     "winpipe"
```
