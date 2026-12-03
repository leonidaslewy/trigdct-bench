# Design of a micro campaign: time per sin/cos call over the DCT angles (skill experiment-design).
# Usage: Rscript src/r/design-micro.R <replications>   (make design TYPE=micro R=<R>)
seed <- 20261101L

source("src/r/design-common.R")
replications <- replications_arg()

factorial_runs("micro", list(impl = impls_pilot, func = c("sin", "cos"), n = sizes), replications, seed) |>
  left_join(inner_table() |> filter(mode == "micro"), by = c("mode", "n")) |>
  mutate(warmup = 3L) |>
  write_design("micro", replications, seed)
