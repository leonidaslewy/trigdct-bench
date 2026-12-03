#!/usr/bin/env bash
# Captures the state of the platform, one file per command (skill run-campaign).
# Usage: src/sh/capture_metadata.sh <output directory>   (from the repository root)
set -u

out=$1
mkdir -p "$out"

# cap <file> <command...>: stdout and stderr go to the file; a failure is recorded, never fatal.
cap() {
    local name=$1
    shift
    "$@" > "$out/$name" 2>&1 || echo "[exit status $?]" >> "$out/$name"
}

os=$(uname -s)

cap uname.txt uname -a
cap date_utc.txt date -u +%Y-%m-%dT%H:%M:%SZ
cap git_head.txt git rev-parse HEAD
cap git_status.txt git status --porcelain
cap clang_version.txt clang --version
cap make_version.txt make --version
cap make_flags.txt make -s print-flags
cap nix_version.txt nix --version
cap flake_lock.json cat flake.lock
cap bench_nm.txt nm build/bench
echo 'env -i PATH=/usr/bin:/bin TRIG_PAD=<env_pad spaces> build/bench <arguments of the design row>' \
    > "$out/run_environment.txt"

if [ "$os" = Linux ]; then
    cap bench_md5.txt md5sum build/bench
    cap ldd.txt ldd build/bench
    cap lscpu.txt lscpu
    cap lstopo.txt lstopo --of console
    cap meminfo.txt cat /proc/meminfo
    cap loadavg.txt cat /proc/loadavg
    cap clocksource.txt cat /sys/devices/system/clocksource/clocksource0/current_clocksource
    cap sensors.txt sensors
    cap perf_version.txt perf --version
    cap perf_event_paranoid.txt cat /proc/sys/kernel/perf_event_paranoid
    cap nmi_watchdog.txt cat /proc/sys/kernel/nmi_watchdog
    {
        echo "cpu,driver,governor,energy_performance_preference,cur_khz,min_khz,max_khz"
        for d in /sys/devices/system/cpu/cpu[0-9]*/cpufreq; do
            c=${d%/cpufreq}
            printf '%s,%s,%s,%s,%s,%s,%s\n' "${c##*/}" "$(cat "$d/scaling_driver" 2>/dev/null)" \
                "$(cat "$d/scaling_governor" 2>/dev/null)" "$(cat "$d/energy_performance_preference" 2>/dev/null)" \
                "$(cat "$d/scaling_cur_freq" 2>/dev/null)" "$(cat "$d/scaling_min_freq" 2>/dev/null)" \
                "$(cat "$d/scaling_max_freq" 2>/dev/null)"
        done
    } > "$out/cpufreq.csv"
    {
        echo "boost=$(cat /sys/devices/system/cpu/cpufreq/boost 2>/dev/null)"
        echo "amd_pstate_status=$(cat /sys/devices/system/cpu/amd_pstate/status 2>/dev/null)"
        echo "intel_no_turbo=$(cat /sys/devices/system/cpu/intel_pstate/no_turbo 2>/dev/null)"
    } > "$out/turbo.txt"
    {
        echo "sensor,label,millidegrees_c"
        for h in /sys/class/hwmon/hwmon*; do
            for t in "$h"/temp*_input; do
                [ -e "$t" ] || continue
                printf '%s,%s,%s\n' "$(cat "$h/name")" "$(cat "${t%_input}_label" 2>/dev/null || basename "$t")" "$(cat "$t")"
            done
        done
    } > "$out/temperatures.csv"
    {
        echo "supply,type,online,status,capacity"
        for p in /sys/class/power_supply/*; do
            printf '%s,%s,%s,%s,%s\n' "${p##*/}" "$(cat "$p/type" 2>/dev/null)" "$(cat "$p/online" 2>/dev/null)" \
                "$(cat "$p/status" 2>/dev/null)" "$(cat "$p/capacity" 2>/dev/null)"
        done
    } > "$out/power_supply.csv"
elif [ "$os" = Darwin ]; then
    cap bench_md5.txt md5 -q build/bench
    cap otool.txt otool -L build/bench
    cap sw_vers.txt sw_vers
    cap sysctl_hw.txt sysctl hw machdep.cpu
    cap pmset_batt.txt pmset -g batt
    cap pmset_therm.txt pmset -g therm
    cap loadavg.txt sysctl -n vm.loadavg
fi
