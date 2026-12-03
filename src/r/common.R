# Shared functions of the analysis documents (skill data-analysis). Sourced by analysis/<campaign>.qmd.
suppressPackageStartupMessages({
  library(tidyverse)
  library(patchwork)
  library(ggrepel)
})

# Repository root: the closest parent directory with flake.nix.
repo_root <- local({
  d <- normalizePath(".")
  while (!file.exists(file.path(d, "flake.nix"))) {
    parent <- dirname(d)
    if (parent == d) stop("repository root not found")
    d <- parent
  }
  d
})
repo_path <- function(...) file.path(repo_root, ...)

# Implementations: order, display names, colors and shapes (skill figures).
impl_levels <- c("libm", "taylor", "cordic", "lut", "bhaskara", "minimax")
impl_labels <- c(
  libm = "libm", taylor = "Taylor", cordic = "CORDIC", lut = "LUT", bhaskara = "Bhaskara", minimax = "Minimax"
)
impl_colors <- c(
  libm = "#000000", taylor = "#E69F00", cordic = "#56B4E9", lut = "#0072B2", bhaskara = "#D55E00",
  minimax = "#CC79A7"
)
impl_shapes <- c(libm = 16, taylor = 17, cordic = 15, lut = 18, bhaskara = 4, minimax = 8)
machine_labels <- c("x86_64-linux" = "x86-64 (Linux)", "arm64-darwin" = "ARM64 (macOS)")

numeric_columns <- c(
  "n", "inner", "warmup", "elapsed_ns", "ops", "ns_per_op", "checksum", "timer_res_ns", "timer_overhead_ns",
  "n_points", "max_abs_err", "rms_abs_err", "max_ulp_err", "n_nonfinite", "n_over_tol", "rel_l2_err",
  "recon_rel_l2_err", "parseval_rel_err", "psnr_db", "n_changed_pixels", "psnr_y_db", "n_pixels",
  "color_only_max_abs_err", "color_only_changed_pixels", "n_diff_clamped", "replicate", "env_pad",
  "cycles", "instructions", "branch_misses", "l1d_loads", "l1d_load_misses", "perf_running_pct",
  "load_1m_start", "temp_max_c_start", "freq_mhz_mean_start", "ac_online_start", "temp_max_c_end"
)

# Hardware counters of one run (counters campaigns, perf stat -x,): one column per event, plus the smallest
# fraction of the time an event was counted (100 = no multiplexing). Empty when the run has no .perf file.
perf_columns <- c(
  "cycles:u" = "cycles", "instructions:u" = "instructions", "branch-misses:u" = "branch_misses",
  "L1-dcache-loads:u" = "l1d_loads", "L1-dcache-load-misses:u" = "l1d_load_misses"
)
read_perf <- function(path) {
  if (!file.exists(path)) return(data.frame(row.names = 1))
  lines <- grep("^[^#]", readLines(path), value = TRUE)
  lines <- lines[nzchar(lines)]
  f <- utils::read.csv(text = lines, header = FALSE, colClasses = "character")
  out <- as.data.frame(as.list(setNames(f$V1, perf_columns[f$V3])))
  out$perf_running_pct <- as.character(min(as.numeric(f$V5)))
  out
}

# All runs of a campaign, every machine: design columns, the driver's CSV line and the runner's .meta.
# Numbers are parsed with utils::read.csv, which is exact for %.17g (readr is not).
read_campaign <- function(campaign) {
  machines <- list.dirs(repo_path("data/raw", campaign), recursive = FALSE)
  if (length(machines) == 0) stop("no data for campaign ", campaign)
  map_dfr(machines, function(m) {
    design <- utils::read.csv(file.path(m, "design.csv"), colClasses = "character", na.strings = "")
    runs <- map_dfr(design$run_order, function(r) {
      base <- file.path(m, "runs", sprintf("%04d", as.integer(r)))
      meta <- utils::read.csv(paste0(base, ".meta"), colClasses = "character")
      out <- if (file.size(paste0(base, ".csv")) > 0) {
        utils::read.csv(paste0(base, ".csv"), colClasses = "character", na.strings = "")
      } else {
        data.frame()
      }
      measured <- if (nrow(out) == 1) select(out, -any_of(c("mode", "impl", "func", "n", "signal", "image", "resolution", "inner", "warmup")))
      else data.frame(row.names = 1)
      bind_cols(select(meta, -run_order), measured, read_perf(paste0(base, ".perf")))
    })
    as_tibble(bind_cols(design, runs)) |>
      mutate(machine_id = basename(m), .before = 1)
  }) |>
    mutate(
      across(any_of(numeric_columns), as.numeric),
      run_order = as.integer(run_order),
      exit_status = as.integer(exit_status),
      ok = exit_status == 0,
      # only the implementations of this campaign (CORDIC is only in the pilots), in the fixed order
      impl = factor(impl, levels = intersect(impl_levels, unique(impl)))
    )
}

# Mean, sd, CV and the 95% CI of the mean (t interval).
ci_mean <- function(x, level = 0.95) {
  n <- length(x)
  m <- mean(x)
  s <- sd(x)
  h <- qt(1 - (1 - level) / 2, n - 1) * s / sqrt(n)
  tibble(n_runs = n, mean = m, sd = s, cv = s / m, ci_low = m - h, ci_high = m + h, median = median(x))
}

# Replications needed for a 95% CI of +-2% of the mean (skill experiment-design), from a pilot of n runs.
r_needed <- function(sd, mean, n) ceiling((qt(0.975, n - 1) * sd / (0.02 * mean))^2)

# 95% CI of mean(x) - mean(y) by Welch.
welch_diff <- function(x, y) {
  tt <- t.test(x, y, var.equal = FALSE)
  tibble(diff = mean(x) - mean(y), diff_low = tt$conf.int[1], diff_high = tt$conf.int[2])
}

# Speedup S = mean(base) / mean(x), with a percentile bootstrap CI (groups resampled independently). The
# fixed local seed makes the CI independent of whatever ran before (for example, figure code that uses the RNG).
speedup_boot <- function(base, x, reps = 10000, seed = 20261108) {
  s <- withr::with_seed(seed, replicate(reps, mean(sample(base, replace = TRUE)) / mean(sample(x, replace = TRUE))))
  q <- quantile(s, c(0.025, 0.975), names = FALSE)
  tibble(speedup = mean(base) / mean(x), speedup_low = q[1], speedup_high = q[2])
}

theme_project <- function() {
  theme_bw(base_size = 9) +
    theme(panel.grid.minor = element_blank(), legend.position = "bottom", strip.background = element_rect(fill = "grey95"))
}

scale_impl <- function() {
  list(
    scale_color_manual(values = impl_colors, labels = impl_labels, name = NULL, drop = FALSE),
    scale_shape_manual(values = impl_shapes, labels = impl_labels, name = NULL, drop = FALSE),
    scale_fill_manual(values = impl_colors, labels = impl_labels, name = NULL, drop = FALSE)
  )
}

# Saves results/figures/<name>.pdf and .png (skill figures): 5.48 in wide for the report, 10 x 5.6 for slides.
save_fig <- function(plot, name, width_in = 5.48, height_in = 3.4) {
  dir.create(repo_path("results/figures"), recursive = TRUE, showWarnings = FALSE)
  ggsave(repo_path("results/figures", paste0(name, ".pdf")), plot, width = width_in, height = height_in,
         device = cairo_pdf)
  ggsave(repo_path("results/figures", paste0(name, ".png")), plot, width = width_in, height = height_in, dpi = 300)
  invisible(plot)
}

# Writes report/generated/values-<campaign>.tex with one \newcommand per value (names: letters only).
write_values_tex <- function(values, campaign) {
  stopifnot(all(grepl("^[A-Za-z]+$", names(values))))
  dir.create(repo_path("report/generated"), recursive = TRUE, showWarnings = FALSE)
  lines <- sprintf("\\newcommand{\\%s}{%s}", names(values), unlist(values))
  writeLines(c(sprintf("%% Generated by analysis/%s.qmd. Do not edit.", campaign), lines),
             repo_path("report/generated", paste0("values-", campaign, ".tex")))
}

# Writes data/derived/<campaign>/<name>.csv.
write_derived <- function(df, campaign, name) {
  dir.create(repo_path("data/derived", campaign), recursive = TRUE, showWarnings = FALSE)
  utils::write.csv(df, repo_path("data/derived", campaign, paste0(name, ".csv")), row.names = FALSE)
}

# Reads an 8-bit binary PGM, gzip-compressed or not, as a matrix (rows from the top).
read_pgm <- function(path) {
  con <- if (grepl("\\.gz$", path)) gzfile(path, "rb") else file(path, "rb")
  on.exit(close(con))
  header <- character()
  while (length(header) < 4) {
    line <- readLines(con, n = 1)
    if (!startsWith(line, "#")) header <- c(header, strsplit(trimws(line), "\\s+")[[1]])
  }
  w <- as.integer(header[2])
  h <- as.integer(header[3])
  matrix(as.integer(readBin(con, "raw", w * h)), nrow = h, byrow = TRUE)
}

# 8-bit binary PPM (P6), optionally gzipped, as an integer array height x width x 3 (R, G, B).
read_ppm <- function(path) {
  con <- if (grepl("\\.gz$", path)) gzfile(path, "rb") else file(path, "rb")
  on.exit(close(con))
  header <- character()
  while (length(header) < 4) {
    line <- readLines(con, n = 1)
    if (!startsWith(line, "#")) header <- c(header, strsplit(trimws(line), "\\s+")[[1]])
  }
  if (header[1] != "P6") stop(path, " is not a binary PPM")
  w <- as.integer(header[2])
  h <- as.integer(header[3])
  aperm(array(as.integer(readBin(con, "raw", w * h * 3)), c(3, w, h)), c(3, 2, 1))
}

# Reconstruction of an acc-color run: original + difference image - 128 (exact when n_diff_clamped = 0).
read_color_reconstruction <- function(campaign, machine_id, run_order, image) {
  orig <- read_ppm(repo_path("data/inputs/photos", paste0(image, ".ppm")))
  diff <- read_ppm(repo_path("data/raw", campaign, machine_id, "runs", sprintf("%04d_diff.ppm.gz", run_order)))
  orig + diff - 128L
}
