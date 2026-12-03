# Design of an accuracy campaign: errors of sin/cos, of the DCT, of the grayscale image round trip and of the
# color photo round trip (photos listed in data/inputs/photos/photos.csv by make inputs)
# (skills experiment-design and numerical-accuracy). The responses are deterministic, so R = 1.
# Usage: Rscript src/r/design-accuracy.R 1   (make design TYPE=accuracy R=1)
seed <- 20261103L

source("src/r/design-common.R")
replications <- replications_arg()
if (replications != 1) stop("accuracy responses are deterministic: use R = 1")
photos <- sort(utils::read.csv("data/inputs/photos/photos.csv", colClasses = "character")$name)

bind_rows(
  factorial_runs("acc-trig", list(impl = impls, func = c("sin", "cos"), n = sizes), 1, seed),
  factorial_runs("acc-dct", list(impl = impls, n = sizes, signal = c("impulse", "sine", "noise")), 1, seed),
  factorial_runs(
    "acc-image",
    list(impl = impls, n = sizes, image = c("gradient", "checker", "disk"), resolution = c("480p", "720p")),
    1, seed
  ),
  factorial_runs("acc-color", list(impl = impls, n = sizes, image = photos), 1, seed)
) |>
  write_design("accuracy", replications, seed)
