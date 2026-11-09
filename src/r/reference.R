# Computes the 256-bit reference for sin/cos and for the 1D DCT (skill numerical-accuracy).
# Usage: Rscript src/r/reference.R  (from the repository root, after src/r/inputs.R)
suppressPackageStartupMessages({
  library(tidyverse)
  library(Rmpfr)
})

prec <- 256L
sizes <- c(8L, 64L, 256L)
fmt <- function(x) sprintf("%.17g", x)

# Splits a 256-bit value into a double pair: hi = value rounded to double, lo = (value - hi) rounded.
split_hi_lo <- function(x) {
  hi <- asNumeric(x)
  lo <- asNumeric(x - mpfr(hi, prec))
  list(hi = hi, lo = lo)
}

dir.create("data/reference", recursive = TRUE, showWarnings = FALSE)

for (n_size in sizes) {
  idx <- seq_len(n_size) - 1L

  # Trigonometric reference --------------------------------------------------
  # Angles in double with the same expression and evaluation order as dct_angle() in C:
  # M_PI * (2*n + 1) * k / (2.0 * N).
  grid <- expand_grid(k = idx, n = idx)
  theta <- sort(unique(pi * (2 * grid$n + 1) * grid$k / (2 * n_size)))
  theta_mp <- mpfr(theta, prec) # exact conversion from double
  sin_ref <- split_hi_lo(sin(theta_mp))
  cos_ref <- split_hi_lo(cos(theta_mp))
  tibble(
    index = seq_along(theta) - 1L,
    theta = fmt(theta),
    sin_hi = fmt(sin_ref$hi), sin_lo = fmt(sin_ref$lo),
    cos_hi = fmt(cos_ref$hi), cos_lo = fmt(cos_ref$lo)
  ) |>
    write_csv(sprintf("data/reference/trig_n%d.csv", n_size))

  # DCT reference ------------------------------------------------------------
  # Mathematical orthonormal DCT-II of the double samples: pi, angles, cosines and sums in 256 bits.
  # utils::read.csv parses %.17g exactly; readr does not (it misses the last bit of some values).
  signals <- read.csv(sprintf("data/inputs/signals_n%d.csv", n_size),
    colClasses = c(signal = "character", index = "integer", value = "numeric", seed = "integer")
  )
  pi_mp <- Const("pi", prec)
  alpha <- c(sqrt(mpfr(1, prec) / n_size), rep(sqrt(mpfr(2, prec) / n_size), n_size - 1L))
  # cos_rows[[k + 1]] holds cos(pi (2n + 1) k / (2N)) for n = 0..N-1.
  cos_rows <- lapply(idx, function(k) cos(pi_mp * (2 * idx + 1) * k / (2 * n_size)))

  dct_ref <- signals |>
    group_by(signal) |>
    group_modify(function(d, key) {
      x <- mpfr(d$value[order(d$index)], prec)
      X <- do.call(c, lapply(idx, function(k) alpha[k + 1L] * sum(x * cos_rows[[k + 1L]])))
      hl <- split_hi_lo(X)
      tibble(k = idx, X_hi = fmt(hl$hi), X_lo = fmt(hl$lo))
    }) |>
    ungroup()
  write_csv(dct_ref, sprintf("data/reference/dct_n%d.csv", n_size))
}
