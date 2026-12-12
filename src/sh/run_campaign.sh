#!/usr/bin/env bash
# Runs a campaign design on this machine (skill run-campaign). Phase 1 only: it executes and records, it never
# computes statistics.
# Usage: src/sh/run_campaign.sh data/designs/<campaign>.csv   (from the repository root, inside nix develop)
# TRIG_RUNNER_TEST=1 is a functional test of the runner: it writes under build/runner-test/ and skips the
# clean-tree check. It is never used for a campaign.
set -euo pipefail

die() {
    printf 'run_campaign: %b\n' "$*" >&2
    exit 1
}

[ $# -eq 1 ] || die "usage: src/sh/run_campaign.sh data/designs/<campaign>.csv"
design=$1
campaign=$(basename "$design" .csv)
os=$(uname -s)
machine_id="$(uname -m)-$(printf '%s' "$os" | tr '[:upper:]' '[:lower:]')"
if [ "${TRIG_RUNNER_TEST:-0}" = 1 ]; then
    out="build/runner-test/$campaign/$machine_id"
else
    out="data/raw/$campaign/$machine_id"
fi

# Preconditions --------------------------------------------------------------------------------------------
[ -f "$design" ] || die "design not found: $design"
[ -x build/bench ] && [ -x build/check ] || die "build/bench or build/check missing; run make build"
if [ "${TRIG_RUNNER_TEST:-0}" != 1 ]; then
    dirty=$(git status --porcelain -- src Makefile data/inputs data/reference "$design")
    [ -z "$dirty" ] || die "uncommitted changes; commit them before the campaign:\n$dirty"
fi
[ ! -e "$out" ] || die "$out already exists: raw data is immutable, a rerun is a new campaign"

# counters campaigns wrap every run with the hardware counters (skill run-campaign). Five events fit the free
# programmable counters of the x86_64-linux machine at once (the NMI watchdog holds the sixth), and the group
# {...} makes them count together, without multiplexing.
counters=0
case "$campaign" in *_counters-r*) counters=1 ;; esac
perf_events='{cycles,instructions,branch-misses,L1-dcache-loads,L1-dcache-load-misses}'
if [ "$counters" = 1 ] && [ "$os" = Linux ]; then
    [ -x /usr/bin/perf ] || die "counters campaign needs /usr/bin/perf"
fi

# memory campaigns run every row under callgrind with 1 GiB 4-way simulated caches (skill run-campaign): such
# caches have no capacity or conflict misses, so the misses of a function are the 64-byte lines of code and data
# it was the first to touch. valgrind comes from the Nix shell and runs only on Linux.
memory=0
case "$campaign" in *_memory-r*) memory=1 ;; esac
cache_1g='1073741824,4,64'
if [ "$memory" = 1 ]; then
    [ "$os" = Linux ] || die "memory campaigns need valgrind, which runs only on Linux"
    valgrind_bin=$(command -v valgrind) || die "memory campaign needs valgrind; run it inside nix develop"
fi

check_log=$(mktemp)
echo "run_campaign: build/check..."
build/check > "$check_log" || die "build/check failed:\n$(grep FAIL "$check_log")"

mkdir -p "$out/runs" "$out/metadata"
mv "$check_log" "$out/metadata/check.txt"
cp "$design" "$out/design.csv"
src/sh/capture_metadata.sh "$out/metadata/start"

# Per-run state -------------------------------------------------------------------------------------------
if date +%N | grep -q '^[0-9]\{9\}$'; then
    utc_now() { date -u +%Y-%m-%dT%H:%M:%S.%3NZ; }
else
    utc_now() { date -u +%Y-%m-%dT%H:%M:%SZ; }
fi

# Prints load_1m,temp_max_c,freq_mhz_mean,ac_online,cpu_speed_limit (NA where not available).
sample_state() {
    if [ "$os" = Linux ]; then
        local load temp freq ac
        load=$(cut -d' ' -f1 /proc/loadavg)
        temp=$(cat /sys/class/hwmon/hwmon*/temp*_input 2>/dev/null | sort -n | tail -n 1)
        temp=$(awk -v t="${temp:-}" 'BEGIN { if (t == "") print "NA"; else printf "%.1f", t / 1000 }')
        freq=$(cat /sys/devices/system/cpu/cpu[0-9]*/cpufreq/scaling_cur_freq 2>/dev/null |
            awk '{ s += $1; n++ } END { if (n) printf "%.0f", s / n / 1000; else print "NA" }')
        ac=$(cat /sys/class/power_supply/*/online 2>/dev/null | head -n 1)
        printf '%s,%s,%s,%s,NA' "$load" "$temp" "$freq" "${ac:-NA}"
    else
        local load ac limit
        load=$(sysctl -n vm.loadavg | awk '{ print $2 }')
        if pmset -g batt | grep -q "AC Power"; then ac=1; else ac=0; fi
        limit=$(pmset -g therm | awk -F'= ' '/CPU_Speed_Limit/ { print $2 }')
        printf '%s,NA,NA,%s,%s' "$load" "$ac" "${limit:-NA}"
    fi
}

# Design columns, located by name ---------------------------------------------------------------------------
IFS=, read -r -a header < <(head -n 1 "$design" | tr -d '\r')
col() {
    local i
    for i in "${!header[@]}"; do
        if [ "${header[$i]}" = "$1" ]; then
            echo "$i"
            return
        fi
    done
    die "the design has no column $1"
}
c_run=$(col run_order); c_mode=$(col mode); c_impl=$(col impl); c_func=$(col func); c_n=$(col n)
c_signal=$(col signal); c_image=$(col image); c_res=$(col resolution); c_inner=$(col inner)
c_warmup=$(col warmup); c_pad=$(col env_pad)

total=$(($(wc -l < "$design") - 1))
failed=0
done_runs=0
while IFS= read -r line; do
    line=${line%$'\r'}
    IFS=, read -r -a f <<< "$line,"
    run=${f[$c_run]}; mode=${f[$c_mode]}; impl=${f[$c_impl]}; func=${f[$c_func]:-}; n=${f[$c_n]}
    signal=${f[$c_signal]:-}; image=${f[$c_image]:-}; res=${f[$c_res]:-}; inner=${f[$c_inner]:-}
    warmup=${f[$c_warmup]:-}; pad=${f[$c_pad]:-0}
    id=$(printf '%04d' "$run")

    args=(--mode "$mode" --impl "$impl" --n "$n")
    [ -z "$func" ] || args+=(--func "$func")
    [ -z "$signal" ] || args+=(--signal "$signal")
    # acc-image writes the reconstruction (PGM); acc-color writes round(rec) - orig + 128 (PPM), which gzip
    # shrinks to almost nothing when the reconstruction is exact.
    img_out=""
    if [ -n "$image" ]; then
        if [ "$mode" = acc-color ]; then
            img_out="$out/runs/${id}_diff.ppm"
            args+=(--image "$image" --image-out "$img_out")
        else
            img_out="$out/runs/${id}_image.pgm"
            args+=(--image "$image" --resolution "$res" --image-out "$img_out")
        fi
    fi
    [ -z "$inner" ] || args+=(--inner "$inner")
    [ -z "$warmup" ] || args+=(--warmup "$warmup")

    wrap=()
    if [ "$counters" = 1 ]; then
        if [ "$os" = Linux ]; then
            wrap=(perf stat -x, -e "$perf_events" -o "$out/runs/$id.perf")
        else
            wrap=(/usr/bin/time -l -o "$out/runs/$id.time")
        fi
    fi
    if [ "$memory" = 1 ]; then
        wrap=("$valgrind_bin" --tool=callgrind --cache-sim=yes --I1="$cache_1g" --D1="$cache_1g"
              --LL="$cache_1g" --compress-strings=no --compress-pos=no
              --callgrind-out-file="$out/runs/$id.callgrind" --log-file="$out/runs/$id.valgrind")
    fi

    start=$(utc_now)
    state_start=$(sample_state)
    set +e
    env -i PATH=/usr/bin:/bin TRIG_PAD="$(printf '%*s' "$pad" '')" ${wrap[@]+"${wrap[@]}"} build/bench "${args[@]}" \
        > "$out/runs/$id.csv" 2> "$out/runs/$id.err" < /dev/null
    status=$?
    set -e
    end=$(utc_now)
    temp_end=$(sample_state | cut -d, -f2)
    [ -z "$img_out" ] || [ ! -f "$img_out" ] || gzip -n "$img_out"
    [ "$memory" = 0 ] || [ ! -f "$out/runs/$id.callgrind" ] || gzip -n "$out/runs/$id.callgrind"
    {
        echo "run_order,start_utc,end_utc,exit_status,load_1m_start,temp_max_c_start,freq_mhz_mean_start,ac_online_start,cpu_speed_limit_start,temp_max_c_end"
        echo "$run,$start,$end,$status,$state_start,$temp_end"
    } > "$out/runs/$id.meta"

    done_runs=$((done_runs + 1))
    [ "$status" -eq 0 ] || failed=$((failed + 1))
    printf '[%d/%d] %s %s %s n=%s %s%s exit=%d\n' "$done_runs" "$total" "$id" "$mode" "$impl" "$n" \
        "$func$signal" "${image:+$image${res:+-$res}}" "$status"
done < <(tail -n +2 "$design")

src/sh/capture_metadata.sh "$out/metadata/end"
[ "$memory" = 0 ] || src/sh/capture_footprint.sh "$out"
echo "run_campaign: $done_runs runs, $failed with non-zero exit status, in $out"
