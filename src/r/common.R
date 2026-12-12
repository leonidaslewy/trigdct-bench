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
read_campaign <- function(campaign, root = repo_path("data/raw")) {
  machines <- list.dirs(file.path(root, campaign), recursive = FALSE)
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

# Costs of one callgrind run (memory campaigns), read from its output file, written with
# --compress-strings=no --compress-pos=no. Returns the self cost of each function (object `ob`, function `fn`) and
# the call arcs (caller ob/fn, callee cob/cfn, number of calls, inclusive cost of those calls), one column per
# event of the file header (Ir Dr Dw I1mr D1mr D1mw ILmr DLmr DLmw). A cost line starts with its position and may
# omit trailing zeros; the cost line right after calls= is the inclusive cost of the call; a cob= holds only for
# the next cfn=, and without it the callee is in the caller's object.
read_callgrind <- function(path) {
  lines <- readLines(gzfile(path))
  events <- strsplit(sub("^events: ", "", grep("^events: ", lines, value = TRUE)[1]), " ")[[1]]
  i <- seq_along(lines)
  last <- function(is) cummax(ifelse(is, i, 0L))
  value <- function(at, prefix) ifelse(at > 0, substring(lines[pmax(at, 1L)], nchar(prefix) + 1L), NA_character_)
  is_ob <- startsWith(lines, "ob=")
  is_fn <- startsWith(lines, "fn=")
  is_cob <- startsWith(lines, "cob=")
  is_cfn <- startsWith(lines, "cfn=")
  is_calls <- startsWith(lines, "calls=")
  is_cost <- grepl("^[0-9]", lines)
  ob <- value(last(is_ob), "ob=")
  fn <- value(last(is_fn), "fn=")
  # callee of each cfn= line: the cob= after the last fn=, calls= or cfn= line, if any
  cob_at <- last(is_cob)
  reset_at <- c(0L, last(is_fn | is_calls | is_cfn)[-length(lines)])
  cob <- ifelse(cob_at > reset_at, value(cob_at, "cob="), ob)
  cfn_at <- last(is_cfn)
  after_calls <- is_cost & c(FALSE, is_calls[-length(lines)])
  costs <- function(rows) {
    m <- matrix(0, nrow = length(rows), ncol = length(events), dimnames = list(NULL, events))
    parts <- strsplit(lines[rows], " ", fixed = TRUE)
    for (k in seq_along(parts)) {
      v <- as.numeric(parts[[k]][-1])
      m[k, seq_along(v)] <- v
    }
    as_tibble(m)
  }
  self_rows <- which(is_cost & !after_calls)
  call_rows <- which(after_calls)
  self <- bind_cols(tibble(ob = ob[self_rows], fn = fn[self_rows]), costs(self_rows)) |>
    summarise(across(all_of(events), sum), .by = c(ob, fn))
  calls <- bind_cols(
    tibble(
      ob = ob[call_rows], fn = fn[call_rows], cob = cob[cfn_at[call_rows]],
      cfn = substring(lines[cfn_at[call_rows]], 5L),
      calls = as.numeric(sub("^calls=([0-9]+).*$", "\\1", lines[call_rows - 1L]))
    ),
    costs(call_rows)
  ) |>
    summarise(across(c(calls, all_of(events)), sum), .by = c(ob, fn, cob, cfn))
  totals <- as.numeric(strsplit(sub("^totals: ", "", grep("^totals: ", lines, value = TRUE)[1]), " ")[[1]])
  list(self = self, calls = calls, totals = setNames(totals, events), events = events)
}

# Functions of one implementation in a callgrind run: its entry points (the functions of its object file, found
# in build/bench) and everything they call, transitively. Returns the members with their self costs, and the
# callers of each member that are neither members nor the expected callers (should be empty).
callgrind_members <- function(cg, entries, bench_ob, expected_callers) {
  members <- tibble(ob = bench_ob, fn = entries) |> semi_join(cg$self, by = c("ob", "fn"))
  repeat {
    callees <- cg$calls |>
      semi_join(members, by = c("ob", "fn")) |>
      distinct(ob = cob, fn = cfn) |>
      anti_join(members, by = c("ob", "fn"))
    if (nrow(callees) == 0) break
    members <- bind_rows(members, callees)
  }
  foreign <- cg$calls |>
    semi_join(members, by = c(cob = "ob", cfn = "fn")) |>
    anti_join(members, by = c("ob", "fn")) |>
    filter(!(ob == bench_ob & fn %in% expected_callers)) |>
    distinct(caller = fn, callee = cfn)
  list(self = cg$self |> semi_join(members, by = c("ob", "fn")), foreign = foreign)
}

# Hexadecimal strings (without 0x) as numbers; addresses do not fit strtoi.
hex <- function(x) if (length(x) == 0) numeric(0) else as.numeric(paste0("0x", x))

# Symbols of `nm -S` (memory campaigns, metadata/footprint): file (when nm listed several), address, size (NA
# when nm gives none), type letter and name.
read_nm <- function(path) {
  lines <- readLines(path)
  i <- seq_along(lines)
  at <- cummax(ifelse(grepl("^\\S+:$", lines), i, 0L))
  file <- ifelse(at > 0, sub(":$", "", lines[pmax(at, 1L)]), NA_character_)
  is_sym <- grepl("^[0-9a-f]+ ", lines)
  f <- strsplit(lines[is_sym], " +")
  tibble(
    file = file[is_sym],
    addr = hex(map_chr(f, 1)),
    size = map_dbl(f, \(x) if (length(x) == 4) hex(x[2]) else NA_real_),
    type = map_chr(f, \(x) x[length(x) - 1]),
    name = map_chr(f, \(x) x[length(x)])
  )
}

# Section sizes of `size -A -d` over several object files: file, section, size (bytes).
read_size_sections <- function(path) {
  lines <- readLines(path)
  i <- seq_along(lines)
  at <- cummax(ifelse(grepl("^\\S+\\s+:$", lines), i, 0L))
  file <- ifelse(at > 0, sub("\\s+:$", "", lines[pmax(at, 1L)]), NA_character_)
  is_sec <- grepl("^\\.\\S+\\s+[0-9]+\\s+[0-9]+$", lines)
  f <- strsplit(lines[is_sec], "\\s+")
  tibble(file = file[is_sec], section = map_chr(f, 1), size = as.numeric(map_chr(f, 2)))
}

# Instructions of an `objdump -d --no-show-raw-insn` listing (gzipped or not): function, address and text.
read_disasm <- function(path) {
  lines <- readLines(if (grepl("\\.gz$", path)) gzfile(path) else path)
  i <- seq_along(lines)
  is_fn <- grepl("^[0-9a-f]+ <.+>:$", lines)
  at <- cummax(ifelse(is_fn, i, 0L))
  fn <- ifelse(at > 0, sub("^[0-9a-f]+ <(.+)>:$", "\\1", lines[pmax(at, 1L)]), NA_character_)
  is_ins <- grepl("^\\s+[0-9a-f]+:\t", lines) & at > 0
  tibble(
    fn = fn[is_ins],
    addr = hex(sub("^\\s+([0-9a-f]+):.*$", "\\1", lines[is_ins])),
    text = sub("^\\s+[0-9a-f]+:\t", "", lines[is_ins])
  )
}

# Constant data that some instructions reference (rip-relative operands of a disassembly, already filtered to the
# functions of interest), with the symbols of the same file. A target inside a data object counts the whole object
# once; any other target is an unnamed constant of the operand's width: 8 B for scalar double instructions, 64-bit
# moves and half-register loads (movlpd, movhpd), 4 B for scalar single, 16 B for other xmm instructions, 32 B for
# ymm; the size of an unnamed target of lea (an address, as of a jump table) is unknown.
data_references <- function(disasm, syms) {
  objects <- syms |> filter(type %in% c("r", "R", "d", "D", "b", "B"), !is.na(size), size > 0)
  refs <- disasm |>
    filter(grepl("\\(%rip\\)", text), grepl("#\\s+[0-9a-f]+", text)) |>
    mutate(
      mnemonic = sub("\\s.*$", "", text),
      target = hex(sub("^.*#\\s+([0-9a-f]+).*$", "\\1", text))
    )
  refs$object <- map_chr(refs$target, \(t) {
    o <- objects$name[objects$addr <= t & t < objects$addr + objects$size]
    if (length(o) > 0) o[1] else NA_character_
  })
  refs |>
    mutate(width = case_when(
      !is.na(object) ~ NA_real_,
      startsWith(mnemonic, "lea") ~ NA_real_,
      grepl("sd$", mnemonic) | grepl("^v?(movq|movddup|broadcastsd|mov[lh]p[sd])$", mnemonic) |
        startsWith(mnemonic, "cvt") ~ 8,
      grepl("ss$", mnemonic) ~ 4,
      grepl("%ymm", text) ~ 32,
      grepl("%xmm", text) ~ 16,
      TRUE ~ 8
    ))
}

# Bytes of constant data from data_references(): named objects (whole) plus unnamed constants, and the number of
# unnamed lea targets, whose size is unknown.
data_reference_bytes <- function(refs, syms) {
  named <- refs |> filter(!is.na(object)) |> distinct(object) |>
    left_join(syms |> distinct(name, .keep_all = TRUE) |> select(object = name, size), by = "object")
  unnamed <- refs |> filter(is.na(object), !is.na(width)) |> summarise(width = max(width), .by = target)
  tibble(
    named_bytes = sum(named$size), named_objects = paste(sort(named$object), collapse = " "),
    constant_bytes = sum(unnamed$width),
    unknown_lea = n_distinct(refs$target[is.na(refs$object) & startsWith(refs$mnemonic, "lea")])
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
