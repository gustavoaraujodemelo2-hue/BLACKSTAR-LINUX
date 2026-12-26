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

read_sysfs() {
    local path="$1"
    if [[ -r "$path" ]]; then
        printf '%s: ' "$path"
        cat "$path"
    fi
}

section "BRASIL Linux Machinist MR9A PRO read-only audit"
date -u
printf 'Kernel: '
uname -r
printf 'Architecture: '
uname -m

section "DMI identity (serial numbers intentionally excluded)"
if command -v dmidecode >/dev/null 2>&1 && [[ $EUID -eq 0 ]]; then
    for key in bios-vendor bios-version bios-release-date \
        system-manufacturer system-product-name system-version \
        baseboard-manufacturer baseboard-product-name baseboard-version; do
        value="$(dmidecode --string "$key" 2>/dev/null || true)"
        printf '%-26s %s\n' "$key" "${value:-unavailable}"
    done
else
    echo "dmidecode unavailable or audit not running as root; DMI details skipped."
fi

section "CPU and memory topology"
lscpu 2>&1 || true
awk '/MemTotal|MemAvailable|SwapTotal|SwapFree/ { print }' /proc/meminfo 2>/dev/null || true

section "PCI inventory and bound drivers"
if command -v lspci >/dev/null 2>&1; then
    lspci -nnk 2>&1 || true
else
    echo "pciutils/lspci unavailable."
fi

section "PCIe negotiated link state"
shopt -s nullglob
for device in /sys/bus/pci/devices/*; do
    [[ -r "$device/vendor" && -r "$device/device" ]] || continue
    vendor="$(<"$device/vendor")"
    product="$(<"$device/device")"
    [[ -r "$device/current_link_speed" || -r "$device/current_link_width" ]] || continue
    printf '%s %s:%s ' "${device##*/}" "$vendor" "$product"
    speed="$(cat "$device/current_link_speed" 2>/dev/null || echo unavailable)"
    width="$(cat "$device/current_link_width" 2>/dev/null || echo unavailable)"
    printf 'speed=%s width=%s\n' "$speed" "$width"
done

section "IOMMU and kernel fault indicators"
if compgen -G '/sys/kernel/iommu_groups/*' >/dev/null; then
    printf 'IOMMU groups: '
    find /sys/kernel/iommu_groups -mindepth 1 -maxdepth 1 -type d | wc -l
else
    echo "No IOMMU groups exposed by the running kernel."
fi
if command -v journalctl >/dev/null 2>&1; then
    journalctl -k -b --no-pager 2>/dev/null |
        grep -Ei 'AER:|IOMMU|DMAR|EDAC|MCE|hardware error|uncorrected' | tail -n 120 || true
fi

section "EDAC and memory-controller telemetry"
if [[ -d /sys/devices/system/edac/mc ]]; then
    find /sys/devices/system/edac/mc -maxdepth 3 -type f \
        \( -name '*count' -o -name 'reset' \) -print 2>/dev/null | sort
    for file in /sys/devices/system/edac/mc/mc*/{ce_count,ue_count}; do
        [[ -r "$file" ]] && printf '%s: %s\n' "$file" "$(cat "$file")"
    done
else
    echo "EDAC memory-controller interface not exposed."
fi

section "Hardware monitoring (no module loading or sensor probing)"
if command -v sensors >/dev/null 2>&1; then
    sensors 2>&1 || true
else
    echo "lm-sensors unavailable; reporting existing hwmon nodes only."
fi
for hwmon in /sys/class/hwmon/hwmon*; do
    [[ -d "$hwmon" ]] || continue
    printf '%s name=%s device=%s\n' "$hwmon" \
        "$(cat "$hwmon/name" 2>/dev/null || echo unknown)" \
        "$(readlink -f "$hwmon/device" 2>/dev/null || echo unknown)"
done

section "ACPI and power interfaces"
printf 'ACPI tables: '
find /sys/firmware/acpi/tables -maxdepth 1 -type f 2>/dev/null | wc -l
for path in /sys/firmware/acpi/pm_profile /sys/power/state /sys/power/mem_sleep; do
    read_sysfs "$path"
done

section "Storage controllers"
if command -v lsblk >/dev/null 2>&1; then
    lsblk -o NAME,TYPE,SIZE,ROTA,TRAN,FSTYPE 2>&1 || true
fi

echo
echo "Audit finished. Read-only collection only; no hardware settings were changed."
