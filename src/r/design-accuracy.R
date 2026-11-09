# Design of an accuracy campaign: errors of sin/cos, of the DCT and of the image round trip
# (skills experiment-design and numerical-accuracy). The responses are deterministic, so R = 1.
# Usage: Rscript src/r/design-accuracy.R 1   (make design TYPE=accuracy R=1)
seed <- 20261103L

source("src/r/design-common.R")
replications <- replications_arg()
if (replications != 1) stop("accuracy responses are deterministic: use R = 1")

bind_rows(
  factorial_runs("acc-trig", list(impl = impls, func = c("sin", "cos"), n = sizes), 1, seed),
  factorial_runs("acc-dct", list(impl = impls, n = sizes, signal = c("impulse", "sine", "noise")), 1, seed),
  factorial_runs(
    "acc-image",
    list(impl = impls, n = sizes, image = c("gradient", "checker", "disk"), resolution = c("480p", "720p")),
    1, seed
  )
) |>
  write_design("accuracy", replications, seed)
