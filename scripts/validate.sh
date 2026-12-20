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
    "scripts/blackstar-test.sh",
    "scripts/blackstar-mr9a-audit.sh",
    "docs/MR9A-PRO.md",
    "build/includes.chroot/usr/share/applications/blackstar-mr9a-audit.desktop",
    "build/includes.chroot/usr/share/applications/blackstar-test.desktop",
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
    "pciutils", "dmidecode", "mesa-utils", "vulkan-tools", "lm-sensors", "sysbench",
    "firmware-amd-graphics", "libgl1-mesa-dri", "mesa-vulkan-drivers",
}
missing_hardware = expected_hardware - base
if missing_hardware:
    raise SystemExit("Pacotes de hardware/diagnóstico ausentes: " + ", ".join(sorted(missing_hardware)))

for path in (
    "scripts/blackstar-hw-audit.sh",
    "scripts/blackstar-mr9a-audit.sh",
    "scripts/blackstar-apply-profile.sh",
    "scripts/blackstar-benchmark.sh",
    "scripts/blackstar-test.sh",
):
    if not Path(path).is_file():
        raise SystemExit(f"Script de hardware ausente: {path}")

mr9a_script = Path("scripts/blackstar-mr9a-audit.sh").read_text()
for feature in (
    "dmidecode --string",
    "/sys/bus/pci/devices",
    "current_link_speed",
    "/sys/kernel/iommu_groups",
    "/sys/devices/system/edac/mc",
    "/sys/class/hwmon/hwmon*",
    "journalctl -k -b",
):
    if feature not in mr9a_script:
        raise SystemExit(f"Auditoria MR9A incompleta: {feature}")
for forbidden in ("sensors-detect", "modprobe", "setpci", "devmem", "wrmsr"):
    if forbidden in mr9a_script:
        raise SystemExit(f"Operação proibida encontrada na auditoria MR9A: {forbidden}")

build_script = Path("scripts/build-base-iso.sh").read_text()
if 'install -m 0755 "$ROOT/scripts/blackstar-mr9a-audit.sh" config/includes.chroot/usr/local/bin/blackstar-mr9a-audit' not in build_script:
    raise SystemExit("Auditoria MR9A não está integrada ao filesystem da ISO.")
workflow = Path(".github/workflows/iso-base.yml").read_text()
if "scripts/blackstar-mr9a-audit.sh" not in workflow or "usr/local/bin/blackstar-mr9a-audit" not in workflow:
    raise SystemExit("Workflow da ISO não acompanha/verifica a auditoria MR9A.")

mr9a_launcher = Path("build/includes.chroot/usr/share/applications/blackstar-mr9a-audit.desktop").read_text()
if "Exec=konsole -e sudo /usr/local/bin/blackstar-mr9a-audit" not in mr9a_launcher:
    raise SystemExit("Launcher KDE da auditoria MR9A inválido.")
if "blackstar-mr9a-audit.desktop" not in build_script:
    raise SystemExit("Launcher KDE da auditoria MR9A não está integrado à ISO.")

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

print("Validação estrutural, KDE, auditoria MR9A e suíte automática aprovadas.")
PY

bash scripts/blackstar-apply-profile.sh universal
bash scripts/blackstar-apply-profile.sh performance
