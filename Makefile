# Single entry point of trigdct-bench. Run inside `nix develop`.

SIZES := 8 64 256
IMAGES := gradient checker disk
RESOLUTIONS := 480p 720p

SIGNALS := $(foreach n,$(SIZES),data/inputs/signals_n$(n).csv)
IMAGE_FILES := $(foreach i,$(IMAGES),$(foreach r,$(RESOLUTIONS),data/inputs/images/$(i)-$(r).pgm))
REFERENCE := $(foreach n,$(SIZES),data/reference/trig_n$(n).csv data/reference/dct_n$(n).csv)

.PHONY: inputs reference

inputs: $(SIGNALS) $(IMAGE_FILES)

reference: $(REFERENCE)

$(SIGNALS) $(IMAGE_FILES) &: src/r/inputs.R
	Rscript src/r/inputs.R

$(REFERENCE) &: src/r/reference.R $(SIGNALS)
	Rscript src/r/reference.R
