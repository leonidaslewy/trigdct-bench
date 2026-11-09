# Shared code of the design scripts src/r/design-<type>.R (skill experiment-design).
suppressPackageStartupMessages({
  library(tidyverse)
  library(DoE.base)
})

impls <- c("libm", "taylor", "cordic", "lut", "bhaskara", "minimax")
sizes <- c(8, 64, 256)
design_columns <- c(
  "run_order", "mode", "impl", "func", "n", "signal", "image", "resolution", "replicate", "inner", "warmup",
  "env_pad", "design_seed"
)

replications_arg <- function() {
  r <- suppressWarnings(as.integer(commandArgs(trailingOnly = TRUE)[1]))
  if (is.na(r) || r < 1) stop("usage: Rscript src/r/design-<type>.R <replications>")
  r
}

# One randomized full factorial (DoE.base): every replicate is a block, randomized on its own. Returns the
# runs in execution order, with the replicate index.
factorial_runs <- function(mode, factors, replications, seed) {
  invisible(capture.output(
    d <- fac.design(factor.names = factors, replications = replications, randomize = TRUE, seed = seed)
  ))
  std_rp <- as.character(run.order(d)$run.no.std.rp)
  as_tibble(as.data.frame(d)[names(factors)]) |>
    mutate(across(everything(), as.character)) |>
    mutate(
      mode = mode,
      replicate = if (replications == 1) 1L else as.integer(sub("^.*\\.", "", std_rp))
    )
}

# inner per timed mode and N, from data/designs/inner.csv (make calibrate).
inner_table <- function() {
  path <- "data/designs/inner.csv"
  if (!file.exists(path)) stop("data/designs/inner.csv not found; run make calibrate first")
  utils::read.csv(path, colClasses = c(mode = "character", n = "character", inner = "integer"))[
    c("mode", "n", "inner")
  ]
}

# Adds the run order, env_pad and seed, and writes data/designs/<date>_<type>-r<R>.csv (never overwritten).
write_design <- function(runs, type, replications, seed) {
  path <- sprintf("data/designs/%s_%s-r%d.csv", format(Sys.Date()), type, replications)
  if (file.exists(path)) stop(path, " already exists; a design is never edited")
  set.seed(seed)
  out <- runs |>
    mutate(
      run_order = row_number(),
      env_pad = sample.int(4096L, n(), replace = TRUE) - 1L,
      design_seed = seed
    )
  for (col in setdiff(design_columns, names(out))) out[[col]] <- NA
  dir.create("data/designs", recursive = TRUE, showWarnings = FALSE)
  write_csv(out[design_columns], path, na = "")
  message("wrote ", path, " (", nrow(out), " runs)")
}
