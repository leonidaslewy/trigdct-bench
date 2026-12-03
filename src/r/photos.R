# Converts the color photos in data/inputs/photos/originals/ (PNG or JPEG) into 8-bit binary PPM (P6) files,
# data/inputs/photos/<name>.ppm, read by the acc-color mode, and lists them in data/inputs/photos/photos.csv
# (skill numerical-accuracy). Every original needs a row in originals/sources.csv (provenance and license).
# Photos keep their size. The PPM files are not versioned (they can be large); photos.csv is, with the md5 of
# each PPM, and a regenerated PPM whose md5 differs from the versioned one stops the script.
# Usage: Rscript src/r/photos.R   (part of make inputs)
suppressPackageStartupMessages({
  library(tidyverse)
  library(png)
  library(jpeg)
})

dir <- "data/inputs/photos"
list_path <- file.path(dir, "photos.csv")
versioned <- if (file.exists(list_path)) utils::read.csv(list_path, colClasses = "character") else NULL

sources <- utils::read.csv(file.path(dir, "originals/sources.csv"), colClasses = "character")
originals <- list.files(file.path(dir, "originals"), pattern = "\\.(png|jpe?g)$", ignore.case = TRUE)
missing <- setdiff(originals, sources$file)
if (length(missing) > 0) stop("originals without a row in sources.csv: ", paste(missing, collapse = ", "))
absent <- setdiff(sources$file, originals)
if (length(absent) > 0) stop("rows of sources.csv without a file: ", paste(absent, collapse = ", "))

round_half_up <- function(x) floor(x + 0.5)

# Reads a PNG or JPEG as an integer array height x width x 3 in [0, 255]; drops alpha.
read_photo <- function(path) {
  a <- if (grepl("\\.png$", path, ignore.case = TRUE)) readPNG(path) else readJPEG(path)
  if (length(dim(a)) != 3 || dim(a)[3] < 3) stop(path, " is not a color image")
  a <- a[, , 1:3, drop = FALSE]
  v <- round_half_up(a * 255)
  stopifnot(all(v >= 0 & v <= 255))
  v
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
  original <- file.path(dir, "originals", f)
  ppm <- file.path(dir, paste0(name, ".ppm"))
  v <- read_photo(original)
  write_ppm(v, ppm)
  row <- tibble(
    name = name, file = f, width = dim(v)[2], height = dim(v)[1],
    original_md5 = unname(tools::md5sum(original)), ppm_md5 = unname(tools::md5sum(ppm))
  )
  old <- if (is.null(versioned)) NULL else
    versioned[versioned$name == name & versioned$original_md5 == row$original_md5, , drop = FALSE]
  if (!is.null(old) && nrow(old) == 1 && !is.null(old$ppm_md5) && old$ppm_md5 != row$ppm_md5) {
    stop(f, ": the decoded pixels differ from the versioned photos.csv (decoder changed?)")
  }
  row
})
if (anyDuplicated(photos$name)) stop("two originals give the same name")

stale <- setdiff(list.files(dir, pattern = "\\.ppm$"), paste0(photos$name, ".ppm"))
invisible(file.remove(file.path(dir, stale)))
write_csv(photos, list_path)
message("wrote ", nrow(photos), " photos to ", dir)
