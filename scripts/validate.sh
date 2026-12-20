#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

for script in scripts/*.sh; do
    bash -n "$script"
done

python3 - <<'PY'
from pathlib import Path
import subprocess

required = [
    "README.md",
    "ROADMAP.md",
    "docs/ARCHITECTURE.md",
    "docs/BUILDING.md",
    "docs/SECURITY.md",
    "docs/CHECKLISTS.md",
    "docs/HARDWARE-OPTIMIZATION.md",
    "docs/MR9A-PRO-V1.2.md",
    "docs/X99-INTELLIGENCE.md",
    "scripts/blackstar-test.sh",
    "build/includes.chroot/usr/share/applications/blackstar-test.desktop",
    "build/includes.chroot/usr/share/applications/blackstar-mr9a-audit.desktop",
    "scripts/blackstar-mr9a-audit.sh",
    "scripts/check-apt-security.py",
    "scripts/check-live-system.py",
    "scripts/generate-license-inventory.py",
    "build/packages/base-live.list.chroot",
    "build/packages/desktop.list.chroot",
    ".github/workflows/iso-base.yml",
]
missing = [path for path in required if not Path(path).is_file()]
if missing:
    raise SystemExit("Arquivos obrigatórios ausentes: " + ", ".join(missing))

def packages(path):
    return {
        line.strip()
        for line in Path(path).read_text().splitlines()
        if line.strip() and not line.lstrip().startswith("#")
    }

build_script = Path("scripts/build-base-iso.sh").read_text()
for apt_invariant in (
    "--security true",
    "--apt-secure true",
    '--mirror-chroot-security "https://deb.debian.org/debian-security/"',
    '--mirror-binary-security "https://deb.debian.org/debian-security/"',
    'check-apt-security.py',
):
    if apt_invariant not in build_script:
        raise SystemExit(f"Build APT security invariant missing: {apt_invariant}")
if "http://deb.debian.org/debian-security/" in build_script:
    raise SystemExit("Build script still configures the Debian security mirror over HTTP.")

matrix = Path("docs/VALIDATION-MATRIX.md").read_text()
if r"\n| Inspeção ISO" in matrix or r"\n| Boot BIOS/UEFI" in matrix:
    raise SystemExit("A matriz de validação contém quebras de linha escapadas literalmente.")


# Exercise the APT policy checker against valid and deliberately unsafe fixtures.
import tempfile

def apt_fixture(source_text, apt_conf="", keyring=True):
    tmp = tempfile.TemporaryDirectory()
    root = Path(tmp.name)
    apt = root / "etc/apt"
    (apt / "sources.list.d").mkdir(parents=True)
    (apt / "sources.list.d/security.sources").write_text(source_text)
    if apt_conf:
        (apt / "apt.conf.d").mkdir()
        (apt / "apt.conf.d/99policy").write_text(apt_conf)
    key = root / "usr/share/keyrings/debian-archive-keyring.gpg"
    if keyring:
        key.parent.mkdir(parents=True)
        key.write_bytes(b"fixture-keyring")
    return tmp, root

valid_source = """Types: deb
URIs: https://deb.debian.org/debian-security
Suites: trixie-security
Components: main
Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg
"""
def checker_passes(root):
    return subprocess.run(
        ["python3", "scripts/check-apt-security.py", str(root)],
        capture_output=True, text=True
    )

tmp, root = apt_fixture(valid_source)
try:
    result = checker_passes(root)
    if result.returncode:
        raise SystemExit("APT checker rejected valid signed Debian source: " + result.stderr)
finally:
    tmp.cleanup()

tmp, root = apt_fixture(valid_source)
try:
    (root / "etc/apt/sources.list.d/unsafe.list").write_text(
        "deb [trusted=yes] https://deb.debian.org/debian-security trixie-security main\n"
    )
    result = checker_passes(root)
    if result.returncode == 0:
        raise SystemExit("APT checker accepted trusted=yes in a bracketed source option.")
finally:
    tmp.cleanup()

for bad_source, bad_conf, has_key in (
    (valid_source.replace("Suites: trixie-security", "Suites: trixie"), "", True),
    (valid_source + "Trusted: yes\n", "", True),
    (valid_source, 'Acquire::AllowInsecureRepositories "true";\n', True),
    (valid_source, 'Acquire::AllowWeakRepositories "true";\n', True),
    (valid_source, "", False),
):
    tmp, root = apt_fixture(bad_source, bad_conf, has_key)
    try:
        result = checker_passes(root)
        if result.returncode == 0:
            raise SystemExit("APT checker accepted an intentionally unsafe fixture.")
    finally:
        tmp.cleanup()

desktop = packages("build/packages/desktop.list.chroot")
expected_desktop = {"task-kde-desktop", "sddm", "plasma-workspace", "plasma-desktop"}
missing_desktop = expected_desktop - desktop
if missing_desktop:
    raise SystemExit("Pacotes KDE ausentes: " + ", ".join(sorted(missing_desktop)))

base = packages("build/packages/base-live.list.chroot")
expected_hardware = {
    "intel-microcode", "zram-tools", "power-profiles-daemon",
    "alsa-utils", "pulseaudio-utils", "usbutils", "iputils-ping",
    "pciutils", "mesa-utils", "vulkan-tools", "lm-sensors", "sysbench",
    "firmware-amd-graphics", "libgl1-mesa-dri", "mesa-vulkan-drivers", "dmidecode", "mokutil", "nvme-cli", "smartmontools", "debian-archive-keyring",
}
missing_hardware = expected_hardware - base
if missing_hardware:
    raise SystemExit("Pacotes de hardware/diagnóstico ausentes: " + ", ".join(sorted(missing_hardware)))

for path in (
    "scripts/blackstar-hw-audit.sh",
    "scripts/blackstar-apply-profile.sh",
    "scripts/blackstar-benchmark.sh",
    "scripts/blackstar-test.sh",
    "scripts/blackstar-mr9a-audit.sh",
):
    if not Path(path).is_file():
        raise SystemExit(f"Script de hardware ausente: {path}")

desktop_entry = Path("build/includes.chroot/usr/share/applications/blackstar-test.desktop").read_text()
if "Exec=konsole -e /usr/local/bin/blackstar-test" not in desktop_entry:
    raise SystemExit("Launcher gráfico do teste automático inválido.")
test_script = Path("scripts/blackstar-test.sh").read_text()
for diagnostic in (
    'VERSION="1.2"',
    'section "NVME TEMPERATURES"',
    '/sys/class/hwmon/hwmon*',
    'nvme smart-log',
    'readlink -f "$hwmon/device"',
    'Sensor auxiliar NVMe >= 85°C',
    'Nenhum erro não classificado no journal deste boot.',
    'obexd.*(Evolution Data Server|evolution-source-registry)',
    'journalctl -b -p err -o short-iso',
    '[MAC-REDACTED]',
    '[IP-REDACTED]',
    'NR <= 30',
):
    if diagnostic not in test_script:
        raise SystemExit(f"Diagnóstico automático ausente ou incompleto: {diagnostic}")

mr9a_script = Path("scripts/blackstar-mr9a-audit.sh").read_text()

# Exercise the actual sed-based redaction function, not only its source text.
import re
import subprocess

redaction_match = re.search(
    r"redact_sensitive\(\) \{.*?\n\}",
    mr9a_script,
    flags=re.DOTALL,
)
if not redaction_match:
    raise SystemExit("Função de anonimização MR9A não encontrada.")
redaction_test = redaction_match.group(0) + """
printf '%s\\n' 'uuid=123e4567-e89b-12d3-a456-426614174000 mac=00:11:22:33:44:55 ip=192.0.2.10 path=/home/alice/private.txt root=/root/.ssh/id' | redact_sensitive
"""
redaction_result = subprocess.run(
    ["bash", "-c", redaction_test],
    check=True,
    capture_output=True,
    text=True,
).stdout
for expected in ("[UUID-REDACTED]", "[MAC-REDACTED]", "[IP-REDACTED]", "[HOME-REDACTED]"):
    if expected not in redaction_result:
        raise SystemExit(f"Anonimização MR9A não produziu {expected}.")
for original in (
    "123e4567-e89b-12d3-a456-426614174000",
    "00:11:22:33:44:55",
    "192.0.2.10",
    "/home/alice/private.txt",
    "/root/.ssh/id",
):
    if original in redaction_result:
        raise SystemExit(f"Anonimização MR9A deixou identificador exposto: {original}.")
if "printf 'Distribution: %s %s\\\\n'" in mr9a_script:
    raise SystemExit("A saída de distribuição contém escape duplicado.")
if "printf 'Distribution: %s %s\\n'" not in mr9a_script:
    raise SystemExit("Identificação da distribuição ausente ou com quebra de linha inválida.")
for diagnostic in (
    "MACHINIST MR9A PRO V1.2",
    'Version: 1.16',
    "/sys/class/hwmon/hwmon*",
    "nct6775",
    "ACPI BIOS Error",
    "/sys/kernel/iommu_groups",
    "read-only",
    "no modules loaded",
    "SECURE BOOT AND UEFI STATE",
    "REBAR AND PCIe RESOURCES",
    "PCIe topology (device-to-root-port hierarchy)",
    "PCIe upstream bridge link capability/status",
    'LINK_INFO="$(lspci -s "$address" -vv 2>/dev/null | grep -E \'LnkCap:|LnkSta:\' || true)"',
    "link capability/status unavailable",
    'readlink -f "/sys/bus/pci/devices/$address"',
    "Intel microcode",
    "não foi possível criar um diretório privado para o relatório",
    "ACPI TABLE INVENTORY",
    "umask 077",
    'set -o noclobber',
    'mktemp -d -p /tmp',
    'REPORT_DIR',
    'REPORT_FALLBACK',
    'tee /dev/fd/3',
    "OPERATING SYSTEM AND KERNEL",
    'value="$(dmidecode -s "$key" 2>/dev/null || true)"',
    '/sys/class/dmi/id/board_vendor',
    'redact_sensitive',
    '[UUID-REDACTED]',
    '[MAC-REDACTED]',
    '[IP-REDACTED]',
    'REPORT_DISPLAY',
):
    if diagnostic not in mr9a_script:
        raise SystemExit(f"Diagnóstico MR9A ausente ou incompleto: {diagnostic}")

# Exercise the actual Bash noclobber behavior used by the audit report.
# Existing files and symlinks must not be overwritten or followed.
report_safety_test = r"""
set -euo pipefail
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
printf 'keep-me\n' > "$tmp/existing"
printf 'target-data\n' > "$tmp/target"
ln -s "$tmp/target" "$tmp/link"
for path in "$tmp/existing" "$tmp/link"; do
    if (set -o noclobber; : > "$path") 2>/dev/null; then
        echo "noclobber unexpectedly opened $path" >&2
        exit 1
    fi
done
[[ "$(cat "$tmp/existing")" == "keep-me" ]]
[[ "$(cat "$tmp/target")" == "target-data" ]]
umask 077
created="$tmp/private"
(set -o noclobber; : > "$created")
mode="$(stat -c '%a' "$created")"
[[ "$mode" == "600" ]] || { echo "private report mode is $mode, expected 600" >&2; exit 1; }
"""
subprocess.run(["bash", "-c", report_safety_test], check=True)
if 'exec 3>>"$REPORT"' in mr9a_script:
    raise SystemExit("Fallback MR9A reabre o caminho do relatório e permite condição de corrida.")


for diagnostic in (
    "Current per-core frequency (sysfs, when exposed)",
    "Thermal-throttle counters",
    "Sensor readings (including fan RPM when exposed",
    "hwmon temperature and fan inputs exposed by sysfs",
    "NVMe HEALTH AND SMART",
    "nvme smart-log",
    "dmidecode reads SMBIOS Type 17 records; it does not read raw SPD EEPROM data.",
    "GPU DRIVER AND GRAPHICS RUNTIME",
    "mem_info_vram_total",
    "OpenGL renderer and direct-rendering summary",
    "Vulkan device summary",
    "glxinfo -B",
    "vulkaninfo --summary",
    "Physical Resizable BAR",
    "SMBIOS Type 16 physical memory arrays",
    "SMBIOS Type 17 installed memory devices",
    "Configured Memory Speed:",
    "Bank Locator:",
    "Rank:",
    "dimm_mem_type",
    "dimm_edac_mode",
    "NUMA memory-node topology",
    "does not read raw SPD EEPROM data",
    "confirmed physical channel count",
    "ACPI SUSPEND, WAKEUP AND POWER POLICY",
    "/sys/power/state",
    "/sys/power/mem_sleep",
    "/sys/power/disk",
    "platform_profile_choices",
    "energy_performance_preference",
    "Wakeup-capable devices and current wakeup policy",
    "PM: suspend",
    "suspend-resume messages from current boot",
    "does not trigger suspend, hibernate",
    "USB, XHCI, MSI/MSI-X AND IRQ DISTRIBUTION",
    "lsusb -t",
    "/sys/bus/pci/drivers/xhci_hcd",
    "msi_irqs",
    "/proc/interrupts",
    "smp_affinity_list",
    "irqbalance",
    "No IRQ affinity, controller reset",
    "AUDIO CONTROLLERS, ALSA AND PIPEWIRE",
    "/proc/asound/cards",
    "/proc/asound/pcm",
    "/proc/asound/modules",
    "/sys/class/sound",
    "aplay -l",
    "arecord -l",
    "pactl list short sinks",
    "pactl list short sources",
    "wpctl status",
    "Audio-related kernel messages from this boot",
    "does not play/record audio",
    "NETWORK CONTROLLERS, LINK AND DRIVER HEALTH",
    "Ethernet/Wi-Fi/network controllers and bound drivers",
    "ethtool -i",
    "Speed:|Duplex:|Auto-negotiation:|Link detected:",
    "nmcli -t -f DEVICE,TYPE,STATE device status",
    "Wireless radio block state",
    "Network/firmware-related kernel messages from this boot",
    "does not display IP addresses, MAC addresses, routes, DNS configuration, SSIDs",
    "SATA, AHCI AND BLOCK STORAGE HEALTH",
    "SATA/AHCI/RAID storage controllers and bound drivers",
    "lsblk -dnpo NAME,TYPE,TRAN,MODEL,SIZE",
    "/sys/class/scsi_host/host",
    "/sys/class/ata_link/link",
    "sata_spd_limit",
    "UDMA_CRC_Error_Count",
    "Storage-related kernel messages from this boot",
    "does not run self-tests, benchmarks, writes, TRIM",
    "FILESYSTEM CAPACITY AND HEALTH SIGNALS",
    "df -hPT",
    "df -iP",
    "findmnt -n -o FSTYPE",
    "mount_state=",
    "Filesystem-related kernel errors from this boot",
    "No fsck, repair, mount change, or write operation is performed.",
    "PCIe AER, DPC AND LINK ERROR HEALTH",
    "AMDGPU RUNTIME TELEMETRY AND POWER STATES",
    "AMDGPU KERNEL MODULE AND FIRMWARE PROVENANCE",
    "/sys/module/amdgpu",
    "AMDGPU module metadata from modinfo",
    "Firmware loading and AMDGPU initialization messages",
    "Installed AMD graphics firmware package state",
    "No module reload, firmware update, package installation or GPU reset",
    "GPU COMPUTE AND VIDEO ACCELERATION RUNTIMES",
    "DRM/KMS DISPLAY CONNECTORS AND SESSION",
    "/sys/class/drm/card",
    "Display connector state and advertised modes",
    "advertised mode:",
    "EDID bytes:",
    "Wayland display present:",
    "EDID serial identifiers are intentionally omitted",
    "DRM render nodes and access permissions",
    "VA-API driver/profile summary",
    "Codec profile classification (VA-API advertised entrypoints only)",
    "decode | %s | %s",
    "encode | %s | %s",
    "H.264",
    "HEVC",
    "VP9",
    "AV1",
    "VAEntrypointVLD",
    "VAEntrypointEnc",
    "vainfo --display drm --device",
    "OpenCL platform/device summary",
    "ROCm/HSA agent summary",
    "rocm-smi --showproductname --showdriverversion",
    "Relevant installed userspace components",
    "FFmpeg hardware acceleration methods and codec components",
    "ffmpeg -hide_banner -hwaccels",
    "Hardware-related decoders",
    "Hardware-related encoders",
    "FFmpeg build configuration",
    "GStreamer hardware video elements",
    "gst-inspect-1.0",
    "No media is opened, encoded, decoded or benchmarked",
    "no workload, encode/decode, benchmark, package installation",
    "power_dpm_state",
    "power_dpm_force_performance_level",
    "gpu_busy_percent",
    "mem_info_vram_used",
    "mem_info_vram_total",
    "pp_dpm_sclk",
    "pp_dpm_mclk",
    "pp_dpm_pcie",
    "AMDGPU reset, ring timeout, firmware and power-management messages from this boot",
    "does not change DPM, clocks, voltage, fan curves",
    "aer_dev_correctable",
    "aer_dev_nonfatal",
    "aer_dev_fatal",
    "aer_rootport_total_err_cor",
    "Downstream Port Containment",
    "PCIe-related error and recovery messages from this boot",
    "does not reset counters, retrain links, change ASPM",




):
    if diagnostic not in mr9a_script:
        raise SystemExit(f"Diagnóstico MR9A ausente ou incompleto: {diagnostic}")

mr9a_desktop = Path("build/includes.chroot/usr/share/applications/blackstar-mr9a-audit.desktop").read_text()
if "Exec=konsole -e /usr/local/bin/blackstar-mr9a-audit" not in mr9a_desktop:
    raise SystemExit("Launcher gráfico da auditoria MR9A inválido.")

journal_block = test_script.split('if has journalctl; then', 1)[1].split(
    'section "SHORT CPU AND MEMORY BENCHMARK"', 1
)[0]
if r"printf '%s\\n'" in journal_block:
    raise SystemExit("Diagnóstico do journal imprime separadores \\n literais.")
if r"Error\\(s\\)" in journal_block:
    raise SystemExit("Regex de classificação PowerDevil possui escape duplicado.")
if r"(\\.[0-9]{1,3})" in journal_block:
    raise SystemExit("Regex de anonimização IPv4 possui escape duplicado.")

# Exercise package inventory generation with a tiny synthetic dpkg database.
import json
with tempfile.TemporaryDirectory() as temp:
    root = Path(temp) / "root"
    output = Path(temp) / "report"
    (root / "var/lib/dpkg").mkdir(parents=True)
    (root / "usr/share/doc/pkg-with-copyright").mkdir(parents=True)
    (root / "usr/share/doc/pkg-with-copyright/copyright").write_text("Format: https://www.debian.org/doc/packaging-manuals/copyright-format/1.0/")
    (root / "var/lib/dpkg/status").write_text(
        "Package: pkg-with-copyright\nStatus: install ok installed\nVersion: 1.0\nArchitecture: amd64\n\n"
        "Package: pkg-without-copyright\nStatus: install ok installed\nVersion: 2.0\nArchitecture: all\n\n"
        "Package: not-installed\nStatus: deinstall ok config-files\nVersion: 3.0\n\n"
    )
    subprocess.run(
        ["python3", "scripts/generate-license-inventory.py", str(root), "--output-dir", str(output)],
        check=True, capture_output=True, text=True,
    )
    report = json.loads((output / "package-license-inventory.json").read_text())
    if report["package_count"] != 2 or report["copyright_file_present_count"] != 1 or report["copyright_file_missing_count"] != 1:
        raise SystemExit("Inventário de licenças contou incorretamente pacotes ou arquivos copyright.")
    if {item["package"] for item in report["packages"]} != {"pkg-with-copyright", "pkg-without-copyright"}:
        raise SystemExit("Inventário incluiu pacote não instalado ou perdeu pacote instalado.")
    if not (output / "package-license-inventory.csv").is_file() or not (output / "package-license-inventory-summary.txt").is_file():
        raise SystemExit("Inventário não gerou todos os formatos esperados.")

print("Validação estrutural, KDE e suítes automáticas de hardware aprovadas.")
PY

python3 scripts/check-live-system.py --self-test

bash scripts/blackstar-apply-profile.sh universal
bash scripts/blackstar-apply-profile.sh performance
