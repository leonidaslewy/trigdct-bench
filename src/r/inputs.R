# Generates the input signals and images (skill numerical-accuracy).
# Usage: Rscript src/r/inputs.R  (from the repository root)
seed <- 20261107L
set.seed(seed)

suppressPackageStartupMessages(library(tidyverse))

sizes <- c(8L, 64L, 256L)
fmt <- function(x) sprintf("%.17g", x)

# 1D signals --------------------------------------------------------------
dir.create("data/inputs", recursive = TRUE, showWarnings = FALSE)

make_signals <- function(n_size) {
  idx <- seq_len(n_size) - 1L
  tibble(
    signal = rep(c("impulse", "sine", "noise"), each = n_size),
    index = rep(idx, times = 3L),
    value = c(
      as.numeric(idx == 0L),
      sin(2 * pi * 3 * idx / n_size),
      runif(n_size, min = -1, max = 1)
    )
  )
}

# Generated in the order 8, 64, 256 so the noise draws are reproducible.
for (n_size in sizes) {
  make_signals(n_size) |>
    mutate(value = fmt(value), seed = seed) |>
    write_csv(sprintf("data/inputs/signals_n%d.csv", n_size))
}

# Images ------------------------------------------------------------------
dir.create("data/inputs/images", recursive = TRUE, showWarnings = FALSE)

resolutions <- list("480p" = c(width = 848L, height = 480L), "720p" = c(width = 1280L, height = 720L))
checker_side <- 40L

round_half_up <- function(x) floor(x + 0.5)

make_image <- function(name, width, height) {
  r <- matrix(seq_len(height) - 1L, nrow = height, ncol = width)
  c <- matrix(seq_len(width) - 1L, nrow = height, ncol = width, byrow = TRUE)
  v <- switch(name,
    gradient = round_half_up(255 * (r / (height - 1) + c / (width - 1)) / 2),
    checker = ifelse((r %/% checker_side + c %/% checker_side) %% 2L == 0L, 255, 0),
    disk = ifelse((r - (height - 1) / 2)^2 + (c - (width - 1) / 2)^2 <= (height / 3)^2, 255, 0)
  )
  stopifnot(all(v >= 0 & v <= 255), all(v == round(v)))
  v
}

# Binary PGM (P5), 8 bits, rows from top to bottom.
write_pgm <- function(v, path) {
  con <- file(path, "wb")
  on.exit(close(con))
  writeChar(sprintf("P5\n%d %d\n255\n", ncol(v), nrow(v)), con, eos = NULL)
  writeBin(as.raw(as.vector(t(v))), con)
}

for (name in c("gradient", "checker", "disk")) {
  for (res in names(resolutions)) {
    dims <- resolutions[[res]]
    make_image(name, dims[["width"]], dims[["height"]]) |>
      write_pgm(sprintf("data/inputs/images/%s-%s.pgm", name, res))
  }
}
