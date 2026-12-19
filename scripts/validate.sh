#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

for script in scripts/*.sh; do
    bash -n "$script"
done

python3 - <<'PY'
from pathlib import Path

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
    "firmware-amd-graphics", "libgl1-mesa-dri", "mesa-vulkan-drivers", "dmidecode", "mokutil",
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
if "printf 'Distribution: %s %s\\\\n'" in mr9a_script:
    raise SystemExit("A saída de distribuição contém escape duplicado.")
if "printf 'Distribution: %s %s\\n'" not in mr9a_script:
    raise SystemExit("Identificação da distribuição ausente ou com quebra de linha inválida.")
for diagnostic in (
    "MACHINIST MR9A PRO V1.2",
    "/sys/class/hwmon/hwmon*",
    "nct6775",
    "ACPI BIOS Error",
    "/sys/kernel/iommu_groups",
    "read-only",
    "no modules loaded",
    "SECURE BOOT AND UEFI STATE",
    "REBAR AND PCIe RESOURCES",
    "Intel microcode",
    "não foi possível criar o relatório",
    "ACPI TABLE INVENTORY",
    "umask 077",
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

mr9a_desktop = Path("build/includes.chroot/usr/share/applications/blackstar-mr9a-audit.desktop").read_text()
if "Exec=konsole -e /usr/local/bin/blackstar-mr9a-audit" not in mr9a_desktop:
    raise SystemExit("Launcher gráfico da auditoria MR9A inválido.")

print("Validação estrutural, KDE e suítes automáticas de hardware aprovadas.")
PY

bash scripts/blackstar-apply-profile.sh universal
bash scripts/blackstar-apply-profile.sh performance
