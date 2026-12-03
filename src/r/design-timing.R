# Design of a timing campaign: time per sin/cos call (mode micro) and per orthonormal DCT-II (mode dct) in a
# single randomized order, so both modes see the same machine state (skill experiment-design).
# Usage: Rscript src/r/design-timing.R <replications>   (make design TYPE=timing R=<R>)
seed <- 20261104L

source("src/r/design-common.R")
replications <- replications_arg()

# One randomized full factorial per mode (DoE.base), as in the micro and dct designs. fac.design does not take a
# single factor that would join both modes, so the runs of both modes are then shuffled together inside each
# replicate: every replicate holds all 90 combinations, in an order drawn with the same seed.
runs <- bind_rows(
  factorial_runs("micro", list(impl = impls, func = c("sin", "cos"), n = sizes), replications, seed),
  factorial_runs("dct", list(impl = impls, n = sizes, signal = c("impulse", "sine", "noise")), replications, seed)
)
set.seed(seed)
runs |>
  mutate(shuffle = runif(n())) |>
  arrange(replicate, shuffle) |>
  select(-shuffle) |>
  left_join(inner_table(), by = c("mode", "n")) |>
  mutate(warmup = 3L) |>
  write_design("timing", replications, seed)
