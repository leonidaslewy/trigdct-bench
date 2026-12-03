# Design of a counters campaign: hardware counters (cycles, instructions, branch misses, L1 data loads and misses)
# of the micro and dct modes, to explain the time differences (skills experiment-design and run-campaign).
# perf counts the whole process, so inner has two levels, the calibrated value and twice it: the slope of a
# counter against inner removes the fixed cost of the process (start-up, input reading, timer calibration).
# Usage: Rscript src/r/design-counters.R <replications>   (make design TYPE=counters R=<R>)
seed <- 20261105L

source("src/r/design-common.R")
replications <- replications_arg()

# The signal does not change the time of the DCT (H6, pilot), so the dct mode uses only the noise signal.
runs <- bind_rows(
  factorial_runs("micro", list(impl = impls, func = c("sin", "cos"), n = sizes, inner_scale = c("1", "2")),
                 replications, seed),
  factorial_runs("dct", list(impl = impls, n = sizes, inner_scale = c("1", "2")), replications, seed) |>
    mutate(signal = "noise")
)
set.seed(seed)
runs |>
  mutate(shuffle = runif(n())) |>
  arrange(replicate, shuffle) |>
  select(-shuffle) |>
  left_join(inner_table(), by = c("mode", "n")) |>
  mutate(inner = inner * as.integer(inner_scale), warmup = 3L) |>
  select(-inner_scale) |>
  write_design("counters", replications, seed)
