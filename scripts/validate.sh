#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

while IFS= read -r -d "" script; do
    bash -n "$script"
done < <(find scripts -type f -name "*.sh" -print0)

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
    "scripts/blackstar-t495-audit.sh",
    "scripts/blackstar-t495-dolby-detect.sh",
    "scripts/tests/test-t495-dolby-detect.sh",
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
    "pciutils", "mesa-utils", "vulkan-tools", "lm-sensors", "sysbench",
    "firmware-amd-graphics", "libgl1-mesa-dri", "mesa-vulkan-drivers",
}
missing_hardware = expected_hardware - base
if missing_hardware:
    raise SystemExit("Pacotes de hardware/diagnóstico ausentes: " + ", ".join(sorted(missing_hardware)))

for path in (
    "scripts/blackstar-hw-audit.sh",
    "scripts/blackstar-apply-profile.sh",
    "scripts/blackstar-benchmark.sh",
    "scripts/blackstar-test.sh",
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

dolby_detect = Path("scripts/blackstar-t495-dolby-detect.sh").read_text()
for requirement in (
    'EXPECTED_CODEC="0x10ec0257"',
    'EXPECTED_SUBSYSTEM="0x17aa5125"',
    'DMI_ROOT="${BLACKSTAR_DMI_ROOT:-/sys/class/dmi/id}"',
    'ASOUND_ROOT="${BLACKSTAR_ASOUND_ROOT:-/proc/asound}"',
    'ThinkPad T495',
    'codec#*',
    'STATUS: hardware identity confirmed; Dolby processing remains disabled.',
    'STATUS: no Dolby profile will be selected or activated.',
):
    if requirement not in dolby_detect:
        raise SystemExit(f"Detecção Dolby T495 insegura ou incompleta: {requirement}")
if any(token in dolby_detect for token in ("systemctl", "pw-cli", "easyeffects", "pactl", "wpctl")):
    raise SystemExit("Detecção Dolby T495 não pode ativar DSP nem alterar roteamento.")

t495_audit = Path("scripts/blackstar-t495-audit.sh").read_text()
for diagnostic in (
    "ThinkPad T495 hardware inventory",
    "read-only",
    "/sys/class/dmi/id/product_name",
    "lspci -nnk",
    "lsusb",
    "/proc/asound/card*/codec#*",
    "/sys/class/power_supply",
    "/sys/class/backlight",
    "MANUAL TESTS REQUIRED",
    "MAC-REDACTED",
    "UUID-REDACTED",
    "IPV6-REDACTED",
    "journalctl -b -k --no-pager -p warning -o cat",
    "bluetoothctl list 2>&1 | sed -E",
    "[MAC-REDACTED]",
    '$(basename "$REPORT")',
):
    if diagnostic not in t495_audit:
        raise SystemExit(f"Auditoria T495 ausente ou incompleta: {diagnostic}")
if 'bluetoothctl list 2>&1 || true' in t495_audit:
    raise SystemExit("Auditoria T495 pode expor o endereço MAC Bluetooth.")
if 'printf \'Report: %s' in t495_audit or 'printf \'Inventory complete. Report: %s' in t495_audit:
    raise SystemExit("Auditoria T495 pode expor o caminho absoluto do relatório.")

print("Validação estrutural, KDE, suíte de hardware e auditoria T495 aprovadas.")
PY

bash scripts/tests/test-t495-dolby-detect.sh

bash scripts/blackstar-apply-profile.sh universal
bash scripts/blackstar-apply-profile.sh performance
