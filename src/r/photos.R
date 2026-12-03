# Converts the color photos in data/inputs/photos/originals/ (PNG or JPEG) into 8-bit binary PPM (P6) files,
# data/inputs/photos/<name>.ppm, read by the acc-color mode, and lists them in data/inputs/photos/photos.csv
# (skill numerical-accuracy). Every original needs a row in originals/sources.csv (provenance and license).
# Usage: Rscript src/r/photos.R   (part of make inputs)
suppressPackageStartupMessages({
  library(tidyverse)
  library(png)
  library(jpeg)
})

dir <- "data/inputs/photos"
max_side <- 768L # longer side of the Kodak photos; larger photos are reduced to it (cost of the campaign)

sources <- utils::read.csv(file.path(dir, "originals/sources.csv"), colClasses = "character")
originals <- list.files(file.path(dir, "originals"), pattern = "\\.(png|jpe?g)$", ignore.case = TRUE)
missing <- setdiff(originals, sources$file)
if (length(missing) > 0) stop("originals without a row in sources.csv: ", paste(missing, collapse = ", "))
absent <- setdiff(sources$file, originals)
if (length(absent) > 0) stop("rows of sources.csv without a file: ", paste(absent, collapse = ", "))

round_half_up <- function(x) floor(x + 0.5)

# Area-average weights from n_in to n_out samples (n_out <= n_in): output i averages the input interval
# [i, i + 1) * n_in / n_out, with partial samples weighted by their overlap.
area_weights <- function(n_in, n_out) {
  scale <- n_in / n_out
  w <- matrix(0, n_out, n_in)
  for (i in seq_len(n_out)) {
    lo <- (i - 1) * scale
    hi <- i * scale
    j <- seq(floor(lo), ceiling(hi) - 1)
    w[i, j + 1] <- (pmin(hi, j + 1) - pmax(lo, j)) / scale
  }
  w
}

# Reads a PNG or JPEG as an integer array height x width x 3 in [0, 255]; drops alpha.
read_photo <- function(path) {
  a <- if (grepl("\\.png$", path, ignore.case = TRUE)) readPNG(path) else readJPEG(path)
  if (length(dim(a)) != 3 || dim(a)[3] < 3) stop(path, " is not a color image")
  a <- a[, , 1:3, drop = FALSE]
  v <- round_half_up(a * 255)
  stopifnot(all(v >= 0 & v <= 255))
  v
}

reduce <- function(v) {
  h <- dim(v)[1]
  w <- dim(v)[2]
  if (max(h, w) <= max_side) return(v)
  s <- max_side / max(h, w)
  h_out <- round_half_up(h * s)
  w_out <- round_half_up(w * s)
  wh <- area_weights(h, h_out)
  ww <- area_weights(w, w_out)
  out <- array(0, c(h_out, w_out, 3))
  for (c in 1:3) out[, , c] <- round_half_up(wh %*% v[, , c] %*% t(ww))
  pmin(pmax(out, 0), 255)
}

# Binary PPM (P6), rows from top to bottom, R, G, B of each pixel next to each other.
write_ppm <- function(v, path) {
  con <- file(path, "wb")
  on.exit(close(con))
  writeChar(sprintf("P6\n%d %d\n255\n", dim(v)[2], dim(v)[1]), con, eos = NULL)
  writeBin(as.raw(as.vector(aperm(v, c(3, 2, 1)))), con)
}

photos <- map_dfr(sort(sources$file), function(f) {
  name <- tolower(sub("\\.[^.]+$", "", f))
  if (!grepl("^[a-z0-9-]+$", name)) stop(f, ": name must have only lowercase letters, digits and '-'")
  v <- read_photo(file.path(dir, "originals", f))
  out <- reduce(v)
  write_ppm(out, file.path(dir, paste0(name, ".ppm")))
  tibble(
    name = name, file = f, width = dim(out)[2], height = dim(out)[1], original_width = dim(v)[2],
    original_height = dim(v)[1], original_md5 = unname(tools::md5sum(file.path(dir, "originals", f)))
  )
})
if (anyDuplicated(photos$name)) stop("two originals give the same name")

stale <- setdiff(list.files(dir, pattern = "\\.ppm$"), paste0(photos$name, ".ppm"))
invisible(file.remove(file.path(dir, stale)))
write_csv(photos, file.path(dir, "photos.csv"))
message("wrote ", nrow(photos), " photos to ", dir)
