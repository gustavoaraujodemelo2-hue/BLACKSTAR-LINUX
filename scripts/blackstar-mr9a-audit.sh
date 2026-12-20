#!/usr/bin/env bash
set -Eeuo pipefail

umask 077
STAMP="$(date +%Y%m%d-%H%M%S)"
REPORT="${1:-${HOME:-/tmp}/BLACKSTAR-MR9A-audit-${STAMP}.txt}"

# Open the destination atomically with noclobber: never follow a pre-existing
# symlink, truncate an existing report, or let tee reopen a path after checks.
if ! mkdir -p "$(dirname "$REPORT")" 2>/dev/null; then
    REPORT=""
fi
if [[ -n "$REPORT" ]]; then
    set -o noclobber
    if ! { exec 3>"$REPORT"; } 2>/dev/null; then
        REPORT=""
    fi
    set +o noclobber
fi
REPORT_FALLBACK=0
if [[ -z "$REPORT" ]]; then
    REPORT_DIR="$(mktemp -d -p /tmp "BLACKSTAR-MR9A-audit-${STAMP}.XXXXXX")" || {
        echo "ERRO: não foi possível criar um diretório privado para o relatório em /tmp." >&2
        exit 1
    }
    REPORT="$REPORT_DIR/report.txt"
    set -o noclobber
    if ! { exec 3>"$REPORT"; } 2>/dev/null; then
        set +o noclobber
        rmdir "$REPORT_DIR" 2>/dev/null || true
        echo "ERRO: não foi possível abrir um relatório privado em /tmp." >&2
        exit 1
    fi
    set +o noclobber
    REPORT_FALLBACK=1
fi
# Keep the already-open, mode-0600 file descriptor; tee must not reopen REPORT.
exec > >(tee /dev/fd/3) 2>&1
if ((REPORT_FALLBACK)); then
    echo "[WARN] O destino solicitado não pôde ser criado com segurança; relatório salvo em diretório privado /tmp."
fi

# Redact common host/network identifiers before displaying or saving diagnostics.
redact_sensitive() {
    sed -E \
        -e 's/[[:xdigit:]]{8}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{12}/[UUID-REDACTED]/g' \
        -e 's/([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}/[MAC-REDACTED]/g' \
        -e 's/([0-9]{1,3}\.){3}[0-9]{1,3}/[IP-REDACTED]/g' \
        -e 's#/(home/[^/[:space:]]+|root)(/[^[:space:]]*)?#[HOME-REDACTED]#g'
}

REPORT_DISPLAY="$REPORT"
if [[ -n "${HOME:-}" && "$REPORT" == "$HOME/"* ]]; then
    REPORT_DISPLAY="[HOME]/${REPORT#"$HOME"/}"
elif [[ "$REPORT" =~ ^/(home/[^/]+|root)(/.*)?$ ]]; then
    REPORT_DISPLAY="[HOME]${BASH_REMATCH[2]:-/}"
fi

section() {
    printf '\n===== %s =====\n' "$1"
}

read_dmi() {
    local key="$1"
    local value=""

    if command -v dmidecode >/dev/null 2>&1 && [[ "$EUID" -eq 0 ]]; then
        value="$(dmidecode -s "$key" 2>/dev/null || true)"
        if [[ -n "$value" ]]; then
            printf '%s\n' "${value%%$'\n'*}"
            return 0
        fi
    fi

    case "$key" in
    baseboard-manufacturer) cat /sys/class/dmi/id/board_vendor 2>/dev/null || true ;;
    baseboard-product-name) cat /sys/class/dmi/id/board_name 2>/dev/null || true ;;
    baseboard-version) cat /sys/class/dmi/id/board_version 2>/dev/null || true ;;
    bios-vendor) cat /sys/class/dmi/id/bios_vendor 2>/dev/null || true ;;
    bios-version) cat /sys/class/dmi/id/bios_version 2>/dev/null || true ;;
    bios-release-date) cat /sys/class/dmi/id/bios_date 2>/dev/null || true ;;
    system-product-name) cat /sys/class/dmi/id/product_name 2>/dev/null || true ;;
    esac
}

printf 'BLACKSTAR-LINUX — MACHINIST MR9A PRO PLATFORM AUDIT\n'
printf 'Version: 1.16\nDate UTC: %s\n' "$(date -u --iso-8601=seconds)"
printf 'Report: %s\n' "$REPORT_DISPLAY"
printf 'Mode: read-only; no modules loaded, settings changed, or firmware writes.\n'

section "OPERATING SYSTEM AND KERNEL"
if [[ -r /etc/os-release ]]; then
    . /etc/os-release
    printf 'Distribution: %s %s\n' "${PRETTY_NAME:-unknown}" "${VERSION_CODENAME:-}"
fi
printf 'Kernel: '
uname -srmo 2>/dev/null || echo 'unknown'
printf 'Architecture: '
dpkg --print-architecture 2>/dev/null || uname -m

section "BOARD AND FIRMWARE IDENTIFICATION"
BOARD_VENDOR="$(read_dmi baseboard-manufacturer)"
BOARD_NAME="$(read_dmi baseboard-product-name)"
BOARD_VERSION="$(read_dmi baseboard-version)"
BIOS_VENDOR="$(read_dmi bios-vendor)"
BIOS_VERSION="$(read_dmi bios-version)"
BIOS_DATE="$(read_dmi bios-release-date)"
printf 'Board vendor: %s\nBoard product: %s\nBoard version: %s\n' "${BOARD_VENDOR:-unknown}" "${BOARD_NAME:-unknown}" "${BOARD_VERSION:-unknown}"
printf 'BIOS vendor: %s\nBIOS version: %s\nBIOS date: %s\n' "${BIOS_VENDOR:-unknown}" "${BIOS_VERSION:-unknown}" "${BIOS_DATE:-unknown}"
BOARD_ID="$(printf '%s %s %s' "$BOARD_VENDOR" "$BOARD_NAME" "$BOARD_VERSION" | tr '[:lower:]' '[:upper:]')"
if grep -q 'MACHINIST' <<<"$BOARD_ID" && grep -q 'MR9A' <<<"$BOARD_ID" && grep -q 'PRO' <<<"$BOARD_ID"; then
    if grep -Eq 'V?1[.]2|REV[.]?1[.]2' <<<"$BOARD_ID"; then
        echo '[MATCH] DMI strings identify MACHINIST MR9A PRO V1.2.'
    else
        echo '[PARTIAL] MR9A PRO identified, but DMI does not confirm PCB revision 1.2.'
    fi
else
    echo '[INFO] DMI does not conclusively identify MR9A PRO V1.2; compare the physical PCB silkscreen.'
fi

section "CPU AND POWER MANAGEMENT"
if command -v lscpu >/dev/null 2>&1; then
    lscpu | grep -E '^(Vendor ID|CPU family|Model:|Stepping:|Model name|CPU\(s\)|Thread\(s\) per core|Core\(s\) per socket|Socket\(s\)):' || true
fi
printf 'Intel microcode (first CPU): '
awk -F ': ' '/^microcode[[:space:]]*:/ { print $2; exit }' /proc/cpuinfo 2>/dev/null || true
printf 'Intel pstate status: '
if [[ -r /sys/devices/system/cpu/intel_pstate/status ]]; then
    cat /sys/devices/system/cpu/intel_pstate/status
else
    echo 'not exposed'
fi
printf 'cpufreq driver: '
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_driver 2>/dev/null || echo 'not exposed'
printf 'cpufreq governor: '
cat /sys/devices/system/cpu/cpu0/cpufreq/scaling_governor 2>/dev/null || echo 'not exposed'
for cpu in /sys/devices/system/cpu/cpu0/cpuidle/state*; do
    [[ -d "$cpu" ]] || continue
    printf 'CPU idle state: %s — ' "$(basename "$cpu")"
    cat "$cpu/name" 2>/dev/null || echo unknown
done
echo 'Current per-core frequency (sysfs, when exposed):'
for cpu in /sys/devices/system/cpu/cpu[0-9]*; do
    [[ -r "$cpu/cpufreq/scaling_cur_freq" ]] || continue
    khz="$(cat "$cpu/cpufreq/scaling_cur_freq" 2>/dev/null || true)"
    [[ "$khz" =~ ^[0-9]+$ ]] || continue
    printf '  %s: %s MHz\n' "$(basename "$cpu")" "$((khz / 1000))"
done
echo 'Thermal-throttle counters (non-zero counters indicate recorded throttling events):'
for counter in /sys/devices/system/cpu/cpu*/thermal_throttle/*_throttle_count; do
    [[ -r "$counter" ]] || continue
    value="$(cat "$counter" 2>/dev/null || true)"
    printf '  %s: %s\n' "$counter" "${value:-unavailable}"
done
printf 'Kernel command line: '
cat /proc/cmdline 2>/dev/null | redact_sensitive || true

section "SECURE BOOT AND UEFI STATE"
if [[ -d /sys/firmware/efi ]]; then
    echo 'Boot mode: UEFI'
else
    echo 'Boot mode: Legacy BIOS/CSM or EFI runtime unavailable'
fi
if command -v mokutil >/dev/null 2>&1; then
    mokutil --sb-state 2>&1 || true
elif [[ -r /sys/firmware/efi/efivars ]]; then
    echo 'EFI variables are exposed; install mokutil for a direct Secure Boot state query.'
else
    echo 'Secure Boot state cannot be queried in this boot mode.'
fi
echo 'Note: Linux reports the active Secure Boot state, not every setup option shown in firmware.'

section "SMBIOS MEMORY AND NUMA INVENTORY"
echo 'SMBIOS Type 16 physical memory arrays and Type 17 installed memory devices:'
if command -v dmidecode >/dev/null 2>&1 && [[ "$EUID" -eq 0 ]]; then
    dmidecode --type 16,17 2>/dev/null | grep -E '^(Physical Memory Array|Memory Device|[[:space:]]+(Location|Use|Error Correction Type|Maximum Capacity|Number Of Devices|Size|Form Factor|Locator|Bank Locator|Type|Type Detail|Speed|Configured Memory Speed|Rank|Configured Voltage|Minimum Voltage|Maximum Voltage):)' | redact_sensitive || true
else
    echo 'dmidecode SMBIOS Type 16/17 inventory unavailable (requires root and dmidecode).'
fi
echo 'Note: dmidecode reads SMBIOS Type 17 records; it does not read raw SPD EEPROM data.'
echo 'SMBIOS Type 16 physical memory arrays and SMBIOS Type 17 installed memory devices are firmware-reported inventory, not proof of confirmed physical channel count.'
echo 'EDAC memory-controller attributes (when exposed by the kernel):'
if [[ -d /sys/devices/system/edac/mc ]]; then
    find /sys/devices/system/edac/mc -type f \( -name dimm_mem_type -o -name dimm_edac_mode -o -name dimm_label -o -name dimm_location -o -name size_mb \) -print 2>/dev/null | sort | while IFS= read -r attribute; do
        [[ -r "$attribute" ]] || continue
        printf '  %s: %s\\n' "$(basename "$attribute")" "$(cat "$attribute" 2>/dev/null || echo unavailable)"
    done
else
    echo 'No EDAC memory-controller topology exposed.'
fi
echo 'NUMA memory-node topology:'
if command -v numactl >/dev/null 2>&1; then
    numactl --hardware 2>&1 | redact_sensitive || true
elif [[ -d /sys/devices/system/node ]]; then
    for node in /sys/devices/system/node/node[0-9]*; do
        [[ -d "$node" ]] || continue
        printf '  %s: ' "$(basename "$node")"
        cat "$node/meminfo" 2>/dev/null | grep -E 'MemTotal|MemFree' | tr '\n' ';' | sed 's/;*$//' || true
        printf '\n'
    done
else
    echo 'NUMA node topology unavailable.'
fi
echo 'Note: SMBIOS and EDAC metadata do not establish confirmed physical channel count; dmidecode does not read raw SPD EEPROM data.'

section "CHIPSET AND PCI INVENTORY"
if command -v lspci >/dev/null 2>&1; then
    lspci -nn | grep -Ei 'Host bridge|ISA bridge|LPC|SMBus|PCI bridge|VGA|3D|Display|Non-Volatile|Ethernet|Audio' || true
    echo
    lspci -nnk | grep -A3 -Ei 'VGA compatible controller|3D controller|Display controller' || true
else
    echo 'lspci unavailable; install pciutils.'
fi

section "GPU DRIVER AND GRAPHICS RUNTIME"
if command -v lspci >/dev/null 2>&1; then
    while IFS= read -r address; do
        [[ -n "$address" ]] || continue
        device="/sys/bus/pci/devices/$address"
        driver="$(readlink -f "$device/driver" 2>/dev/null || true)"
        vendor="$(cat "$device/vendor" 2>/dev/null || true)"
        product="$(cat "$device/device" 2>/dev/null || true)"
        printf 'GPU %s | vendor: %s | device: %s | bound driver: %s\n' "$address" "${vendor:-unknown}" "${product:-unknown}" "${driver##*/}"
        if [[ -r "$device/boot_vga" ]]; then
            printf '  boot_vga: %s\n' "$(cat "$device/boot_vga" 2>/dev/null || echo unknown)"
        fi
        for metric in mem_info_vram_total mem_info_vram_used mem_info_vis_vram_total mem_info_gtt_total; do
            if [[ -r "$device/$metric" ]]; then
                bytes="$(cat "$device/$metric" 2>/dev/null || true)"
                [[ "$bytes" =~ ^[0-9]+$ ]] && printf '  %s: %s bytes\n' "$metric" "$bytes"
            fi
        done
    done < <(lspci -D | awk '/(VGA compatible controller|3D controller|Display controller)/ {print $1}')
fi
if command -v glxinfo >/dev/null 2>&1; then
    echo 'OpenGL renderer and direct-rendering summary:'
    timeout 10 glxinfo -B 2>&1 | grep -Ei 'direct rendering:|OpenGL vendor string:|OpenGL renderer string:|OpenGL core profile version string:|OpenGL version string:' || true
else
    echo 'glxinfo unavailable; OpenGL runtime summary skipped.'
fi
if command -v vulkaninfo >/dev/null 2>&1; then
    echo 'Vulkan device summary:'
    timeout 15 vulkaninfo --summary 2>&1 | grep -Ei 'GPU[0-9]+:|deviceName|deviceType|driverName|driverInfo|apiVersion' | head -n 30 || true
else
    echo 'vulkaninfo unavailable; Vulkan runtime summary skipped.'
fi
echo 'Note: renderer output depends on the active display session; a live ISO may report software rendering if booted without the accelerated driver.'


section "DRM/KMS DISPLAY CONNECTORS AND SESSION"
echo 'DRM cards and bound drivers:'
DRM_CARD_FOUND=0
for drm_card in /sys/class/drm/card[0-9]*; do
    [[ -e "$drm_card" ]] || continue
    [[ "$(basename "$drm_card")" =~ ^card[0-9]+$ ]] || continue
    DRM_CARD_FOUND=1
    card_name="$(basename "$drm_card")"
    card_device="$(readlink -f "$drm_card/device" 2>/dev/null || true)"
    card_driver="$(readlink -f "$drm_card/device/driver" 2>/dev/null || true)"
    printf '  %s | device: %s | driver: %s\n' "$card_name" "${card_device:-unknown}" "${card_driver##*/}"
done
if ((DRM_CARD_FOUND == 0)); then
    echo 'No DRM card nodes found under /sys/class/drm.'
fi

echo 'Display connector state and advertised modes:'
DRM_CONNECTOR_FOUND=0
for connector in /sys/class/drm/card[0-9]*-*; do
    [[ -d "$connector" ]] || continue
    DRM_CONNECTOR_FOUND=1
    connector_name="$(basename "$connector")"
    connector_status="$(cat "$connector/status" 2>/dev/null || echo unavailable)"
    connector_enabled="$(cat "$connector/enabled" 2>/dev/null || echo unavailable)"
    printf '  %s | status: %s | enabled: %s\n' "$connector_name" "$connector_status" "$connector_enabled"
    if [[ -r "$connector/modes" ]]; then
        sed -n '1,12p' "$connector/modes" | sed 's/^/    advertised mode: /'
    fi
    if [[ -r "$connector/edid" ]]; then
        edid_bytes="$(wc -c <"$connector/edid" 2>/dev/null || echo 0)"
        printf '    EDID bytes: %s\n' "$edid_bytes"
        if ((edid_bytes > 0)) && command -v edid-decode >/dev/null 2>&1; then
            edid-decode "$connector/edid" 2>/dev/null | grep -Ei 'Manufacturer:|Display Product Name:|Display Size:|Image Size:' | head -n 8 | sed 's/^/    /' | redact_sensitive || true
        fi
    fi
done
if ((DRM_CONNECTOR_FOUND == 0)); then
    echo 'No DRM display connectors exposed by the kernel.'
fi

printf 'Session type: %s\nDesktop session: %s\nWayland display present: %s\nX11 display present: %s\n' \
    "${XDG_SESSION_TYPE:-unknown}" "${XDG_CURRENT_DESKTOP:-${DESKTOP_SESSION:-unknown}}" \
    "$([[ -n "${WAYLAND_DISPLAY:-}" ]] && echo yes || echo no)" \
    "$([[ -n "${DISPLAY:-}" ]] && echo yes || echo no)"
echo 'Important: connector status and advertised modes do not prove that a display is physically usable or that the desktop compositor selected a hardware-accelerated path. EDID serial identifiers are intentionally omitted. No display mode, connector, compositor or graphics setting is changed.'

section "GPU COMPUTE AND VIDEO ACCELERATION RUNTIMES"
echo 'DRM render nodes and access permissions:'
RENDER_NODE_FOUND=0
for render_node in /dev/dri/renderD*; do
    [[ -e "$render_node" ]] || continue
    RENDER_NODE_FOUND=1
    stat -c '  %n | mode: %a | owner: %U | group: %G' "$render_node" 2>/dev/null || echo "  $render_node exists; stat unavailable."
done
if ((RENDER_NODE_FOUND == 0)); then
    echo 'No DRM render nodes found under /dev/dri.'
fi

if command -v vainfo >/dev/null 2>&1; then
    echo 'VA-API driver/profile summary (per render node, bounded):'
    VA_NODE_FOUND=0
    for render_node in /dev/dri/renderD*; do
        [[ -e "$render_node" ]] || continue
        VA_NODE_FOUND=1
        echo "  Device: $render_node"
        VAINFO_OUTPUT="$(timeout 15 vainfo --display drm --device "$render_node" 2>&1 || true)"
        printf '%s\n' "$VAINFO_OUTPUT" | grep -Ei 'Driver version|VA-API version|VAProfile|VAEntrypoint|error|failed|permission|denied' | head -n 45 | redact_sensitive || true
        echo '  Codec profile classification (VA-API advertised entrypoints only):'
        printf '%s\n' "$VAINFO_OUTPUT" | awk '
            /VAProfile/ { profile=$1; sub(/:$/, "", profile) }
            /VAEntrypoint/ {
                entry=$NF
                codec="other"
                if (profile ~ /H264/) codec="H.264"
                else if (profile ~ /HEVC/) codec="HEVC"
                else if (profile ~ /VP9/) codec="VP9"
                else if (profile ~ /AV1/) codec="AV1"
                else if (profile ~ /MPEG2/) codec="MPEG-2"
                else if (profile ~ /VC1/) codec="VC-1"
                else if (profile ~ /JPEG/) codec="JPEG"
                if (entry == "VAEntrypointVLD") printf "    decode | %s | %s\\n", codec, profile
                else if (entry ~ /^VAEntrypointEnc/) printf "    encode | %s | %s\\n", codec, profile
            }
        ' | head -n 40
    done
    if ((VA_NODE_FOUND == 0)); then
        echo '  vainfo exists, but no render node is available to query.'
    fi
else
    echo 'vainfo unavailable; VA-API runtime/profile enumeration skipped.'
fi

if command -v clinfo >/dev/null 2>&1; then
    echo 'OpenCL platform/device summary (bounded):'
    timeout 15 clinfo 2>&1 | grep -Ei 'Number of platforms|Platform Name|Platform Vendor|Platform Version|Number of devices|Device Name|Device Vendor|Device Version|Driver Version|Device Type|error|failed|not found' | head -n 55 | redact_sensitive || true
else
    echo 'clinfo unavailable; OpenCL platform enumeration skipped.'
fi

if command -v rocminfo >/dev/null 2>&1; then
    echo 'ROCm/HSA agent summary (bounded):'
    timeout 15 rocminfo 2>&1 | grep -Ei 'Name:|Marketing Name:|Vendor Name:|Device Type:|Runtime Version:|Agent [0-9]+|error|failed|not found' | head -n 45 | redact_sensitive || true
else
    echo 'rocminfo unavailable; ROCm/HSA agent enumeration skipped.'
fi
if command -v rocm-smi >/dev/null 2>&1; then
    echo 'ROCm SMI device summary (bounded):'
    timeout 10 rocm-smi --showproductname --showdriverversion 2>&1 | head -n 35 | redact_sensitive || true
else
    echo 'rocm-smi unavailable; ROCm management summary skipped.'
fi

echo 'FFmpeg hardware acceleration methods and codec components (inventory only):'
if command -v ffmpeg >/dev/null 2>&1; then
    echo '  Hardware acceleration methods:'
    timeout 12 ffmpeg -hide_banner -hwaccels 2>&1 | sed -n '1,24p' | sed 's/^/    /' | redact_sensitive || true
    echo '  Hardware-related decoders:'
    timeout 15 ffmpeg -hide_banner -decoders 2>&1 | grep -Ei '(^|[[:space:]])(h264|hevc|vp9|av1|mpeg2video|vc1|mjpeg).*(_vaapi|_v4l2m2m|_qsv|_cuvid|_amf)|vaapi|v4l2m2m|drm_prime' | head -n 45 | redact_sensitive || true
    echo '  Hardware-related encoders:'
    timeout 15 ffmpeg -hide_banner -encoders 2>&1 | grep -Ei '(^|[[:space:]])(h264|hevc|vp9|av1|mpeg2video|vc1|mjpeg).*(_vaapi|_v4l2m2m|_qsv|_nvenc|_amf)|vaapi|v4l2m2m' | head -n 45 | redact_sensitive || true
    echo '  FFmpeg build configuration (hardware-related flags only):'
    timeout 8 ffmpeg -hide_banner -buildconf 2>&1 | grep -Ei 'enable-(vaapi|v4l2-m2m|libdrm|opencl|vulkan)' | head -n 20 || true
else
    echo 'ffmpeg unavailable; FFmpeg hardware codec inventory skipped.'
fi

echo 'GStreamer hardware video elements (plugin registry inventory only):'
if command -v gst-inspect-1.0 >/dev/null 2>&1; then
    for gst_plugin in vaapi v4l2codecs nvcodec vulkan; do
        GST_PLUGIN_OUTPUT="$(timeout 10 gst-inspect-1.0 "$gst_plugin" 2>&1 || true)"
        if [[ -n "$GST_PLUGIN_OUTPUT" ]] && ! grep -qiE 'No such element|No such plugin|not found' <<<"$GST_PLUGIN_OUTPUT"; then
            echo "  Plugin: $gst_plugin"
            printf '%s\n' "$GST_PLUGIN_OUTPUT" | grep -Ei 'Plugin Details|Name[[:space:]]|Description[[:space:]]|  [a-z0-9_]*(264|265|hevc|vp9|av1|decode|encode|transcode)[a-z0-9_]*:' | head -n 28 | sed 's/^/    /' | redact_sensitive || true
        else
            echo "  Plugin $gst_plugin: not registered."
        fi
    done
else
    echo 'gst-inspect-1.0 unavailable; GStreamer hardware element inventory skipped.'
fi
echo 'Important: FFmpeg/GStreamer component presence is not a successful hardware encode/decode test. Actual use depends on the selected device, codec profile, permissions, plugin build and application pipeline. No media is opened, encoded, decoded or benchmarked.'

echo 'Relevant installed userspace components (package database only):'
if command -v dpkg-query >/dev/null 2>&1; then
    dpkg-query -W -f='  ${binary:Package} ${Version} ${db:Status-Status}\n' 'mesa-va-drivers*' 'mesa-vulkan-drivers*' 'mesa-opencl-icd*' 'libva2' 'libva-drm2' 'vainfo' 'ocl-icd-libopencl1' 'clinfo' 'rocm-*' 'rocminfo' 2>/dev/null | grep -v 'unknown ok not-installed' | head -n 60 || true
else
    echo 'dpkg-query unavailable; installed package inventory skipped.'
fi
echo 'Important: tool presence and listed profiles/agents do not prove hardware encoding/decoding or compute execution. Runtime availability depends on matching userspace drivers, firmware, permissions and GPU support. This section performs enumeration only; no workload, encode/decode, benchmark, package installation or driver change is performed.'

section "REBAR AND PCIe RESOURCES"
if command -v lspci >/dev/null 2>&1; then
    GPU_FOUND=0
    while IFS= read -r address; do
        [[ -n "$address" ]] || continue
        GPU_FOUND=1
        echo "GPU PCI address: $address"
        lspci -s "$address" -vv 2>/dev/null | grep -E 'Resizable BAR|Region [0-9]+:|Physical Resizable BAR|BAR [0-9]+:' || true
    done < <(lspci -D | awk '/(VGA compatible controller|3D controller|Display controller)/ {print $1}')
    if ((GPU_FOUND == 0)); then
        echo 'No PCI display controller found.'
    fi
else
    echo 'pciutils/lspci unavailable.'
fi
echo 'Important: a ReBAR menu option in firmware is not proof that the OS negotiated a large BAR.'
echo 'Use the lspci capability/current BAR output above; GPU driver and workload support are separate.'

section "SUPER I/O AND HWMON"
HWMON_FOUND=0
for hwmon in /sys/class/hwmon/hwmon*; do
    [[ -r "$hwmon/name" ]] || continue
    HWMON_FOUND=1
    CHIP="$(cat "$hwmon/name" 2>/dev/null || echo unknown)"
    DEVICE="$(readlink -f "$hwmon/device" 2>/dev/null || true)"
    DRIVER="$(readlink -f "$hwmon/device/driver" 2>/dev/null || true)"
    printf 'hwmon: %s | chip: %s | device: %s | driver: %s\n' "$(basename "$hwmon")" "$CHIP" "${DEVICE:-unknown}" "${DRIVER##*/}"
done
if ((HWMON_FOUND == 0)); then
    echo 'No hwmon devices exposed through sysfs.'
fi
if command -v sensors >/dev/null 2>&1; then
    echo 'Sensor readings (including fan RPM when exposed; voltage scaling may be inaccurate on some boards):'
    sensors 2>&1 || true
else
    echo 'lm-sensors unavailable; raw hwmon sysfs inventory follows.'
fi
echo 'hwmon temperature and fan inputs exposed by sysfs:'
for hwmon in /sys/class/hwmon/hwmon*; do
    [[ -r "$hwmon/name" ]] || continue
    chip="$(cat "$hwmon/name" 2>/dev/null || echo unknown)"
    for input in "$hwmon"/temp*_input "$hwmon"/fan*_input; do
        [[ -r "$input" ]] || continue
        value="$(cat "$input" 2>/dev/null || true)"
        [[ "$value" =~ ^-?[0-9]+$ ]] || continue
        label_file="${input%_input}_label"
        label="$(cat "$label_file" 2>/dev/null || basename "$input" _input)"
        if [[ "$input" == *temp*_input ]]; then
            printf '  %s / %s: %s (millidegrees C)\n' "$chip" "$label" "$value"
        else
            printf '  %s / %s: %s RPM\n' "$chip" "$label" "$value"
        fi
    done
done
if grep -Eqi 'nct5532|nct6775|nct6779|nct6683' < <(for hwmon in /sys/class/hwmon/hwmon*; do cat "$hwmon/name" 2>/dev/null || true; done); then
    echo '[INFO] Nuvoton/NCT-family hwmon driver appears exposed. The hwmon name alone does not prove the exact silicon revision.'
else
    echo '[INFO] NCT-family driver not identified through hwmon. This does not prove the board lacks a Nuvoton controller.'
fi
if lsmod 2>/dev/null | grep -E '^nct6775|^it87'; then
    :
else
    echo 'No nct6775/it87 module currently listed as loaded.'
fi

section "USB, XHCI, MSI/MSI-X AND IRQ DISTRIBUTION"
if command -v lsusb >/dev/null 2>&1; then
    echo 'USB device inventory (vendor:product and product description; no USB serial numbers):'
    lsusb 2>&1 | redact_sensitive || true
    echo 'USB topology, negotiated speed and hub/controller tree:'
    lsusb -t 2>&1 | redact_sensitive || true
else
    echo 'usbutils/lsusb unavailable; install usbutils for USB inventory and topology.'
fi
if command -v lspci >/dev/null 2>&1; then
    echo 'PCI USB host controllers and bound kernel drivers:'
    lspci -Dnnk | grep -A4 -Ei 'USB controller|xHCI|USB host controller' | redact_sensitive || true
else
    echo 'pciutils/lspci unavailable; PCI USB controller inventory skipped.'
fi
echo 'xHCI controller sysfs bindings:'
XHCI_FOUND=0
for controller in /sys/bus/pci/drivers/xhci_hcd/*:*; do
    [[ -e "$controller" ]] || continue
    XHCI_FOUND=1
    address="${controller##*/}"
    vendor="$(cat "$controller/vendor" 2>/dev/null || echo unknown)"
    device="$(cat "$controller/device" 2>/dev/null || echo unknown)"
    printf '  PCI %s | vendor=%s device=%s | path=' "$address" "$vendor" "$device"
    readlink -f "$controller" 2>/dev/null | redact_sensitive || true
    if [[ -d "$controller/msi_irqs" ]]; then
        printf '    MSI/MSI-X vectors exposed: '
        find "$controller/msi_irqs" -mindepth 1 -maxdepth 1 -type f 2>/dev/null | wc -l
    else
        echo '    MSI/MSI-X vector directory not exposed for this controller.'
    fi
done
if ((XHCI_FOUND == 0)); then
    echo 'No xHCI PCI controller binding found under /sys/bus/pci/drivers/xhci_hcd.'
fi
echo 'USB-related IRQ counters from /proc/interrupts:'
if [[ -r /proc/interrupts ]]; then
    grep -Ei 'xhci|usb[0-9]|ehci|ohci|uhci' /proc/interrupts | redact_sensitive || echo '  No USB-labelled IRQ entries found.'
else
    echo '  /proc/interrupts unavailable.'
fi
echo 'IRQ affinity for USB/xHCI-labelled interrupt vectors (read-only):'
IRQ_FOUND=0
if [[ -r /proc/interrupts ]]; then
    while IFS= read -r irq_line; do
        irq_number="$(awk -F: '{gsub(/[[:space:]]/, "", $1); print $1}' <<<"$irq_line")"
        [[ "$irq_number" =~ ^[0-9]+$ ]] || continue
        affinity="/proc/irq/$irq_number/smp_affinity_list"
        [[ -r "$affinity" ]] || continue
        IRQ_FOUND=1
        printf '  IRQ %s | CPUs: %s | label: %s\n' "$irq_number" \
            "$(cat "$affinity" 2>/dev/null || echo unavailable)" \
            "$(sed -E 's/^[[:space:]]*[0-9]+:[[:space:]]*//' <<<"$irq_line" | sed -E 's/[[:space:]]+/ /g' | cut -c1-100)"
    done < <(grep -Ei 'xhci|usb[0-9]|ehci|ohci|uhci' /proc/interrupts || true)
fi
if ((IRQ_FOUND == 0)); then
    echo '  No per-IRQ CPU affinity could be read for USB-labelled interrupts.'
fi
echo 'IRQ balance service state:'
if command -v systemctl >/dev/null 2>&1; then
    systemctl is-active irqbalance 2>/dev/null || echo 'irqbalance inactive or not installed'
else
    echo 'systemctl unavailable; service state not queried.'
fi
echo 'Important: IRQ counters are snapshots since boot; MSI/MSI-X exposure and affinity do not prove optimal interrupt distribution or USB throughput. No IRQ affinity, controller reset, module or USB power setting was changed.'

section "NETWORK CONTROLLERS, LINK AND DRIVER HEALTH"
echo 'PCI Ethernet/Wi-Fi/network controllers and bound drivers:'
if command -v lspci >/dev/null 2>&1; then
    lspci -Dnnk | grep -A4 -Ei 'Ethernet controller|Network controller|Wireless controller' | redact_sensitive || echo '  No PCI network controller entries matched.'
else echo '  lspci unavailable; PCI network inventory skipped.'; fi
echo 'Network interfaces (names, administrative/operational state and counters only):'
if command -v ip >/dev/null 2>&1; then
    ip -brief link 2>&1 | awk '$1 != "lo" {print}' | redact_sensitive || true
    ip -s -s link 2>&1 | awk 'BEGIN {IGNORECASE=1} /^[0-9]+: / {if ($2 !~ /^lo:/) show=1; else show=0} show {print}' | redact_sensitive | sed -n '1,160p'
else echo '  ip command unavailable; install iproute2 for interface state/counters.'; fi
echo 'Per-interface driver, firmware, bus and negotiated link (when ethtool is available):'
if command -v ethtool >/dev/null 2>&1; then
    for net_path in /sys/class/net/*; do
        [[ -e "$net_path" ]] || continue
        iface="$(basename "$net_path")"
        [[ "$iface" == lo ]] && continue
        echo "  Interface: $iface"
        ethtool -i "$iface" 2>&1 | grep -Ei 'driver:|version:|firmware-version:|expansion-rom-version:|bus-info:' | redact_sensitive || true
        ethtool "$iface" 2>&1 | grep -Ei 'Speed:|Duplex:|Auto-negotiation:|Link detected:' | redact_sensitive || true
    done
else echo '  ethtool unavailable; negotiated speed/duplex and driver details skipped.'; fi
echo 'NetworkManager service/device state (connection names and SSIDs intentionally omitted):'
if command -v nmcli >/dev/null 2>&1; then
    nmcli -t -f RUNNING,STATE general 2>&1 | redact_sensitive || true
    nmcli -t -f DEVICE,TYPE,STATE device status 2>&1 | redact_sensitive || true
else echo '  nmcli unavailable; NetworkManager state skipped.'; fi
echo 'Wireless radio block state (no SSID or scan results):'
if command -v rfkill >/dev/null 2>&1; then rfkill list 2>&1 | grep -Ei '^[0-9]+:|Soft blocked:|Hard blocked:' | redact_sensitive || true; else echo '  rfkill unavailable; radio block state skipped.'; fi
echo 'Network/firmware-related kernel messages from this boot (last 60 matching lines):'
if command -v journalctl >/dev/null 2>&1; then
    journalctl -k -b --no-pager 2>/dev/null | grep -Ei 'firmware.*(failed|missing|error)|failed to load.*firmware|link is (up|down)|NETDEV WATCHDOG|tx timeout|reset.*(ethernet|network|wifi)|iwlwifi|rtw|r8169|igc|e1000e|atlantic|bnxt|tg3|amdgpu.*(network|firmware)' | tail -n 60 | redact_sensitive || true
else dmesg 2>/dev/null | grep -Ei 'firmware.*(failed|missing|error)|failed to load.*firmware|link is (up|down)|NETDEV WATCHDOG|tx timeout|reset.*(ethernet|network|wifi)|iwlwifi|rtw|r8169|igc|e1000e|atlantic|bnxt|tg3' | tail -n 60 | redact_sensitive || true; fi
echo 'Important: this section does not display IP addresses, MAC addresses, routes, DNS configuration, SSIDs, nearby networks, passwords, or connection names. It does not scan, connect, disconnect, renew leases, change radio state, or alter network settings.'

section "AUDIO CONTROLLERS, ALSA AND PIPEWIRE"
echo 'PCI audio controllers and bound kernel drivers:'
if command -v lspci >/dev/null 2>&1; then
    lspci -Dnnk | grep -A4 -Ei 'Audio device|Multimedia audio controller|USB controller' | redact_sensitive || echo '  No PCI audio/USB controller entries matched.'
else echo '  lspci unavailable; PCI audio inventory skipped.'; fi
echo 'ALSA cards and kernel sound modules:'
for sound_file in /proc/asound/cards /proc/asound/pcm /proc/asound/modules; do
    if [[ -r "$sound_file" ]]; then
        printf '  %s\n' "$sound_file"
        sed -n '1,100p' "$sound_file" | redact_sensitive
    else printf '  %s: unavailable\n' "$sound_file"; fi
done
echo 'Sound-class devices and bound drivers:'
SOUND_FOUND=0
for sound_device in /sys/class/sound/*; do
    [[ -e "$sound_device" ]] || continue
    SOUND_FOUND=1
    device_path="$(readlink -f "$sound_device/device" 2>/dev/null || true)"
    driver_path="$(readlink -f "$sound_device/device/driver" 2>/dev/null || true)"
    printf '  %s | device=%s | driver=%s\n' "$(basename "$sound_device")" "${device_path:-not exposed}" "$(basename "$driver_path")"
done
if ((SOUND_FOUND == 0)); then echo '  No ALSA sound-class devices exposed under /sys/class/sound.'; fi
if command -v aplay >/dev/null 2>&1; then
    echo 'ALSA playback devices:'
    aplay -l 2>&1 | redact_sensitive || true
else echo 'aplay unavailable; install alsa-utils for playback-device enumeration.'; fi
if command -v arecord >/dev/null 2>&1; then
    echo 'ALSA capture devices:'
    arecord -l 2>&1 | redact_sensitive || true
else echo 'arecord unavailable; install alsa-utils for capture-device enumeration.'; fi
echo 'Active audio server/session (if available):'
if command -v pactl >/dev/null 2>&1; then
    pactl info 2>&1 | grep -Ei 'Server Name:|Server Version:|Default Sink:|Default Source:' | redact_sensitive || true
    echo 'Playback endpoints:'
    pactl list short sinks 2>&1 | redact_sensitive || true
    echo 'Capture endpoints:'
    pactl list short sources 2>&1 | redact_sensitive || true
else echo 'pactl unavailable; pulseaudio-utils not installed.'; fi
if command -v wpctl >/dev/null 2>&1; then
    echo 'PipeWire/WirePlumber device and node status:'
    timeout 8 wpctl status 2>&1 | sed -n '1,100p' | redact_sensitive || true
else echo 'wpctl unavailable; PipeWire/WirePlumber status skipped.'; fi
echo 'Audio-related kernel messages from this boot (last 60 matching lines):'
if command -v journalctl >/dev/null 2>&1; then
    journalctl -k -b --no-pager 2>/dev/null | grep -Ei 'snd[_-]|hdaudio|hda codec|ALSA|ASoC|sof-audio|audio.*(error|fail|timeout)|codec.*(error|fail|timeout)' | tail -n 60 | redact_sensitive || true
else dmesg 2>/dev/null | grep -Ei 'snd[_-]|hdaudio|hda codec|ALSA|ASoC|sof-audio|audio.*(error|fail|timeout)|codec.*(error|fail|timeout)' | tail -n 60 | redact_sensitive || true; fi
echo 'Important: this section only enumerates exposed devices and existing logs. It does not play/record audio, unmute channels, change profiles, mixer levels, sample rates, codecs, or PipeWire configuration.'

section "ACPI, IOMMU AND PCIe DIAGNOSTICS"
if [[ -d /sys/firmware/acpi/tables ]]; then
    printf 'ACPI tables exposed: '
    find /sys/firmware/acpi/tables -maxdepth 1 -type f 2>/dev/null | wc -l
else
    echo 'ACPI tables are not exposed at /sys/firmware/acpi/tables.'
fi
printf 'IOMMU groups: '
if [[ -d /sys/kernel/iommu_groups ]]; then
    find /sys/kernel/iommu_groups -mindepth 1 -maxdepth 1 -type d | wc -l
else
    echo 'not exposed'
fi
printf 'PCIe AER/ACPI/kernel warnings (last boot, up to 50 lines):\n'
if command -v journalctl >/dev/null 2>&1; then
    journalctl -k -b --no-pager 2>/dev/null | grep -Ei 'ACPI BIOS Error|ACPI Error|AER:|PCIe Bus Error|DMAR|IOMMU|MCE|Machine check' | tail -n 50 | redact_sensitive || true
else
    dmesg 2>/dev/null | grep -Ei 'ACPI BIOS Error|ACPI Error|AER:|PCIe Bus Error|DMAR|IOMMU|MCE|Machine check' | tail -n 50 | redact_sensitive || true
fi
echo 'PCIe topology (device-to-root-port hierarchy):'
if command -v lspci >/dev/null 2>&1; then
    lspci -D -tv 2>/dev/null || true
    echo 'PCIe upstream bridge link capability/status:'
    while IFS= read -r address; do
        [[ -n "$address" ]] || continue
        LINK_INFO="$(lspci -s "$address" -vv 2>/dev/null | grep -E 'LnkCap:|LnkSta:' || true)"
        if [[ -n "$LINK_INFO" ]]; then
            printf 'Bridge %s: %s\n' "$address" "$(printf '%s\n' "$LINK_INFO" | tr '\n' ' ')"
        else
            printf 'Bridge %s: link capability/status unavailable\n' "$address"
        fi
    done < <(lspci -D | awk '/PCI bridge/ {print $1}')
    echo 'PCIe link capability/status and sysfs ancestry for graphics and NVMe endpoints:'
    while IFS= read -r address; do
        [[ -n "$address" ]] || continue
        printf 'Endpoint %s | sysfs path: ' "$address"
        readlink -f "/sys/bus/pci/devices/$address" 2>/dev/null || true
        lspci -s "$address" -vv 2>/dev/null | grep -E '^[0-9a-f:.]+ |LnkCap:|LnkSta:|Resizable BAR|Region [0-9]+:' || true
    done < <(lspci -D | awk '/(VGA compatible controller|3D controller|Non-Volatile memory controller)/ {print $1}')
fi

section "ACPI TABLE INVENTORY"
if [[ -d /sys/firmware/acpi/tables ]]; then
    find /sys/firmware/acpi/tables -maxdepth 1 -type f -print 2>/dev/null | sed 's#.*/##' | sort
else
    echo 'ACPI tables unavailable in this boot.'
fi

section "ACPI SUSPEND, WAKEUP AND POWER POLICY"
echo 'Kernel-supported sleep states:'
if [[ -r /sys/power/state ]]; then
    cat /sys/power/state
else
    echo '  /sys/power/state unavailable'
fi
printf 'Selected suspend-to-RAM mode: '
if [[ -r /sys/power/mem_sleep ]]; then
    cat /sys/power/mem_sleep
else
    echo 'not exposed'
fi
printf 'Hibernate/disk modes: '
if [[ -r /sys/power/disk ]]; then
    cat /sys/power/disk
else
    echo 'not exposed'
fi
printf 'Platform profile: '
if [[ -r /sys/firmware/acpi/platform_profile ]]; then
    cat /sys/firmware/acpi/platform_profile
else
    echo 'not exposed'
fi
printf 'Platform profile choices: '
if [[ -r /sys/firmware/acpi/platform_profile_choices ]]; then
    cat /sys/firmware/acpi/platform_profile_choices
else
    echo 'not exposed'
fi
echo 'CPU frequency policy limits and energy preferences (read-only):'
for policy in /sys/devices/system/cpu/cpufreq/policy*; do
    [[ -d "$policy" ]] || continue
    printf '  %s: driver=%s governor=%s min_kHz=%s max_kHz=%s\n' \
        "$(basename "$policy")" \
        "$(cat "$policy/scaling_driver" 2>/dev/null || echo unavailable)" \
        "$(cat "$policy/scaling_governor" 2>/dev/null || echo unavailable)" \
        "$(cat "$policy/scaling_min_freq" 2>/dev/null || echo unavailable)" \
        "$(cat "$policy/scaling_max_freq" 2>/dev/null || echo unavailable)"
    for attribute in energy_performance_preference energy_performance_available_preferences; do
        if [[ -r "$policy/$attribute" ]]; then
            printf '    %s: %s\n' "$attribute" "$(cat "$policy/$attribute" 2>/dev/null || echo unavailable)"
        fi
    done
done
echo 'Wakeup-capable devices and current wakeup policy:'
WAKEUP_FOUND=0
while IFS= read -r wakeup; do
    [[ -r "$wakeup" ]] || continue
    WAKEUP_FOUND=1
    device_dir="${wakeup%/power/wakeup}"
    printf '  %s: %s\n' "${device_dir##*/}" "$(cat "$wakeup" 2>/dev/null || echo unavailable)"
done < <(find /sys/devices -path '*/power/wakeup' -type f 2>/dev/null | sort)
if ((WAKEUP_FOUND == 0)); then
    echo '  No per-device wakeup attributes exposed.'
fi
echo 'Power-supply state (when exposed):'
for supply in /sys/class/power_supply/*; do
    [[ -d "$supply" ]] || continue
    printf '  %s: ' "$(basename "$supply")"
    for attribute in type status online capacity; do
        if [[ -r "$supply/$attribute" ]]; then
            printf '%s=%s ' "$attribute" "$(cat "$supply/$attribute" 2>/dev/null || echo unavailable)"
        fi
    done
    printf '\n'
done
echo 'ACPI/PM suspend-resume messages from current boot (up to 80 lines):'
if command -v journalctl >/dev/null 2>&1; then
    journalctl -k -b --no-pager 2>/dev/null |
        grep -Ei 'PM: suspend|PM: resume|suspend entry|suspend exit|ACPI:.*(sleep|wakeup|wake)|wakeup source|Wakeup pending|hibernat|s2idle|deep sleep' |
        tail -n 80 | redact_sensitive || true
else
    dmesg 2>/dev/null |
        grep -Ei 'PM: suspend|PM: resume|suspend entry|suspend exit|ACPI:.*(sleep|wakeup|wake)|wakeup source|Wakeup pending|hibernat|s2idle|deep sleep' |
        tail -n 80 | redact_sensitive || true
fi
echo 'Important: this section inventories capabilities and historical log messages only. It does not trigger suspend, hibernate, device wakeups, or power-policy changes.'

section "MEMORY AND EDAC"
if command -v free >/dev/null 2>&1; then
    free -h
fi
if command -v dmidecode >/dev/null 2>&1 && [[ "$EUID" -eq 0 ]]; then
    echo 'SMBIOS Type 16 physical memory arrays (firmware-reported capacity/error-correction):'
    dmidecode -t 16 2>/dev/null | grep -E 'Physical Memory Array|Location:|Use:|Error Correction Type:|Maximum Capacity:|Number Of Devices:' || true
    echo 'SMBIOS Type 17 installed memory devices (serial numbers intentionally omitted):'
    dmidecode -t 17 2>/dev/null | grep -E 'Memory Device$|Array Handle:|Total Width:|Data Width:|Size:|Form Factor:|Set:|Locator:|Bank Locator:|Type:|Type Detail:|Speed:|Configured Memory Speed:|Rank:|Minimum Voltage:|Maximum Voltage:|Configured Voltage:|Manufacturer:' || true
else
    echo 'Detailed DIMM SMBIOS data requires root and dmidecode; no raw SPD data is read and no memory settings are changed.'
fi
if [[ -d /sys/devices/system/edac/mc ]]; then
    echo 'EDAC controller, channel and DIMM attributes/counters exposed by the running kernel:'
    while IFS= read -r attribute; do
        [[ -r "$attribute" ]] || continue
        case "$(basename "$attribute")" in
        ce_count | ue_count | ce_noinfo_count | ue_noinfo_count | dimm_label | dimm_location | dimm_size | dimm_mem_type | dimm_dev_type | dimm_edac_mode | mem_type | edac_mode | mc_name | size_mb)
            printf '  %s: %s\\n' "$attribute" "$(cat "$attribute" 2>/dev/null || echo unavailable)"
            ;;
        esac
    done < <(find /sys/devices/system/edac/mc -type f 2>/dev/null | sort)
else
    echo 'EDAC memory-controller interface not exposed by this kernel/driver.'
fi
echo 'NUMA memory-node topology (if exposed):'
for node in /sys/devices/system/node/node[0-9]*; do
    [[ -r "$node/meminfo" ]] || continue
    printf '  %s: ' "$(basename "$node")"
    awk '/MemTotal:/ {print $0; found=1} END {if (!found) print "MemTotal unavailable"}' "$node/meminfo"
    [[ -r "$node/cpulist" ]] && printf '    CPUs: %s\\n' "$(cat "$node/cpulist" 2>/dev/null || echo unavailable)"
done

echo 'Important: dmidecode reads SMBIOS Type 16/17 records; it does not read raw SPD EEPROM data.'
echo 'Slot labels, bank labels, rank, speed and channel hints are firmware-reported and may be absent or inaccurate.'
echo 'This audit does not claim a confirmed physical channel count or actual trained timings unless independently validated.'

section "SATA, AHCI AND BLOCK STORAGE HEALTH"
echo 'PCI SATA/AHCI/RAID storage controllers and bound drivers:'
if command -v lspci >/dev/null 2>&1; then
    lspci -Dnnk | grep -A4 -Ei 'SATA controller|AHCI|RAID bus controller|Non-Volatile memory controller' | redact_sensitive || echo '  No matching PCI storage controllers found.'
else echo '  lspci unavailable; PCI storage-controller inventory skipped.'; fi
echo 'Block devices (device, type, transport, model and capacity; no serial numbers):'
if command -v lsblk >/dev/null 2>&1; then
    lsblk -dnpo NAME,TYPE,TRAN,MODEL,SIZE 2>&1 | redact_sensitive || true
else echo '  lsblk unavailable; install util-linux for block-device inventory.'; fi
echo 'SCSI host controller drivers:'
for host_path in /sys/class/scsi_host/host*; do
    [[ -e "$host_path" ]] || continue
    host="$(basename "$host_path")"
    proc_name="$(cat "$host_path/proc_name" 2>/dev/null || true)"
    printf '  %s | driver=%s\n' "$host" "${proc_name:-not exposed}"
done
echo 'SATA link negotiated/current and allowed speeds (when sysfs exposes them):'
SATA_LINK_FOUND=0
for link_path in /sys/class/ata_link/link*; do
    [[ -e "$link_path" ]] || continue
    SATA_LINK_FOUND=1
    link="$(basename "$link_path")"
    current="$(cat "$link_path/sata_spd" 2>/dev/null || true)"
    allowed="$(cat "$link_path/sata_spd_limit" 2>/dev/null || true)"
    hardware="$(cat "$link_path/hw_sata_spd_limit" 2>/dev/null || true)"
    printf '  %s | current=%s | allowed=%s | hardware_limit=%s\n' "$link" "${current:-not exposed}" "${allowed:-not exposed}" "${hardware:-not exposed}"
done
if ((SATA_LINK_FOUND == 0)); then echo '  No ATA link speed attributes exposed under /sys/class/ata_link.'; fi
echo 'ATA/SATA disk health (SMART read-only query when smartctl is installed):'
if command -v smartctl >/dev/null 2>&1; then
    for block_path in /sys/block/sd*; do
        [[ -e "$block_path" ]] || continue
        disk="$(basename "$block_path")"
        [[ -b "/dev/$disk" ]] || continue
        removable="$(cat "$block_path/removable" 2>/dev/null || echo 0)"
        [[ "$removable" == 0 ]] || continue
        echo "  Disk: /dev/$disk"
        timeout 12 smartctl -H -A "/dev/$disk" 2>&1 | grep -Ei 'SMART overall-health|SMART Health Status|Reallocated_Sector_Ct|Current_Pending_Sector|Offline_Uncorrectable|UDMA_CRC_Error_Count|Power_On_Hours|Temperature_Celsius|Airflow_Temperature_Cel|Media_Wearout_Indicator|Percent_Lifetime_Remain|Reported_Uncorrect|Command_Timeout' | redact_sensitive || true
    done
else echo '  smartctl unavailable; ATA SMART attributes skipped (install smartmontools if desired).'; fi
echo 'Storage-related kernel messages from this boot (last 80 matching lines):'
if command -v journalctl >/dev/null 2>&1; then
    journalctl -k -b --no-pager 2>/dev/null | grep -Ei 'ata[0-9]|ahci|libata|scsi.*(error|failed|reset)|I/O error, dev|blk_update_request|Buffer I/O error|hard resetting link|failed command|SATA link' | tail -n 80 | redact_sensitive || true
else dmesg 2>/dev/null | grep -Ei 'ata[0-9]|ahci|libata|scsi.*(error|failed|reset)|I/O error, dev|blk_update_request|Buffer I/O error|hard resetting link|failed command|SATA link' | tail -n 80 | redact_sensitive || true; fi
echo 'Important: this section performs only inventory and SMART read queries. It does not run self-tests, benchmarks, writes, TRIM, filesystem checks, RAID changes, or controller resets.'

section "NVMe HEALTH AND SMART"
NVME_FOUND=0
for controller_path in /sys/class/nvme/nvme*; do
    [[ -e "$controller_path" ]] || continue
    controller="$(basename "$controller_path")"
    device="/dev/$controller"
    [[ -c "$device" ]] || continue
    NVME_FOUND=1
    model="$(cat "$controller_path/model" 2>/dev/null | tr -s ' ' | sed 's/[[:space:]]*$//' || true)"
    firmware="$(cat "$controller_path/firmware_rev" 2>/dev/null || true)"
    printf 'Controller: %s | Model: %s | Firmware: %s\n' "$controller" "${model:-unknown}" "${firmware:-unknown}"
    if command -v nvme >/dev/null 2>&1; then
        timeout 10 nvme smart-log "$device" 2>&1 |
            grep -Ei 'critical_warning|temperature|available_spare|percentage_used|data_units_read|data_units_written|power_cycles|power_on_hours|unsafe_shutdowns|media_errors|num_err_log_entries' || true
    elif command -v smartctl >/dev/null 2>&1; then
        timeout 10 smartctl -H -A "$device" 2>&1 |
            grep -Ei 'SMART overall-health|Critical Warning|Temperature:|Temperature Sensor|Available Spare|Percentage Used|Data Units|Power On Hours|Unsafe Shutdowns|Media and Data Integrity Errors|Error Information Log Entries' || true
    else
        echo 'nvme-cli/smartmontools not installed; SMART health details unavailable.'
    fi
done
if ((NVME_FOUND == 0)); then
    echo 'No NVMe controller device exposed through /sys/class/nvme.'
fi





section "AMDGPU KERNEL MODULE AND FIRMWARE PROVENANCE"
echo 'AMDGPU module load state and sysfs metadata:'
if [[ -d /sys/module/amdgpu ]]; then
    echo '  Module state: loaded'
    for attr in version srcversion taint; do
        if [[ -r "/sys/module/amdgpu/$attr" ]]; then
            printf '  %s: %s\n' "$attr" "$(cat "/sys/module/amdgpu/$attr" 2>/dev/null || echo unavailable)"
        fi
    done
else
    echo '  AMDGPU module is not present in /sys/module.'
fi

if command -v modinfo >/dev/null 2>&1; then
    echo 'AMDGPU module metadata from modinfo:'
    for field in version srcversion vermagic signer; do
        value="$(modinfo -F "$field" amdgpu 2>/dev/null | head -n 1 || true)"
        [[ -n "$value" ]] && printf '  %s: %s\n' "$field" "$value"
    done
else
    echo 'modinfo unavailable; module file metadata skipped.'
fi

echo 'Firmware loading and AMDGPU initialization messages from current kernel journal:'
if command -v journalctl >/dev/null 2>&1; then
    journalctl -k -b --no-pager 2>/dev/null | grep -Ei 'amdgpu.*(firmware|fw |ucode|microcode|PSP|SMU|VBIOS|loading|loaded)|firmware.*(amdgpu|GC|SDMA|MES|VCN|DMUB)' | tail -n 65 | redact_sensitive || true
else
    dmesg 2>/dev/null | grep -Ei 'amdgpu.*(firmware|fw |ucode|microcode|PSP|SMU|VBIOS|loading|loaded)|firmware.*(amdgpu|GC|SDMA|MES|VCN|DMUB)' | tail -n 65 | redact_sensitive || true
fi

echo 'Installed AMD graphics firmware package state (dpkg database only):'
if command -v dpkg-query >/dev/null 2>&1; then
    dpkg-query -W -f='  \${binary:Package} \${Version} \${db:Status-Status}\n' 'firmware-amd-graphics' 'linux-firmware' 'firmware-linux-nonfree' 2>/dev/null | grep -v 'unknown ok not-installed' | head -n 12 || true
else
    echo 'dpkg-query unavailable; firmware package inventory skipped.'
fi
echo 'Important: module metadata and kernel messages describe the current boot and installed module package, not a firmware integrity test. Missing log entries do not prove firmware is absent. No module reload, firmware update, package installation or GPU reset is performed.'

section "AMDGPU RUNTIME TELEMETRY AND POWER STATES"
AMD_GPU_FOUND=0
for drm_device in /sys/class/drm/card[0-9]*; do
    [[ -e "$drm_device/device" ]] || continue
    device_path="$(readlink -f "$drm_device/device" 2>/dev/null || true)"
    [[ -n "$device_path" && -d "$device_path" ]] || continue
    driver_name="$(basename "$(readlink -f "$device_path/driver" 2>/dev/null || echo unknown)")"
    [[ "$driver_name" == amdgpu ]] || continue
    AMD_GPU_FOUND=1
    card_name="$(basename "$drm_device")"
    printf 'AMD GPU: %s | PCI: %s | driver: %s\n' "$card_name" "$(basename "$device_path")" "$driver_name"
    for attribute in power_dpm_state power_dpm_force_performance_level gpu_busy_percent mem_info_vram_used mem_info_vram_total mem_info_gtt_used mem_info_gtt_total current_link_speed current_link_width max_link_speed max_link_width; do
        attribute_path="$device_path/$attribute"
        [[ -r "$attribute_path" ]] || continue
        attribute_value="$(cat "$attribute_path" 2>/dev/null || true)"
        printf '  %s: %s\n' "$attribute" "${attribute_value:-unavailable}" | redact_sensitive
    done
    for dpm_file in pp_dpm_sclk pp_dpm_mclk pp_dpm_pcie; do
        [[ -r "$device_path/$dpm_file" ]] || continue
        echo "  $dpm_file:"
        sed -n '1,24p' "$device_path/$dpm_file" 2>/dev/null | sed 's/^/    /' | redact_sensitive
    done
    for hwmon_path in "$device_path"/hwmon/hwmon*; do
        [[ -d "$hwmon_path" ]] || continue
        for sensor_file in "$hwmon_path"/temp[0-9]*_input "$hwmon_path"/fan[0-9]*_input "$hwmon_path"/power[0-9]*_average; do
            [[ -r "$sensor_file" ]] || continue
            sensor_value="$(cat "$sensor_file" 2>/dev/null || true)"
            printf '  %s: %s\n' "$(basename "$sensor_file")" "${sensor_value:-unavailable}"
        done
    done
done
if ((AMD_GPU_FOUND == 0)); then
    echo 'No AMDGPU-bound DRM device exposed through /sys/class/drm.'
fi
echo 'AMDGPU reset, ring timeout, firmware and power-management messages from this boot (last 100 matching lines):'
AMD_GPU_LOG_PATTERN='amdgpu.*(timeout|reset|ring|firmware|failed|error|GPU fault|gfxoff|SMU)|[Gg]pu reset|ring .* timeout|MES .* failed'
if command -v journalctl >/dev/null 2>&1; then
    journalctl -k -b --no-pager 2>/dev/null | grep -Ei "$AMD_GPU_LOG_PATTERN" | tail -n 100 | redact_sensitive || true
else
    dmesg 2>/dev/null | grep -Ei "$AMD_GPU_LOG_PATTERN" | tail -n 100 | redact_sensitive || true
fi
echo 'Important: AMDGPU sysfs telemetry is a live snapshot and varies by GPU, kernel and driver. Missing attributes are not proof of malfunction. Values are not a sustained load test; this section does not change DPM, clocks, voltage, fan curves or power limits.'

section "PCIe AER, DPC AND LINK ERROR HEALTH"
echo 'PCIe Advanced Error Reporting counters exposed by the kernel:'
AER_FOUND=0
for pci_device in /sys/bus/pci/devices/*; do
    [[ -d "$pci_device" ]] || continue
    bdf="$(basename "$pci_device")"
    for counter in aer_dev_correctable aer_dev_nonfatal aer_dev_fatal; do
        counter_path="$pci_device/$counter"
        [[ -r "$counter_path" ]] || continue
        AER_FOUND=1
        counter_data="$(tr '\n' ';' <"$counter_path" 2>/dev/null | sed 's/;*$//' || true)"
        printf '  %s | %s: %s\n' "$bdf" "$counter" "${counter_data:-unavailable}" | redact_sensitive
    done
    for counter in aer_rootport_total_err_cor aer_rootport_total_err_nonfatal aer_rootport_total_err_fatal; do
        counter_path="$pci_device/$counter"
        [[ -r "$counter_path" ]] || continue
        AER_FOUND=1
        counter_value="$(cat "$counter_path" 2>/dev/null || true)"
        printf '  %s | %s: %s\n' "$bdf" "$counter" "${counter_value:-unavailable}" | redact_sensitive
    done
done
if ((AER_FOUND == 0)); then
    echo '  No PCIe AER counter attributes exposed; kernel configuration/driver support may be absent.'
fi
echo 'PCIe-related error and recovery messages from this boot (last 100 matching lines):'
PCIE_ERROR_PATTERN='AER:|PCIe Bus Error:|pcieport.*(error|link|DPC)|DPC:|Downstream Port Containment|Completion Timeout|Completer Abort|Unsupported Request|Surprise Down|Receiver Error|Bad TLP|Bad DLLP| replay timer|link down|link training'
if command -v journalctl >/dev/null 2>&1; then
    journalctl -k -b --no-pager 2>/dev/null | grep -Ei "$PCIE_ERROR_PATTERN" | tail -n 100 | redact_sensitive || true
else
    dmesg 2>/dev/null | grep -Ei "$PCIE_ERROR_PATTERN" | tail -n 100 | redact_sensitive || true
fi
echo 'Important: AER counters may be cumulative since boot/device initialization and may be unavailable when kernel support is disabled. Correctable events alone do not prove a hardware fault; correlate device, severity, recurrence and workload. This section does not reset counters, retrain links, change ASPM or alter PCIe configuration.'

section "FILESYSTEM CAPACITY AND HEALTH SIGNALS"
echo 'Filesystem capacity and inode usage for standard system mountpoints:'
for mountpoint in / /boot /boot/efi; do
    [[ -e "$mountpoint" ]] || continue
    printf '  Mountpoint: %s\n' "$mountpoint"
    if command -v df >/dev/null 2>&1; then
        df -hPT -- "$mountpoint" 2>&1 | tail -n 1 | redact_sensitive
        df -iP -- "$mountpoint" 2>&1 | tail -n 1 | redact_sensitive
    else
        echo '    df unavailable; filesystem capacity query skipped.'
    fi
    if command -v findmnt >/dev/null 2>&1; then
        fs_type="$(findmnt -n -o FSTYPE --target "$mountpoint" 2>/dev/null || true)"
        fs_options="$(findmnt -n -o OPTIONS --target "$mountpoint" 2>/dev/null || true)"
        if [[ ",$fs_options," == *,ro,* ]]; then
            mount_state=read-only
        elif [[ ",$fs_options," == *,rw,* ]]; then
            mount_state=read-write
        else
            mount_state=unknown
        fi
        [[ -n "$fs_type" ]] || fs_type=unknown
        printf '    filesystem=%s | mount_state=%s\n' "$fs_type" "$mount_state"
    else
        echo '    findmnt unavailable; filesystem type/mount state skipped.'
    fi
done
echo 'Filesystem-related kernel errors from this boot (last 80 matching lines):'
FS_ERROR_PATTERN='EXT4-fs.*(error|warning)|BTRFS.*(error|corrupt|warning)|XFS.*(error|corrupt|shutdown)|F2FS.*(error|warning)|Remounting filesystem read-only|Buffer I/O error'
if command -v journalctl >/dev/null 2>&1; then
    journalctl -k -b --no-pager 2>/dev/null | grep -Ei "$FS_ERROR_PATTERN" | tail -n 80 | redact_sensitive || true
else
    dmesg 2>/dev/null | grep -Ei "$FS_ERROR_PATTERN" | tail -n 80 | redact_sensitive || true
fi
echo 'Important: capacity and inode figures are point-in-time snapshots. Kernel messages are historical signals, not proof of current filesystem damage. No fsck, repair, mount change, or write operation is performed.'

section "SAFETY SUMMARY"
cat <<'EOF'
This report is diagnostic only. It does not:
- load or force Super I/O kernel modules;
- change CPU governor, C-states, ASPM, IOMMU or kernel parameters;
- write MSRs, SMBus, Super I/O registers, CMOS or BIOS flash;
- change fan curves, voltages, memory timings or ReBAR settings.

DMI data and Linux logs can be incomplete on rebadged Chinese boards. Confirm the PCB revision printed on the board before considering firmware-specific work.
EOF
printf '\nAudit complete. Review the report before sharing it.\n'
