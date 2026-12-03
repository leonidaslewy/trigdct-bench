# Downloads the Kodak Lossless True Color Image Suite (24 PNG photos, 768 x 512 or 512 x 768) into
# data/inputs/photos/originals/ and records their provenance in sources.csv (skill numerical-accuracy).
# Run once; the originals are versioned. Usage: Rscript src/r/fetch-kodak.R   (make kodak)
suppressPackageStartupMessages(library(tidyverse))

base_url <- "https://r0k.us/graphics/kodak/kodak/"
license <- "released by Eastman Kodak for unrestricted usage (per r0k.us/graphics/kodak)"
dir <- "data/inputs/photos/originals"
sources_path <- file.path(dir, "sources.csv")
dir.create(dir, recursive = TRUE, showWarnings = FALSE)

files <- sprintf("kodim%02d.png", 1:24)
for (f in files) {
  dest <- file.path(dir, f)
  if (!file.exists(dest)) {
    download.file(paste0(base_url, f), dest, mode = "wb", quiet = TRUE)
    message("downloaded ", f)
  }
}

kodak <- tibble(file = files, source = "Kodak Lossless True Color Image Suite", url = paste0(base_url, files),
                license = license)
sources <- if (file.exists(sources_path)) {
  utils::read.csv(sources_path, colClasses = "character")
} else {
  tibble(file = character(), source = character(), url = character(), license = character())
}
bind_rows(sources, filter(kodak, !file %in% sources$file)) |>
  arrange(file) |>
  write_csv(sources_path)
