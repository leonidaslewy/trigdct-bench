# Design of a dct campaign: time per orthonormal DCT-II (skill experiment-design).
# Usage: Rscript src/r/design-dct.R <replications>   (make design TYPE=dct R=<R>)
seed <- 20261102L

source("src/r/design-common.R")
replications <- replications_arg()

factorial_runs("dct", list(impl = impls_pilot, n = sizes, signal = c("impulse", "sine", "noise")), replications, seed) |>
  left_join(inner_table() |> filter(mode == "dct"), by = c("mode", "n")) |>
  mutate(warmup = 3L) |>
  write_design("dct", replications, seed)
