message("parallelly:::stealth_sample() ...")

# 1. Basic usage
set.seed(42)
oseed <- .GlobalEnv$.Random.seed
s1 <- stealth_sample(1:10, size = 5)
stopifnot(length(s1) == 5, identical(.GlobalEnv$.Random.seed, oseed))

set.seed(42)
oseed <- .GlobalEnv$.Random.seed
s2 <- sample(1:10, size = 5)
stopifnot(length(s2) == 5, !identical(.GlobalEnv$.Random.seed, oseed))
stopifnot(!identical(s1, s2)) # stealth_sample should produce different sequence for same seed due to internal set.seed

# 2. size = 0L case
x <- 1:10
s_empty <- stealth_sample(x, size = 0L)
stopifnot(length(s_empty) == 0L, identical(s_empty, x[integer(0)]))

# 3. length(x) == 1L case without error
# 3.1. size = 1L
x_single <- 5
s_single_1 <- stealth_sample(x_single, size = 1L)
stopifnot(length(s_single_1) == 1L, identical(s_single_1, x_single))

# 3.2. replace = TRUE, size > 1L
s_single_rep <- stealth_sample(x_single, size = 3L, replace = TRUE)
stopifnot(length(s_single_rep) == 3L, all(s_single_rep == x_single))

# 4. Error case: length(x) == 1L, replace = FALSE, size > 1L
res <- tryCatch({
  stealth_sample(5, size = 2L, replace = FALSE)
}, error = function(e) e)
stopifnot(inherits(res, "simpleError"), grepl("Cannot take a sample", res$message))

# 5. Verify that .Random.seed is preserved
set.seed(123)
oseed_before <- .GlobalEnv$.Random.seed
stealth_sample(1:10, size = 5)
oseed_after <- .GlobalEnv$.Random.seed
stopifnot(identical(oseed_before, oseed_after))

# 6. Without a pre-existing .Random.seed
if (".Random.seed" %in% ls(envir = .GlobalEnv, all.names = TRUE)) {
  rm(list = ".Random.seed", envir = .GlobalEnv, inherits = FALSE)
}
stopifnot(!(".Random.seed" %in% ls(envir = .GlobalEnv, all.names = TRUE)))
s_no_seed <- stealth_sample(1:10, size = 2L)
stopifnot(length(s_no_seed) == 2L, all(s_no_seed %in% 1:10))
stopifnot(!(".Random.seed" %in% ls(envir = .GlobalEnv, all.names = TRUE)))

message("parallelly:::stealth_sample() ... done")


stealth_sample.int <- parallelly:::stealth_sample.int

message("parallelly:::stealth_sample.int() ...")

# 1. size = 0L case
stopifnot(identical(stealth_sample.int(10L, size = 0L), integer(0L)))

# 2. n == 1L case
stopifnot(identical(stealth_sample.int(1L, size = 1L), 1L))
stopifnot(identical(stealth_sample.int(1L, size = 3L, replace = TRUE), rep(1L, times = 3L)))

# 3. Error case: n == 1L, replace = FALSE, size > 1L
res <- tryCatch({
  stealth_sample.int(1L, size = 3L, replace = FALSE)
}, error = function(e) e)
stopifnot(inherits(res, "simpleError"), grepl("Cannot take a sample", res$message))

# 4. Preserves .Random.seed and samples from 1:n
set.seed(42L)
seed0 <- .GlobalEnv[[".Random.seed"]]

x <- stealth_sample.int(10L)
stopifnot(length(x) == 10L, !anyDuplicated(x), all(sort(x) == 1:10))
stopifnot(identical(.GlobalEnv[[".Random.seed"]], seed0))

x <- stealth_sample.int(10L, size = 3L)
stopifnot(length(x) == 3L, all(x %in% 1:10))
stopifnot(identical(.GlobalEnv[[".Random.seed"]], seed0))

x <- stealth_sample.int(3L, size = 10L, replace = TRUE)
stopifnot(length(x) == 10L, all(x %in% 1:3))
stopifnot(identical(.GlobalEnv[[".Random.seed"]], seed0))

x <- replicate(5L, stealth_sample.int(.Machine[["integer.max"]], size = 1L))
stopifnot(length(x) == 5L, all(x >= 1L), all(x <= .Machine[["integer.max"]]), !all(x == .Machine[["integer.max"]]))
stopifnot(identical(.GlobalEnv[[".Random.seed"]], seed0))

# 5. Without a pre-existing .Random.seed
if (".Random.seed" %in% ls(envir = .GlobalEnv, all.names = TRUE)) {
  rm(list = ".Random.seed", envir = .GlobalEnv, inherits = FALSE)
}
stopifnot(!(".Random.seed" %in% ls(envir = .GlobalEnv, all.names = TRUE)))
x <- stealth_sample.int(10L, size = 2L)
stopifnot(length(x) == 2L, all(x %in% 1:10))
stopifnot(!(".Random.seed" %in% ls(envir = .GlobalEnv, all.names = TRUE)))

message("parallelly:::stealth_sample.int() ... done")
