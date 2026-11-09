# Calibrates `inner` (skill experiment-design): for each timed mode and N, the number of repetitions inside the
# timed region that makes the fastest implementation take at least 10 ms; the target has a 50% margin.
# Writes data/designs/inner.csv. Usage: Rscript src/r/calibrate.R  (from the repository root, after make build)
target_ns <- 15e6
impls <- c("libm", "taylor", "cordic", "lut", "bhaskara", "minimax")
sizes <- c(8L, 64L, 256L)

bench <- function(args) {
  out <- suppressWarnings(system2("build/bench", args, stdout = TRUE, stderr = TRUE))
  if (!is.null(attr(out, "status"))) stop("build/bench failed: ", paste(out, collapse = "\n"))
  utils::read.csv(text = out, colClasses = "character")
}

# ns per op of one implementation, from a region doubled until it lasts at least 2 ms.
ns_per_op <- function(mode, impl, n) {
  workload <- if (mode == "micro") c("--func", "sin") else c("--signal", "noise")
  inner <- 1
  repeat {
    r <- bench(c("--mode", mode, "--impl", impl, "--n", n, workload, "--inner", inner, "--warmup", 1))
    if (as.numeric(r$elapsed_ns) >= 2e6) return(as.numeric(r$ns_per_op))
    inner <- inner * 2
  }
}

machine_id <- paste0(Sys.info()[["machine"]], "-", tolower(Sys.info()[["sysname"]]))
rows <- list()
for (mode in c("micro", "dct")) {
  for (n in sizes) {
    t <- vapply(impls, function(i) ns_per_op(mode, i, n), numeric(1))
    ops_per_rep <- if (mode == "micro") n^2 else 1
    rows[[length(rows) + 1]] <- data.frame(
      mode = mode, n = n,
      inner = ceiling(target_ns / (ops_per_rep * min(t))),
      fastest_impl = impls[which.min(t)],
      fastest_ns_per_op = sprintf("%.17g", min(t)),
      slowest_impl = impls[which.max(t)],
      slowest_ns_per_op = sprintf("%.17g", max(t)),
      target_ns = target_ns,
      machine_id = machine_id,
      calibrated_utc = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
    )
  }
}
dir.create("data/designs", recursive = TRUE, showWarnings = FALSE)
utils::write.csv(do.call(rbind, rows), "data/designs/inner.csv", row.names = FALSE, quote = FALSE)
