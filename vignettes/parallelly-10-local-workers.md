<!--
%\VignetteIndexEntry{Parallel Workers on the Local Machine}
%\VignetteAuthor{Henrik Bengtsson}
%\VignetteKeyword{R}
%\VignetteKeyword{package}
%\VignetteKeyword{vignette}
%\VignetteEngine{parallelly::selfonly}
-->


# Introduction

This vignette illustrates how to launch parallel workers on the
current, local machine. This works the same on all operating systems
where R is supported, e.g. Linux, macOS, and MS Windows.


# Examples

## Example: Launching two parallel workers

The below illustrates how to launch a cluster of two parallel workers
on the current machine, run some basic calculations in parallel, and
then shut down the cluster.

```r
library(parallelly)
library(parallel)

cl <- makeClusterPSOCK(2)
print(cl)
#> Socket cluster with 2 nodes on host 'localhost' (R version 4.6.2
#> (2026-10-29), platform x86_64-pc-linux-gnu)

y <- parLapply(cl, X = 1:100, fun = sqrt)
y <- unlist(y)
z <- sum(y)
print(z)
#> [1] 671.4629

parallel::stopCluster(cl)
```

_Comment_: In the **parallel** package, a parallel worker is referred
to a parallel node, or short _node_, which is why we use the same term
in the **parallelly** package.


An alternative to specifying the _number_ of parallel workers is to
specify a character vector with that number of `"localhost"` entries,
e.g.

```r
cl <- makeClusterPSOCK(c("localhost", "localhost"))
```


## Example: Launching as many parallel workers as allotted

The `availableCores()` function will return the number of workers that
the system allows. It respects many common settings that control the
number of CPU cores that the current R process is allotted, e.g. R
options, environment variables, and CGroups settings. For details, see
`help("availableCores")`. For example,

```r
library(parallelly)
cl <- makeClusterPSOCK(availableCores())
print(cl)
#> Socket cluster with 8 nodes on host 'localhost' (R version 4.6.2
#> (2026-10-29), platform x86_64-pc-linux-gnu)
```


# Security considerations

Both PSOCK clusters (`makeClusterPSOCK()`, `parallel::makePSOCKcluster()`)
and FORK clusters (`parallel::makeCluster(..., type = "FORK")`,
`parallel::makeForkCluster()`) communicate between the parent R process
and the worker processes over unauthenticated, unencrypted TCP socket
connections. In R, the parent's listening server socket binds to all
network interfaces (`0.0.0.0` / `INADDR_ANY`) rather than only `localhost`.
Because no authentication is performed when establishing the connection,
there is room for eavesdropping, connection hijacking, and
man-in-the-middle attacks by other users or processes on shared,
multi-user machines as well as by other hosts on the network unless
blocked by a host firewall. Only use PSOCK and FORK clusters on trusted
machines and trusted networks (or firewall the listening port). See
`help("makeClusterPSOCK", package = "parallelly")` for further details.
