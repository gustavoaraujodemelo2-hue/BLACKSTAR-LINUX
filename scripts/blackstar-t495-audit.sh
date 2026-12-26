#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

VERSION="1.4"
STAMP="$(date -u +%Y%m%d-%H%M%S)"
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
REDACTOR="$SCRIPT_DIR/blackstar-redact.py"
REPORT="${1:-${HOME:-/tmp}/BRASIL-T495-audit-${STAMP}.txt}"

# bluetoothctl may include the host name in its controller listing. Pass the
# detected hostname to the privacy filter unless the caller supplied one.
if command -v hostname >/dev/null 2>&1; then
    detected_hostname="$(hostname 2>/dev/null || true)"
    if [[ -n "$detected_hostname" && -z "${BLACKSTAR_REDACT_HOSTNAME:-}" ]]; then
        export BLACKSTAR_REDACT_HOSTNAME="$detected_hostname"
    fi
fi

if ! command -v python3 >/dev/null 2>&1 || [[ ! -r "$REDACTOR" ]]; then
    echo "Required privacy redactor or Python runtime is unavailable." >&2
    exit 1
fi

REPORT_DIR="$(dirname -- "$REPORT")"
if ! mkdir -p -- "$REPORT_DIR"; then
    echo "Cannot create the T495 report directory." >&2
    exit 1
fi
if [[ -L "$REPORT" ]]; then
    echo "Refusing a symlink report target." >&2
    exit 1
fi

set -o noclobber
if ! exec {REPORT_FD}>"$REPORT"; then
    set +o noclobber
    echo "Refusing an existing or unsafe T495 report target." >&2
    exit 1
fi
set +o noclobber
exec > >(python3 "$REDACTOR" | tee "/proc/$BASHPID/fd/$REPORT_FD") 2>&1

has() { command -v "$1" >/dev/null 2>&1; }
section() { printf '\n===== %s =====\n' "$1"; }
value() {
    local label="$1" file="$2"
    if [[ -r "$file" ]]; then
        printf '%s: %s\n' "$label" "$(<"$file")"
    else printf '%s: unavailable\n' "$label"; fi
}
printf 'BRASIL Linux ThinkPad T495 hardware inventory\n'
printf 'Version: %s\nUTC: %s\n' "$VERSION" "$(date -u --iso-8601=seconds)"
printf 'Report file: %s\nMode: read-only; no settings, drivers, firmware or services are changed.\n' "$(basename "$REPORT")"
printf 'Privacy: no serial numbers, UUIDs, MAC/IP addresses, WWAN identifiers or user account names are intentionally collected.\n'

section "MODEL AND FIRMWARE"
value "System vendor" /sys/class/dmi/id/sys_vendor
value "Product name" /sys/class/dmi/id/product_name
value "Board name" /sys/class/dmi/id/board_name
value "BIOS version" /sys/class/dmi/id/bios_version
value "BIOS release date" /sys/class/dmi/id/bios_date
if [[ -d /sys/firmware/efi ]]; then echo "Boot mode: UEFI"; else echo "Boot mode: Legacy BIOS or EFI variables unavailable"; fi
if has mokutil; then mokutil --sb-state 2>&1 || true; else echo "Secure Boot state: mokutil unavailable (not inferred)"; fi
if [[ -d /sys/class/tpm ]]; then
    printf 'TPM devices: '
    find /sys/class/tpm -mindepth 1 -maxdepth 1 -type l -printf '%f ' 2>/dev/null || true
    printf '\n'
else echo "TPM devices: none exposed in sysfs"; fi

section "OPERATING SYSTEM AND CPU"
printf 'Distribution: '
if [[ -r /etc/os-release ]]; then
    . /etc/os-release
    printf '%s' "${PRETTY_NAME:-unknown}"
    if [[ -n "${BRASIL_BASE_VERSION:-}" ]]; then
        printf ' (base Debian %s, %s)' "${BRASIL_BASE_VERSION}" "${BRASIL_BASE_CODENAME:-}"
    elif [[ -n "${VERSION_ID:-}" ]]; then
        printf ' (%s)' "${VERSION_ID}"
    fi
    printf '\n'
else echo "unknown"; fi
printf 'Kernel: %s\nArchitecture: %s\n' "$(uname -r)" "$(uname -m)"
if has lscpu; then
    lscpu | grep -E '^(Model name|Vendor ID|CPU\(s\)|Thread\(s\) per core|Core\(s\) per socket|Socket\(s\)|CPU max MHz|CPU min MHz):' || true
else echo "lscpu not installed"; fi
if [[ -r /proc/cpuinfo ]]; then
    grep -m1 '^model name[[:space:]]*:' /proc/cpuinfo || true
    grep -m1 '^microcode[[:space:]]*:' /proc/cpuinfo || echo "Microcode revision: unavailable in /proc/cpuinfo"
fi

section "PCI DEVICES AND DRIVER BINDINGS"
if has lspci; then
    lspci -nnk 2>&1 | grep -A3 -Ei 'VGA compatible controller|3D controller|Display controller|Network controller|Ethernet controller|Audio device|Multimedia controller|Non-Volatile memory controller|USB controller|SD Host controller|Signal processing controller|Communication controller' || true
else echo "pciutils/lspci not installed"; fi

section "USB DEVICES"
if has lsusb; then
    lsusb 2>&1 || true
    echo "-- USB topology and bound drivers --"
    lsusb -t 2>&1 || true
else echo "usbutils/lsusb not installed"; fi

section "CAMERA AND VIDEO CAPTURE"
video_found=0
for video in /sys/class/video4linux/video*; do
    [[ -e "$video" ]] || continue
    video_found=1
    printf '[%s] ' "$(basename "$video")"
    if [[ -r "$video/name" ]]; then printf 'name: %s' "$(<"$video/name")"; fi
    driver_link="$(readlink -f "$video/device/driver" 2>/dev/null || true)"
    if [[ -n "$driver_link" ]]; then printf ' | driver: %s' "$(basename "$driver_link")"; fi
    printf '\n'
done
if ((video_found == 0)); then
    echo "No /sys/class/video4linux nodes exposed."
fi
if has v4l2-ctl; then
    echo "-- V4L2 capture devices --"
    v4l2-ctl --list-devices 2>&1 || true
else
    echo "v4l2-ctl unavailable; no video utility is installed by this audit."
fi

section "WIRELESS AND BLUETOOTH"
if has rfkill; then rfkill list 2>&1 || true; else echo "rfkill not installed"; fi
if has bluetoothctl; then
    bluetoothctl list 2>&1 | sed -E 's/(Controller )[[:xdigit:]:]{17}/\1[MAC-REDACTED]/g' || true
else echo "bluetoothctl not installed"; fi
if has iw; then iw phy 2>&1 | grep -E 'Wiphy|Band |Frequencies:|Supported interface modes:| MHz' | head -n 80 || true; else echo "iw not installed"; fi
echo "Network interface names and MAC/IP addresses intentionally omitted."

section "AUDIO CODECS AND SOUND SERVER"
shopt -s nullglob
CODEC_FILES=(/proc/asound/card*/codec#*)
if (("${#CODEC_FILES[@]}")); then
    for codec_file in "${CODEC_FILES[@]}"; do
        printf '%s\n' "$(basename "$(dirname "$codec_file")")"
        grep -E '^(Codec:|Address:|Vendor Id:|Subsystem Id:|Revision Id:)' "$codec_file" || true
    done
else echo "No HDA codec files exposed under /proc/asound."; fi
if has aplay; then aplay -l 2>&1 || true; else echo "alsa-utils/aplay not installed"; fi
if has pactl; then pactl info 2>&1 | grep -E '^(Server Name|Server Version|Default Sink|Default Source):' || true; else echo "pulseaudio-utils/pactl not installed"; fi

section "INPUT AND THINKPAD PLATFORM"
if [[ -r /proc/bus/input/devices ]]; then
    echo "-- Kernel input devices (names and handlers; physical paths omitted) --"
    awk '
        /^I: Bus=/ { if (seen) print ""; print; seen=1; next }
        /^N: Name=/ { print; next }
        /^H: Handlers=/ { print; next }
        /^$/ { seen=0 }
    ' /proc/bus/input/devices
else echo "Kernel input-device inventory unavailable"; fi
if has libinput; then libinput list-devices 2>&1 | grep -E '^(Device:|Kernel:|Group:|Capabilities:|  -)' || true; else echo "libinput CLI not installed; kernel input inventory above is used instead"; fi
if [[ -d /sys/bus/platform/drivers/thinkpad_acpi ]]; then echo "thinkpad_acpi driver directory: present"; else echo "thinkpad_acpi driver directory: not present"; fi
if [[ -d /sys/devices/platform/thinkpad_acpi ]]; then
    echo "thinkpad_acpi platform device: present"
    for item in fan_control hotkey_mask hotkey_all_mask; do
        [[ -r "/sys/devices/platform/thinkpad_acpi/$item" ]] && printf '%s: readable\n' "$item"
    done
else echo "thinkpad_acpi platform device: not exposed"; fi
echo "No key events are captured; test Fn keys, TrackPoint and touchpad interactively."

section "BATTERY, BACKLIGHT AND POWER"
for supply in /sys/class/power_supply/*; do
    [[ -e "$supply" ]] || continue
    printf '[%s]\n' "$(basename "$supply")"
    for field in type status present capacity energy_now energy_full energy_full_design charge_now charge_full charge_full_design cycle_count power_now voltage_now online; do
        file="$supply/$field"
        [[ -r "$file" ]] && printf '  %s: %s\n' "$field" "$(<"$file")"
    done
done
for backlight in /sys/class/backlight/*; do
    [[ -e "$backlight" ]] || continue
    printf '[backlight %s]\n' "$(basename "$backlight")"
    for field in type max_brightness actual_brightness brightness; do
        file="$backlight/$field"
        [[ -r "$file" ]] && printf '  %s: %s\n' "$field" "$(<"$file")"
    done
done
if has powerprofilesctl; then
    echo "-- power-profiles-daemon profile and backend listing --"
    powerprofilesctl 2>&1 || true
    printf 'Selected profile: '
    powerprofilesctl get 2>&1 || true
fi
echo "-- CPUFreq policies --"
for policy in /sys/devices/system/cpu/cpufreq/policy*; do
    [[ -d "$policy" ]] || continue
    printf '[%s]\n' "$(basename "$policy")"
    for field in scaling_driver scaling_governor scaling_available_governors; do
        [[ -r "$policy/$field" ]] && printf '  %s: %s\n' "$field" "$(<"$policy/$field")"
    done
done
value "AMD P-State status" /sys/devices/system/cpu/amd_pstate/status

section "AMD GPU POWER ACTION (READ-ONLY)"
if has powerprofilesctl; then
    echo "-- Power Profiles Daemon amdgpu_dpm action --"
    powerprofilesctl list-actions 2>&1 | awk '
        /Action: amdgpu_dpm/ { show = 1 }
        show { print }
        show && /^$/ { exit }
    ' || true
else
    echo "powerprofilesctl unavailable; AMDGPU DPM action state not queried."
fi
t495_gpu_dpm_found=0
for pci_device in /sys/bus/pci/devices/*; do
    [[ -r "$pci_device/vendor" && -r "$pci_device/device" ]] || continue
    [[ "$(<"$pci_device/vendor")" == "0x1002" ]] || continue
    [[ "$(<"$pci_device/device")" == "0x15d8" ]] || continue
    driver_path="$(readlink -f "$pci_device/driver" 2>/dev/null || true)"
    [[ "$(basename "$driver_path")" == "amdgpu" ]] || continue
    dpm_control="$pci_device/power_dpm_force_performance_level"
    if [[ -r "$dpm_control" ]]; then
        printf 'Radeon Vega 10 DPM state: %s\n' "$(<"$dpm_control")"
        t495_gpu_dpm_found=1
    fi
done
if ((t495_gpu_dpm_found == 0)); then
    echo "Radeon Vega 10 DPM control unavailable; no change attempted."
fi

section "DISPLAY CONNECTORS"
display_found=0
for connector in /sys/class/drm/card*-*/; do
    [[ -r "$connector/status" ]] || continue
    display_found=1
    printf '[%s] status: %s\n' "$(basename "$connector")" "$(<"$connector/status")"
    if [[ -r "$connector/modes" ]]; then
        sed -n '1,8p' "$connector/modes" | sed 's/^/  mode: /'
    fi
done
((display_found)) || echo "DRM connector status unavailable"

section "THERMAL SENSORS"
if has sensors; then sensors 2>&1 || true; else echo "lm-sensors/sensors not installed"; fi
for zone in /sys/class/thermal/thermal_zone*; do
    [[ -r "$zone/type" && -r "$zone/temp" ]] || continue
    raw="$(<"$zone/temp")"
    if [[ "$raw" =~ ^[0-9]+$ ]]; then
        temp="$(awk -v value="$raw" 'BEGIN {printf "%.1f", value / 1000}')"
        printf '%s: %s°C\n' "$(<"$zone/type")" "$temp"
    fi
done
echo "Fan control is not modified; firmware remains in control."

section "STORAGE"
if has lsblk; then lsblk -o NAME,TYPE,SIZE,ROTA,TRAN,FSTYPE 2>&1 || true; else echo "util-linux/lsblk not installed"; fi

section "FIRMWARE AND DEVICE-SUPPORT PACKAGES"
if has dpkg-query; then
    for package in firmware-amd-graphics firmware-iwlwifi firmware-realtek amd64-microcode intel-microcode fprintd libfprint-2-2 fwupd libpam-fprintd; do
        dpkg-query -W -f='${Package} ${Version} ${db:Status-Abbrev}\n' "$package" 2>/dev/null ||
            printf '%s: not installed or not known to dpkg\n' "$package"
    done
else echo "dpkg-query unavailable; package status omitted"; fi

section "FIRMWARE FILES"
for firmware_dir in /usr/lib/firmware/amdgpu /usr/lib/firmware/rtw88 /usr/lib/firmware/rtl_bt; do
    if [[ -d "$firmware_dir" ]]; then
        count="$(find "$firmware_dir" -maxdepth 1 -type f 2>/dev/null | wc -l)"
        printf '%s: present (%s top-level files)\n' "$firmware_dir" "$count"
    else printf '%s: absent\n' "$firmware_dir"; fi
done

# Debian Trixie ships Intel firmware files directly under /usr/lib/firmware,
# not necessarily inside an /iwlwifi/ subdirectory.
shopt -s nullglob
IWLWIFI_9260_FILES=(
    /usr/lib/firmware/iwlwifi-9260*.ucode
    /usr/lib/firmware/intel/iwlwifi/iwlwifi-9260*.ucode
)
if (("${#IWLWIFI_9260_FILES[@]}")); then
    printf 'Intel Wireless-AC 9260 firmware files:'
    printf ' %s' "${IWLWIFI_9260_FILES[@]##*/}"
    printf '\n'
else
    echo "Intel Wireless-AC 9260 firmware file: not found in current root filesystem"
fi

section "KERNEL DRIVER AND FIRMWARE WARNINGS"
if has journalctl; then
    journalctl -b -k --no-pager -p warning -o cat 2>/dev/null |
        grep -Ei 'amdgpu|firmware|iwlwifi|rtw|bluetooth|snd|hda|thinkpad|acpi|i2c|usb|nvme|uvcvideo|video4linux|v4l2|error|failed|timeout' |
        sed -E \
            -e 's/([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}/[MAC-REDACTED]/gI' \
            -e 's/[[:xdigit:]]{8}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{12}/[UUID-REDACTED]/gI' \
            -e 's/[0-9]{1,3}(\.[0-9]{1,3}){3}/[IP-REDACTED]/g' \
            -e 's/([[:xdigit:]]{0,4}:){2,7}[[:xdigit:]]{0,4}/[IPV6-REDACTED]/gI' \
            -e 's#/home/[^/[:space:]]+#/home/[USER]#g' | tail -n 120 || true
else echo "systemd journal unavailable; kernel warning excerpt omitted"; fi

section "MANUAL TESTS REQUIRED"
cat <<'EOF'
[ ] Boot live media in UEFI and verify internal storage.
[ ] Verify panel resolution, refresh rate and brightness keys.
[ ] Verify every Fn key, keyboard, TrackPoint and touchpad gestures.
[ ] Test Wi-Fi connection, roaming and reconnect after resume.
[ ] Pair Bluetooth audio/HID device and reconnect after resume.
[ ] Test Ethernet link and sustained transfer.
[ ] Test internal speakers, headphone jack, microphone and mute keys.
[ ] Test webcam and privacy indicator/shutter.
[ ] Test every USB-A/USB-C port, charging, HDMI and USB-C DisplayPort.
[ ] Test SD reader and fingerprint reader if physically installed.
[ ] Test battery operation, charging, idle power and sustained thermals.
[ ] Repeat suspend/resume on AC and battery; recheck all devices after wake.
EOF

section "SUMMARY"
printf 'Inventory complete. Report file: %s\n' "$(basename "$REPORT")"
printf 'This is an inventory, not a compatibility pass. Missing tools/devices must be interpreted against the actual hardware configuration.\n'
printf 'Review the report before sharing it; metadata may still reveal system details.\n'
