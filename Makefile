# Single entry point of trigdct-bench. Run inside `nix develop`.

SIZES := 8 64 256
IMAGES := gradient checker disk
RESOLUTIONS := 480p 720p

SIGNALS := $(foreach n,$(SIZES),data/inputs/signals_n$(n).csv)
IMAGE_FILES := $(foreach i,$(IMAGES),$(foreach r,$(RESOLUTIONS),data/inputs/images/$(i)-$(r).pgm))
PHOTO_DIR := data/inputs/photos
PHOTO_ORIGINALS := $(wildcard $(PHOTO_DIR)/originals/*.png $(PHOTO_DIR)/originals/*.jpg $(PHOTO_DIR)/originals/*.jpeg)
# The photo PPM files are not versioned: the stamp (ignored by git) makes a fresh clone convert them.
PHOTOS := $(PHOTO_DIR)/.ppm-stamp
REFERENCE := $(foreach n,$(SIZES),data/reference/trig_n$(n).csv data/reference/dct_n$(n).csv)

# C toolchain (skill c-implementation).
CC := clang
CPPFLAGS := -D_DEFAULT_SOURCE
CFLAGS := -std=c11 -O2 -ffp-contract=off -Wall -Wextra -Werror
LDLIBS := -lm

TABLES := src/c/trig/tables.h
C_HEADERS := $(sort $(wildcard src/c/*.h src/c/trig/*.h) $(TABLES))
CORE_SRC := src/c/registry.c src/c/dct.c src/c/io.c src/c/accuracy.c $(wildcard src/c/trig/*.c)
CORE_OBJ := $(CORE_SRC:src/c/%.c=build/obj/%.o)

.PHONY: all inputs kodak reference build check calibrate design run analyze report slides dist print-flags

# Default target: from the inputs to the report, over the raw data already in data/raw (campaigns are run
# separately with make run, because they measure this machine).
all: inputs reference build check analyze report

inputs: $(SIGNALS) $(IMAGE_FILES) $(PHOTOS)

# Downloads the Kodak photos once (they are versioned); photos of the group go next to them, each with a row in
# $(PHOTO_DIR)/originals/sources.csv.
kodak:
	Rscript src/r/fetch-kodak.R

reference: $(REFERENCE)

build: build/bench build/check

check: build/check $(REFERENCE) $(SIGNALS) $(IMAGE_FILES) $(PHOTOS)
	build/check

$(SIGNALS) $(IMAGE_FILES) &: src/r/inputs.R
	Rscript src/r/inputs.R

$(PHOTOS): src/r/photos.R $(PHOTO_DIR)/originals/sources.csv $(PHOTO_ORIGINALS)
	Rscript src/r/photos.R
	touch $@

$(REFERENCE) &: src/r/reference.R $(SIGNALS)
	Rscript src/r/reference.R

$(TABLES): src/r/coefficients.R
	Rscript src/r/coefficients.R

build/obj/%.o: src/c/%.c $(C_HEADERS)
	@mkdir -p $(@D)
	$(CC) $(CPPFLAGS) $(CFLAGS) -c $< -o $@

build/bench: $(CORE_OBJ) build/obj/bench.o
	$(CC) $(CFLAGS) $^ -o $@ $(LDLIBS)

build/check: $(CORE_OBJ) build/obj/check.o
	$(CC) $(CFLAGS) $^ -o $@ $(LDLIBS)

# Campaigns (skills experiment-design and run-campaign).
calibrate: build/bench
	Rscript src/r/calibrate.R

design:
	@test -n "$(TYPE)" && test -n "$(R)" || { echo "usage: make design TYPE=<timing|accuracy|counters|memory|micro|dct> R=<replications>"; exit 2; }
	Rscript src/r/design-$(TYPE).R $(R)

run: build/bench build/check
	@test -n "$(CAMPAIGN)" || { echo "usage: make run CAMPAIGN=<campaign>"; exit 2; }
	src/sh/run_campaign.sh data/designs/$(CAMPAIGN).csv

# Analysis (skill data-analysis): renders analysis/ into build/analysis and regenerates data/derived/,
# results/figures/ and report/generated/.
analyze:
	cd analysis && quarto render

# Report (skill report-writing): build/report/main.pdf.
report:
	mkdir -p build/report
	cd report && TEXINPUTS=$(CURDIR)/report/template//: BSTINPUTS=$(CURDIR)/report/template//: BIBINPUTS=.: latexmk -pdf -interaction=nonstopmode -halt-on-error -outdir=../build/report main.tex

# Stage slides (skill stage-delivery): slides/<stage>.pdf, next to the source.
slides:
	@test -n "$(STAGE)" || { echo "usage: make slides STAGE=<e2|e3>"; exit 2; }
	cd slides && quarto render $(STAGE).qmd

# Delivery package (specification, section 6): the files of tag $(DIST_TAG), without .git, in trigdct-bench/, and
# next to it the slides and the report built from that tag: build/trigdct-bench-$(DIST_TAG).tgz. To fit the
# 16 MB of the Moodle, it leaves out what make rebuilds or downloads again: the PNG copies of the figures, the
# figures used only by the slides and the slides PDF (already at the top), and the Kodak photos (make kodak;
# sources.csv stays).
DIST_EXCLUDE = ':!results/figures/*.png' ':!results/figures/*-slides.pdf' ':!data/inputs/photos/originals/*.png' \
  ':!slides/$(DIST_TAG).pdf'
DIST_TAG ?= e3
DIST := build/dist/trigdct-bench-$(DIST_TAG)
dist:
	rm -rf build/dist && mkdir -p build/dist
	git archive --format=tar --prefix=trigdct-bench-$(DIST_TAG)/trigdct-bench/ $(DIST_TAG) -- . $(DIST_EXCLUDE) | tar -x -C build/dist
	$(MAKE) -C $(DIST)/trigdct-bench report
	cp $(DIST)/trigdct-bench/build/report/main.pdf $(DIST)/relatorio-$(DIST_TAG).pdf
	git show $(DIST_TAG):slides/$(DIST_TAG).pdf > $(DIST)/slides-$(DIST_TAG).pdf
	rm -rf $(DIST)/trigdct-bench/build
	tar -C build/dist -czf build/trigdct-bench-$(DIST_TAG).tgz trigdct-bench-$(DIST_TAG)
	@ls -lh build/trigdct-bench-$(DIST_TAG).tgz

print-flags:
	@echo "CC=$(CC)"
	@echo "CPPFLAGS=$(CPPFLAGS)"
	@echo "CFLAGS=$(CFLAGS)"
	@echo "LDLIBS=$(LDLIBS)"
