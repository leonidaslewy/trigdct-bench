# Design of a memory campaign: how much memory each implementation uses (skills experiment-design and
# run-campaign). The runner executes every row under callgrind with 1 GiB simulated caches, which have no
# capacity or conflict misses: the misses of a function are the 64-byte lines of code and data it was the first
# to touch. One pass over the angles touches every line that more passes would, so inner = 1 and warmup = 0;
# under valgrind the runs are deterministic up to the stack position, and the second replicate checks that.
# Usage: Rscript src/r/design-memory.R <replications>   (make design TYPE=memory R=<R>)
seed <- 20261211L

source("src/r/design-common.R")
replications <- replications_arg()

# As in the counters campaign: micro with both functions; dct with the noise signal only, because the DCT calls
# only cos and its angles do not depend on the signal.
runs <- bind_rows(
  factorial_runs("micro", list(impl = impls, func = c("sin", "cos"), n = sizes), replications, seed),
  factorial_runs("dct", list(impl = impls, n = sizes), replications, seed) |> mutate(signal = "noise")
)
set.seed(seed)
runs |>
  mutate(shuffle = runif(n())) |>
  arrange(replicate, shuffle) |>
  select(-shuffle) |>
  mutate(inner = 1L, warmup = 0L) |>
  write_design("memory", replications, seed)
