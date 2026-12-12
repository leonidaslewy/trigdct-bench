#!/usr/bin/env bash
# Captures, at the end of a memory campaign, what the static footprint of each implementation is computed from
# (skill run-campaign): section sizes and symbols of the trig objects, symbols and disassembly of build/bench,
# and symbols and disassembly of the libm functions the runs executed. Linux only (binutils of the Nix shell).
# Usage: src/sh/capture_footprint.sh <campaign output directory>   (from the repository root)
set -euo pipefail

out=$1
dir="$out/metadata/footprint"
mkdir -p "$dir"

libm=$(ldd build/bench | awk '/libm\.so/ { print $3 }')
[ -n "$libm" ] || { echo "capture_footprint: no libm in ldd build/bench" >&2; exit 1; }

echo "$libm" > "$dir/libm_path.txt"
md5sum build/bench build/obj/trig/*.o "$libm" > "$dir/md5.txt"
size -A -d build/obj/trig/*.o > "$dir/trig_objects_size.txt"
nm -S --defined-only build/obj/trig/*.o > "$dir/trig_objects_nm.txt"
nm -S --defined-only build/bench > "$dir/bench_nm.txt"
nm -S --defined-only "$libm" > "$dir/libm_nm.txt"
objdump -d --no-show-raw-insn build/bench | gzip -n > "$dir/bench_disasm.txt.gz"

# libm functions executed in some run: fn= lines while ob= is libm, and cfn= lines whose callee object is libm.
# In the callgrind format a cob= holds only for the next cfn=; without it the callee is in the caller's object.
: > "$dir/libm_disasm.txt"
for f in "$out"/runs/*.callgrind.gz; do gzip -dc "$f"; done |
    awk -v libm="$libm" '
        /^ob=/  { ob = substr($0, 4); next }
        /^cob=/ { cob = substr($0, 5); next }
        /^fn=/  { cob = ""; if (ob == libm) print substr($0, 4); next }
        /^cfn=/ { callee = (cob != "") ? cob : ob; if (callee == libm) print substr($0, 5); cob = ""; next }
    ' | sort -u > "$dir/libm_functions.txt"
while IFS= read -r fn; do
    objdump -d --no-show-raw-insn --disassemble="$fn" "$libm" | sed -n '/^[0-9a-f]* <.*>:$/,$p' \
        >> "$dir/libm_disasm.txt"
done < "$dir/libm_functions.txt"
