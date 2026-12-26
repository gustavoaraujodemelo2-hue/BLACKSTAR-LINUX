#!/usr/bin/env bash
set -Eeuo pipefail

umask 077
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REDACTOR="$SCRIPT_DIR/blackstar-redact.py"
OUT="${1:-}"
if [[ -n "$OUT" ]]; then
    mkdir -p "$(dirname "$OUT")"
    set -o noclobber
    if ! exec {REPORT_FD}>"$OUT"; then
        set +o noclobber
        echo "Refusing existing or unsafe report target: $OUT" >&2
        exit 1
    fi
    set +o noclobber
    exec > >(python3 "$REDACTOR" | tee "/proc/$BASHPID/fd/$REPORT_FD") 2>&1
    printf 'Report file: %s\n' "$(basename "$OUT")"
else
    exec > >(python3 "$REDACTOR") 2>&1
fi

section() {
    printf '\n===== %s =====\n' "$1"
}

section "BRASIL Linux hardware audit"
date -u
section "System"
printf 'Kernel: '
uname -r
printf 'Architecture: '
uname -m
cat /etc/os-release 2>/dev/null || true
section "CPU"
lscpu 2>&1 || true
section "Memory"
free -h 2>&1 || true
grep -E 'MemTotal|MemAvailable|SwapTotal|SwapFree' /proc/meminfo 2>/dev/null || true
section "Graphics and PCI"
lspci -nnk 2>&1 | grep -A4 -Ei 'VGA|3D|Display|Audio|Network|Ethernet' || true
section "OpenGL"
if command -v glxinfo >/dev/null 2>&1; then
    timeout 15 glxinfo -B 2>&1 || true
else
    echo "glxinfo not installed or no graphical session."
fi
section "Vulkan"
if command -v vulkaninfo >/dev/null 2>&1; then
    timeout 20 vulkaninfo --summary 2>&1 || true
else
    echo "vulkaninfo not installed."
fi
section "Power and CPU policy"
if command -v powerprofilesctl >/dev/null 2>&1; then
    powerprofilesctl get 2>&1 || true
    powerprofilesctl list 2>&1 || true
else
    echo "power-profiles-daemon not installed."
fi
if command -v cpupower >/dev/null 2>&1; then
    cpupower frequency-info 2>&1 || true
fi
section "zRAM and swap"
if command -v zramctl >/dev/null 2>&1; then
    zramctl 2>&1 || true
fi
swapon --show 2>&1 || true
section "Storage"
lsblk -o NAME,TYPE,SIZE,ROTA,TRAN,FSTYPE 2>&1 || true
section "Sensors"
if command -v sensors >/dev/null 2>&1; then
    sensors 2>&1 || true
else
    echo "lm-sensors not installed."
fi
section "Benchmark tooling"
if command -v sysbench >/dev/null 2>&1; then
    sysbench --version
else
    echo "sysbench not installed."
fi
echo "Audit complete. This report describes the current machine; it does not certify performance."
