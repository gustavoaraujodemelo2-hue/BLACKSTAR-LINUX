#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

for script in scripts/*.sh scripts/tests/*.sh; do
    bash -n "$script"
done
python3 -m py_compile scripts/blackstar-redact.py scripts/blackstar-bug-report.py scripts/blackstar-nvidia-gpu-report.py scripts/blackstar-t495-power.py scripts/blackstar-t495-cpufreq-report.py

python3 - <<'PY'
from pathlib import Path

required = [
    "README.md",
    "build/brasil-release/control",
    "build/brasil-wallpaper/control",
    "build/brasil-wallpaper/postinst",
    "build/brasil-wallpaper/postrm",
    "build/brasil-wallpaper/copyright",
    "build/brasil-wallpaper/wallpaper/metadata.json",
    "build/brasil-wallpaper/wallpaper/contents/images/1920x1080.svg",
    "build/brasil-wallpaper/wallpaper/contents/images/2560x1440.svg",
    "build/brasil-wallpaper/wallpaper/contents/images/3840x2160.svg",
    "build/brasil-wallpaper/wallpaper/contents/images/7680x4320.svg",
    "build/brasil-wallpaper/wallpaper/contents/images/3840x2400.svg",
    "build/brasil-wallpaper/wallpaper/contents/images/3840x2560.svg",
    "build/brasil-wallpaper/wallpaper/contents/images/3840x2880.svg",
    "build/brasil-wallpaper/wallpaper/contents/images/5120x2160.svg",
    "build/brasil-wallpaper/wallpaper/contents/images/7680x2160.svg",
    "build/brasil-wallpaper/wallpaper/contents/images/2160x3840.svg",
    "docs/BRANDING.md",
    "scripts/tests/test-brasil-wallpaper-package.sh",
    "build/brasil-release/os-release",
    "build/brasil-release/preinst",
    "build/brasil-release/postrm",
    "scripts/tests/test-brasil-release-package.sh",
    "scripts/configure-brasil-live-os-release.sh",
    "ROADMAP.md",
    "docs/ARCHITECTURE.md",
    "docs/POWER-MANAGEMENT.md",
    "docs/BUILDING.md",
    "docs/SECURITY.md",
    "docs/VANILLA-KERNEL-BUILD.md",
    "scripts/build-vanilla-kernel.sh",
    "scripts/create-kernel-mok-key.sh",
    ".github/workflows/build-vanilla-kernel.yml",
    "docs/CHECKLISTS.md",
    "docs/HARDWARE-OPTIMIZATION.md",
    "docs/NVIDIA-GRAPHICS-DRIVERS.md",
    "scripts/blackstar-test.sh",
    "scripts/blackstar-nvidia-gpu-report.py",
    "scripts/blackstar-redact.py",
    "scripts/blackstar-bug-report.py",
    "scripts/tests/test-bug-report.sh",
    "docs/BUG-REPORTING.md",
    ".github/ISSUE_TEMPLATE/bug_report.yml",
    "build/includes.chroot/usr/share/applications/blackstar-bug-report.desktop",
    "scripts/tests/test-privacy-redaction.sh",
    "scripts/blackstar-t495-audit.sh",
    "scripts/blackstar-t495-dolby-detect.sh",
    "scripts/blackstar-t495-power.py",
    "scripts/blackstar-t495-cpufreq-report.py",
    "scripts/tests/test-t495-cpufreq-report.py",
    "scripts/tests/test-t495-audit-privacy.sh",
    "scripts/tests/test-t495-dolby-detect.sh",
    "scripts/tests/test-t495-power.py",
    "build/brasil-t495-power/control",
    "build/brasil-t495-power/postinst",
    "build/brasil-t495-power/prerm",
    "build/brasil-t495-power/postrm",
    "build/brasil-t495-power/systemd/brasil-t495-amdgpu-dpm-default.service",
    "build/brasil-t495-power/desktop/blackstar-t495-power.desktop",
    "scripts/tests/test-t495-power-package.sh",
    "docs/THINKPAD-T495-COMPATIBILITY.md",
    "docs/THINKPAD-T495-DOLBY-AUDIO.md",
    "scripts/blackstar-mr9a-audit.sh",
    "docs/MR9A-PRO.md",
    "build/includes.chroot/usr/share/applications/blackstar-mr9a-audit.desktop",
    "build/includes.chroot/usr/share/applications/blackstar-test.desktop",
    "build/packages/base-live.list.chroot",
    "build/packages/desktop.list.chroot",
    "build/packages/amd.list.chroot",
    "build/packages/installer-calamares.list.chroot",
    "build/includes.chroot/usr/share/applications/calamares-install-debian.desktop",
    "scripts/tests/test-installer-profile.sh",
    "scripts/tests/test-installer-apt-sources.sh",
    "scripts/tests/test-calamares-helper-diversion.sh",
    "build/installer/calamares-sources-final",
    "scripts/tests/test-system-defaults.sh",
    "scripts/configure-qemu-diagnostic-bootloader.sh",
    "scripts/configure-qemu-diagnostic-readiness.sh",
    "scripts/tests/test-qemu-diagnostic-readiness.sh",
    "scripts/tests/test-firmware-manifest.sh",
    "scripts/tests/test-discover-fwupd.sh",
    "scripts/tests/test-nvidia-driver-policy.sh",
    "scripts/tests/test-nvidia-gpu-report.py",
    "docs/INSTALLER-PROTOTYPE.md",
    ".github/workflows/validate.yml",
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
expected_desktop = {"task-kde-desktop", "sddm", "plasma-workspace", "plasma-desktop", "kdialog", "xdg-utils"}
missing_desktop = expected_desktop - desktop
if missing_desktop:
    raise SystemExit("Pacotes KDE ausentes: " + ", ".join(sorted(missing_desktop)))

base = packages("build/packages/base-live.list.chroot")
if "debian-archive-keyring" not in base:
    raise SystemExit("Chaveiro oficial Debian ausente do manifesto base.")
if "systemd-timesyncd" not in base:
    raise SystemExit("Cliente NTP oficial systemd-timesyncd ausente do manifesto base.")
expected_hardware = {
    "intel-microcode", "amd64-microcode", "firmware-iwlwifi", "firmware-realtek",
    "zram-tools", "power-profiles-daemon", "python3-minimal",
    "alsa-utils", "pulseaudio-utils", "usbutils", "iputils-ping",
    "pciutils", "dmidecode", "mesa-utils", "vulkan-tools", "lm-sensors", "sysbench",
    "firmware-amd-graphics", "libgl1-mesa-dri", "mesa-vulkan-drivers",
}
missing_hardware = expected_hardware - base
if missing_hardware:
    raise SystemExit("Pacotes de hardware/diagnóstico ausentes: " + ", ".join(sorted(missing_hardware)))

amd = packages("build/packages/amd.list.chroot")
expected_amd = {"firmware-amd-graphics", "mesa-vulkan-drivers", "libgl1-mesa-dri", "mesa-va-drivers"}
if expected_amd - amd:
    raise SystemExit("Manifesto AMD incompleto: " + ", ".join(sorted(expected_amd - amd)))

installer = packages("build/packages/installer-calamares.list.chroot")
expected_installer = {"calamares", "calamares-settings-debian", "x11-xserver-utils"}
if expected_installer - installer:
    raise SystemExit("Perfil Calamares incompleto: " + ", ".join(sorted(expected_installer - installer)))
if installer & (base | desktop | amd):
    raise SystemExit("Calamares deve permanecer fora dos manifestos padrão.")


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
if 'install -m 0644 "$ROOT/scripts/blackstar-nvidia-gpu-report.py" config/includes.chroot/usr/local/bin/blackstar-nvidia-gpu-report.py' not in build_script:
    raise SystemExit("Relatório NVIDIA somente de leitura não está integrado à ISO.")
if "blackstar-nvidia-gpu-report.py" not in Path("scripts/blackstar-test.sh").read_text():
    raise SystemExit("Teste automático não chama o diagnóstico NVIDIA.")
installer_apt_helper = Path("build/installer/calamares-sources-final").read_text()
for apt_source_script in (build_script, installer_apt_helper):
    if "debian-archive-keyring.pgp" not in apt_source_script:
        raise SystemExit("As fontes APT devem usar o caminho canônico debian-archive-keyring.pgp.")
    if "debian-archive-keyring.gpg" in apt_source_script:
        raise SystemExit("O caminho de compatibilidade debian-archive-keyring.gpg não deve ser usado.")
if 'LIVE_BOOT_APPEND="boot=live components"' not in build_script:
    raise SystemExit("O perfil de produção deve manter somente boot=live components.")
for debug_parameter in ("earlycon=", "systemd.show_status=1", "loglevel=7"):
    if debug_parameter in build_script:
        raise SystemExit(f"Parâmetro não autorizado no boot Live: {debug_parameter}")
diagnostic_console_block = (
    'if [[ "$QEMU_DIAGNOSTIC" == "true" ]]; then\n'
    '    LIVE_BOOT_APPEND+=" console=ttyS0,115200 console=tty0"\n'
    'fi'
)
if diagnostic_console_block not in build_script:
    raise SystemExit("As consoles VGA/serial devem ser acrescentadas somente dentro do modo QEMU diagnóstico.")
diagnostic_helper = 'bash "$ROOT/scripts/configure-qemu-diagnostic-bootloader.sh"'
helper_index = build_script.find(diagnostic_helper)
diagnostic_gate_index = build_script.find(
    'if [[ "$QEMU_DIAGNOSTIC" == "true" ]]; then',
    build_script.find('--bootappend-live "$LIVE_BOOT_APPEND"'),
)
diagnostic_gate_end = build_script.find("\nfi", diagnostic_gate_index)
if (
    helper_index < 0
    or diagnostic_gate_index < 0
    or diagnostic_gate_end < 0
    or not diagnostic_gate_index < helper_index < diagnostic_gate_end
):
    raise SystemExit("O timeout ISOLINUX deve ser aplicado após lb config e somente dentro do modo QEMU diagnóstico.")
readiness_install = 'bash "$ROOT/scripts/configure-qemu-diagnostic-readiness.sh" "$LIVE_ROOT"'
if build_script.count(readiness_install) != 1:
    raise SystemExit("O marcador de prontidão Plasma deve ser incorporado a toda ISO, uma única vez.")
readiness_install_index = build_script.find(readiness_install)
live_root_index = build_script.find('LIVE_ROOT="$WORK/chroot/chroot"')
binary_index = build_script.find("\nlb binary\n", live_root_index)
if live_root_index < 0 or binary_index < 0 or not live_root_index < readiness_install_index < binary_index:
    raise SystemExit("O marcador de prontidão deve ser instalado no snapshot live antes da montagem da ISO.")
readiness_helper = Path("scripts/configure-qemu-diagnostic-readiness.sh").read_text()
for readiness_guard in (
    'systemd-detect-virt --quiet --vm',
    '[ ! -c "$serial_device" ]',
    'ConditionVirtualization=vm',
    'ConditionPathExists=/dev/ttyS0',
    'Wants=blackstar-qemu-diagnostics.service',
    'After=blackstar-qemu-diagnostics.service',
    'ConditionPathExists=!/run/blackstar-qemu/plasma-session-ready',
    'RemainAfterExit=yes',
    'OnBootSec=120s',
    'PathExists=/run/blackstar-qemu/plasma-session-ready',
    'Unit=blackstar-qemu-plasma-readiness.service',
    'RemainAfterExit=yes',
    'WantedBy=graphical.target',
):
    if readiness_guard not in readiness_helper:
        raise SystemExit(f"Ativação segura do marcador Plasma incompleta: {readiness_guard}")
if 'ConditionKernelCommandLine=console=ttyS0,115200' in readiness_helper:
    raise SystemExit("Readiness QEMU não deve depender de parâmetros extras no boot padrão.")
if 'WantedBy=graphical.target' in readiness_helper.split('[Service]', 1)[1].split('EOF', 1)[0]:
    raise SystemExit("O serviço que emite a readiness serial não deve bloquear graphical.target.")
if 'QEMU_DIAGNOSTIC="${BLACKSTAR_QEMU_DIAGNOSTIC:-false}"' not in build_script:
    raise SystemExit("O modo diagnóstico QEMU deve ser opt-in e desabilitado por padrão.")
for time_sync_guard in (
    'chroot "$LIVE_ROOT" /usr/bin/systemctl --root=/ enable systemd-timesyncd.service',
    'LIVE_SYSTEMCTL="$LIVE_ROOT/usr/bin/systemctl"',
    'LIVE_TIMESYNCD_WANTS="$LIVE_ROOT/etc/systemd/system/sysinit.target.wants/systemd-timesyncd.service"',
    'chroot "$LIVE_ROOT" /usr/bin/systemctl --root=/ is-enabled systemd-timesyncd.service',
):
    if time_sync_guard not in build_script:
        raise SystemExit(f"Sincronização automática NTP não integrada corretamente: {time_sync_guard}")
for apt_installer_guard in (
    'CALAMARES_SOURCES_HELPER="/usr/share/calamares/helpers/calamares-sources-final"',
    'chroot "$LIVE_ROOT" /usr/bin/dpkg-divert --local --add --rename',
    'build/installer/calamares-sources-final',
):
    if apt_installer_guard not in build_script:
        raise SystemExit(f"Fontes APT do sistema instalado não são normalizadas pelo Calamares: {apt_installer_guard}")
for installer_guard in (
    'INSTALLER_PROFILE="${BLACKSTAR_INSTALLER_PROFILE:-none}"',
    'WORK="$ROOT/.build-calamares-work"',
    'OUT="$ROOT/build-output-calamares"',
    'brasil-linux-calamares-installer-prototype-amd64.iso',
    'installer-calamares.list.chroot',
    'calamares-install-debian.desktop',
    '--debian-installer false',
    'installer_profile=%s',
):
    if installer_guard not in build_script:
        raise SystemExit(f"Perfil de instalador isolado ou registro de proveniência ausente: {installer_guard}")
if 'install -m 0644 "$ROOT/scripts/blackstar-redact.py" config/includes.chroot/usr/local/bin/blackstar-redact.py' not in build_script:
    raise SystemExit("Redator de privacidade não está integrado ao filesystem da ISO.")
if 'install -m 0755 "$ROOT/scripts/blackstar-bug-report.py" config/includes.chroot/usr/local/bin/blackstar-bug-report' not in build_script:
    raise SystemExit("Relator de bugs não está integrado ao filesystem da ISO.")
if 'blackstar-bug-report.desktop' not in build_script:
    raise SystemExit("Atalho KDE do relator de bugs não está integrado à ISO.")
if 'install -m 0755 "$ROOT/scripts/blackstar-mr9a-audit.sh" config/includes.chroot/usr/local/bin/blackstar-mr9a-audit' not in build_script:
    raise SystemExit("Auditoria MR9A não está integrada ao filesystem da ISO.")
if 'install -m 0755 "$ROOT/scripts/blackstar-hw-audit.sh" config/includes.chroot/usr/local/bin/blackstar-hw-audit' not in build_script:
    raise SystemExit("Auditoria geral de hardware não está integrada ao filesystem da ISO.")
workflow = Path(".github/workflows/iso-base.yml").read_text()
# A bootloader banner or screenshot alone is not readiness. Every built ISO
# must emit the in-session Plasma marker over a VM-only serial port.
for qemu_readiness_guard in (
    "grep -Eqi 'l?ive system' \"$menu_ocr\"",
    "grep -Fq 'BLACKSTAR_QEMU_PLASMA_SESSION_READY' \"$serial_log\"",
    "capture_final_screen() {",
    "finish_confirmed_session() {",
    'local final_screenshot="$LOGDIR/qemu-${mode}.final-screen.ppm"',
    "PLASMA_SESSION_MARKER_NO_VISIBLE_VGA",
    'finish_confirmed_session "diagnostic serial marker"',
    'finish_confirmed_session "diagnostic serial marker at final check"',
):
    if qemu_readiness_guard not in workflow:
        raise SystemExit(f"QEMU boot readiness guard missing: {qemu_readiness_guard}")
if "grep -Eqi 'Debian GNU/Linux|login:'" in workflow or "grep -Eqi 'login:'" in workflow:
    raise SystemExit("QEMU readiness must not confuse the bootloader banner or a getty prompt with a Plasma-session marker.")
capture_finish_start = workflow.find("finish_confirmed_session() {")
capture_finish_end = workflow.find("\n            }", capture_finish_start)
if capture_finish_start < 0 or capture_finish_end < 0:
    raise SystemExit("QEMU diagnostic success handler is missing or malformed.")
capture_finish_body = workflow[capture_finish_start:capture_finish_end]
capture_call = capture_finish_body.find("capture_final_screen")
stop_call = capture_finish_body.find('kill "$pid"')
if capture_call < 0 or stop_call < 0 or capture_call > stop_call:
    raise SystemExit("A successful Plasma marker must be captured on VGA before QEMU is stopped.")
for included_audit in ("scripts/blackstar-mr9a-audit.sh", "scripts/blackstar-hw-audit.sh"):
    if included_audit not in workflow:
        raise SystemExit(f"Workflow da ISO não aciona rebuild quando muda: {included_audit}")
if "scripts/blackstar-bug-report.py" not in workflow:
    raise SystemExit("Workflow da ISO não aciona rebuild quando o relator de bugs muda.")

mr9a_launcher = Path("build/includes.chroot/usr/share/applications/blackstar-mr9a-audit.desktop").read_text()
if "Exec=konsole -e sudo /usr/local/bin/blackstar-mr9a-audit" not in mr9a_launcher:
    raise SystemExit("Launcher KDE da auditoria MR9A inválido.")
if "blackstar-mr9a-audit.desktop" not in build_script:
    raise SystemExit("Launcher KDE da auditoria MR9A não está integrado à ISO.")

bug_report_launcher = Path("build/includes.chroot/usr/share/applications/blackstar-bug-report.desktop").read_text()
if "Exec=/usr/local/bin/blackstar-bug-report" not in bug_report_launcher:
    raise SystemExit("Atalho KDE do relator de bugs inválido.")
desktop_entry = Path("build/includes.chroot/usr/share/applications/blackstar-test.desktop").read_text()
if "Exec=konsole -e /usr/local/bin/blackstar-test" not in desktop_entry:
    raise SystemExit("Launcher gráfico do teste automático inválido.")
test_script = Path("scripts/blackstar-test.sh").read_text()
for diagnostic_script in (
    "scripts/blackstar-test.sh",
    "scripts/blackstar-mr9a-audit.sh",
    "scripts/blackstar-hw-audit.sh",
):
    diagnostic_text = Path(diagnostic_script).read_text()
    if "umask 077" not in diagnostic_text or "set -o noclobber" not in diagnostic_text or "REPORT_FD" not in diagnostic_text:
        raise SystemExit(f"Criação exclusiva e permissões restritivas ausentes: {diagnostic_script}")
    if "blackstar-redact.py" not in diagnostic_text:
        raise SystemExit(f"Redator de privacidade não integrado: {diagnostic_script}")
for forbidden in ("MOUNTPOINTS", "/proc/cmdline"):
    if forbidden in Path("scripts/blackstar-mr9a-audit.sh").read_text() + Path("scripts/blackstar-hw-audit.sh").read_text():
        raise SystemExit(f"Auditoria de hardware não deve expor: {forbidden}")
for privacy_guard in (
    'basename "$REPORT"',
    'lsblk -o NAME,TYPE,SIZE,ROTA,TRAN,FSTYPE',
    '[IP-REDACTED]',
    r's/[0-9]{1,3}(\.[0-9]{1,3}){3}/[IP-REDACTED]/g',
    r's#/home/[^/[:space:]]+#/home/[USER]#g',
):
    if privacy_guard not in test_script:
        raise SystemExit(f"Proteção de privacidade ausente: {privacy_guard}")
if "MOUNTPOINTS" in test_script:
    raise SystemExit("Relatório de hardware não deve expor caminhos de montagem.")
redactor_script = Path("scripts/blackstar-redact.py").read_text()
for redaction_guard in ("EMAIL", "SECRET_ASSIGNMENT", "SSID", "SERIAL", "HOSTNAME-REDACTED", "MACHINE-ID-REDACTED", "ROOT_PATH", "URL_CREDENTIALS", "[REDACTED-CREDENTIALS]"):
    if redaction_guard not in redactor_script:
        raise SystemExit(f"Redação de privacidade adicional ausente: {redaction_guard}")
if redactor_script.index("URL_CREDENTIALS.sub") > redactor_script.index("EMAIL.sub"):
    raise SystemExit("Credenciais em URLs devem ser mascaradas antes da redação de e-mails.")

bug_reporter_script = Path("scripts/blackstar-bug-report.py").read_text()
for reporter_guard in (
    'journalctl', '--priority=warning', '--lines=',
    '--dmesg', 'coredumpctl', 'systemctl", "--failed',
    'pkexec', 'tarfile.open', 'info.uname = ""',
    'info.gname = ""', 'os.chmod(archive, 0o600)',
    'ISSUE_TEMPLATE = "bug_report.yml"',
    'urllib.parse.urlencode', 'não envia este arquivo automaticamente',
):
    if reporter_guard not in bug_reporter_script:
        raise SystemExit(f"Coleta/privacidade do relator de bugs incompleta: {reporter_guard}")
for forbidden_network in ("urllib.request", "requests.", "urlopen(", "http.client", "socket.create_connection"):
    if forbidden_network in bug_reporter_script:
        raise SystemExit(f"Envio de rede direto não permitido no relator: {forbidden_network}")
installer_launcher = Path("build/includes.chroot/usr/share/applications/calamares-install-debian.desktop").read_text()
for launcher_guard in (
    "Name=Instalar BRASIL Linux (protótipo)",
    "Exec=calamares-install-debian",
    "TryExec=calamares-install-debian",
    "GenericName=Instalador gráfico experimental",
    "Icon=install-debian",
    "disco virtual descartável",
):
    if launcher_guard not in installer_launcher:
        raise SystemExit(f"Launcher experimental do instalador inválido: {launcher_guard}")

issue_form = Path(".github/ISSUE_TEMPLATE/bug_report.yml").read_text()
for issue_field in ("id: component", "id: application", "id: timeframe", "id: description", "id: steps", "type: upload", "id: diagnostic", "id: screenshot"):
    if issue_field not in issue_form:
        raise SystemExit(f"Campo do formulário de bugs ausente: {issue_field}")

for diagnostic in (
    'VERSION="1.3"',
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

build_script = Path("scripts/build-base-iso.sh").read_text()
if '--apt-options "--yes -o APT::Update::Error-Mode=any -o Acquire::Retries=5 -o Acquire::https::Timeout=30 -o Acquire::https::CAInfo=/etc/ssl/certs/ca-certificates.crt"' not in build_script:
    raise SystemExit("Política APT estrita e bundle CAInfo explícito não estão aplicados ao live-build.")
for removed_iso_inspection in ("unsquashfs -no-progress -d", "APT_CHECK=", "filesystem.squashfs", "apt-sources-live"):
    if removed_iso_inspection in build_script:
        raise SystemExit(f"Inspeção automática pós-build da ISO deveria ser manual: {removed_iso_inspection}")
if "-o Acquire::https::CAInfo=/etc/ssl/certs/ca-certificates.crt" not in Path(".github/workflows/iso-base.yml").read_text():
    raise SystemExit("O bootstrap APT não aponta para o bundle de CAs atualizado.")
bootstrap_stage = build_script.find("lb bootstrap")
ca_copy_stage = build_script.find('install -D -m 0644 "$CA_BUNDLE" "$bootstrap_root/etc/ssl/certs/ca-certificates.crt"')
chroot_stage = build_script.find("lb chroot", ca_copy_stage)
if min(bootstrap_stage, ca_copy_stage, chroot_stage) < 0 or not bootstrap_stage < ca_copy_stage < chroot_stage:
    raise SystemExit("O bundle CA precisa ser copiado ao chroot/cache entre bootstrap e chroot.")
for stage in ("lb installer", "lb binary", "lb source"):
    if stage not in build_script:
        raise SystemExit(f"Etapa live-build ausente: {stage}")
if "cache/bootstrap" not in build_script or "cmp -s" not in build_script:
    raise SystemExit("O bundle CA precisa ser preparado/verificado também no cache bootstrap.")
if "https://cloudfront.debian.net/debian-security/" not in build_script:
    raise SystemExit("CDN HTTPS Debian para o arquivo de segurança não está configurado.")
for deb822_guard in (
    "Types: deb deb-src",
    "URIs: https://deb.debian.org/debian/",
    "Suites: trixie trixie-updates",
    "URIs: https://cloudfront.debian.net/debian-security/",
    "Suites: trixie-security",
    "Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp",
    "NAME=\"BRASIL Linux\"",
    "ID=brasil",
    "ID_LIKE=debian",
    "BRASIL_BASE_ID=debian",
    "BRASIL_BASE_VERSION=13",
    "BRASIL_BASE_CODENAME=trixie",
    "debian.sources",
    'LIVE_ROOT="$WORK/chroot/chroot"',
    'LIVE_ROOT_APT="$LIVE_ROOT/etc/apt"',
    'LIVE_APT_SOURCES_DIR="$LIVE_ROOT_APT/sources.list.d"',
    'LIVE_OS_RELEASE="$LIVE_ROOT/etc/os-release"',
    'LIVE_DEBIAN_VERSION_FILE="$LIVE_ROOT/etc/debian_version"',
    'debian_version=%s\\n',
    'cp -a "$LIVE_ROOT_APT" "$OUT/provenance/apt-sources-chroot"',
    'chroot "$LIVE_ROOT" /usr/bin/dpkg-query',
):
    if deb822_guard not in build_script:
        raise SystemExit(f"Fonte APT deb822 ou identidade Debian ausente: {deb822_guard}")
if not (
    build_script.index("lb chroot\n")
    < build_script.index("lb installer\n")
    < build_script.index("lb binary_chroot")
    < build_script.index('LIVE_ROOT="$WORK/chroot/chroot"')
    < build_script.index("Configurando as fontes APT Deb822 diretamente no snapshot final")
    < build_script.index("lb binary\n")
):
    raise SystemExit("As fontes Deb822 devem ser aplicadas ao snapshot final após lb binary_chroot, sem duplicar fontes no chroot temporário.")
if "https://security.debian.org/debian-security/" in build_script or "https://deb.debian.org/debian-security/" in build_script:
    raise SystemExit("O mirror de segurança deve usar o endpoint CloudFront definido.")
for insecure in (
    'Acquire::https::Verify-Peer "false"',
    'Acquire::https::Verify-Host "false"',
    "trusted=yes",
    "--no-check-certificate",
):
    if insecure in build_script:
        raise SystemExit(f"Configuração APT/TLS insegura detectada: {insecure}")
if "blackstar-amd.list.chroot" not in build_script:
    raise SystemExit("Manifesto de pacotes AMD não está integrado ao build.")
release_metadata = Path("build/brasil-release/os-release").read_text()

wallpaper_control = Path("build/brasil-wallpaper/control").read_text()
wallpaper_build = Path("scripts/build-base-iso.sh").read_text()
wallpaper_test = Path("scripts/tests/test-brasil-wallpaper-package.sh").read_text()
if "Package: brasil-wallpaper" not in wallpaper_control or "Depends: desktop-base, plasma-workspace" not in wallpaper_control:
    raise SystemExit("O pacote de papel de parede deve depender do desktop-base e do Plasma.")
if 'BRASIL_WALLPAPER_PACKAGE_NAME="brasil-wallpaper_1.0.0_all.deb"' not in wallpaper_build:
    raise SystemExit("O pacote de papel de parede deve ser construído com versão e arquitetura determinísticas.")
for wallpaper_path in (
    "usr/share/desktop-base/brasil-theme/wallpaper/metadata.json",
    "usr/share/desktop-base/brasil-theme/wallpaper/contents/images",
):
    if wallpaper_path not in wallpaper_build:
        raise SystemExit(f"Arquivo do tema BRASIL não integrado ao pacote: {wallpaper_path}")
if 'for wallpaper_svg in "$ROOT"/build/brasil-wallpaper/wallpaper/contents/images/*.svg; do' not in wallpaper_build:
    raise SystemExit("O build deve instalar todas as variantes de proporção e resolução do wallpaper.")
if "test-brasil-wallpaper-package.sh" not in Path("scripts/validate.sh").read_text() or "--auto desktop-plasma5-wallpaper" not in wallpaper_test:
    raise SystemExit("O ciclo de instalação, preferência manual e reversão do wallpaper deve ser testado.")
for release_guard in (
    'NAME="BRASIL Linux"',
    'PRETTY_NAME="BRASIL Linux (based on Debian GNU/Linux 13 Trixie)"',
    "ID=brasil",
    "ID_LIKE=debian",
    "BRASIL_BASE_ID=debian",
    "BRASIL_BASE_VERSION=13",
    "BRASIL_BASE_CODENAME=trixie",
):
    if release_guard not in release_metadata:
        raise SystemExit(f"Metadado de identidade BRASIL ausente: {release_guard}")
if "VERSION_ID=" in release_metadata:
    raise SystemExit("Não invente uma versão BRASIL enquanto a política de versões não estiver definida.")
if 'BRASIL_RELEASE_PACKAGE_NAME="brasil-release_1.0.0_all.deb"' not in build_script:
    raise SystemExit("O pacote brasil-release precisa ser gerado com versão e arquitetura determinísticas.")
if 'config/packages.chroot/$BRASIL_RELEASE_PACKAGE_NAME' not in build_script:
    raise SystemExit("O pacote de identidade BRASIL precisa ser instalado pelo live-build.")
if 'sh "$ROOT/scripts/configure-brasil-live-os-release.sh" "$LIVE_ROOT"' not in build_script:
    raise SystemExit("A identidade BRASIL precisa ser aplicada ao os-release específico da mídia live.")
for diversion_guard in (
    "--package brasil-release --quiet --add --rename",
    "--divert /usr/lib/os-release.debian /usr/lib/os-release",
):
    if diversion_guard not in Path("build/brasil-release/preinst").read_text():
        raise SystemExit(f"Diversion de os-release incompleta: {diversion_guard}")
if "--package brasil-release --quiet --remove --rename" not in Path("build/brasil-release/postrm").read_text():
    raise SystemExit("A remoção do pacote brasil-release deve restaurar a identidade Debian original.")
if 'diversion_owner="$(dpkg-divert --root="$DPKG_ROOT" --listpackage /usr/lib/os-release)"' not in Path("build/brasil-release/preinst").read_text():
    raise SystemExit("O preinst do brasil-release deve detectar diversions já registradas para ser idempotente em upgrades.")
if "brasil-release)" not in Path("build/brasil-release/preinst").read_text():
    raise SystemExit("O preinst do brasil-release deve aceitar a diversion já pertencente ao próprio pacote.")
if 'rm -rf "$OUT/provenance/apt-sources-chroot"' not in build_script:
    raise SystemExit("A proveniência APT anterior precisa ser removida antes de copiar os sources atuais.")

workflow_text = Path(".github/workflows/iso-base.yml").read_text()
if 'mkdir -p "$OUTPUT_DIR/provenance"' not in workflow_text:
    raise SystemExit("O diretório de proveniência precisa existir antes do registro da execução.")
if workflow_text.index('mkdir -p "$OUTPUT_DIR/provenance"') > workflow_text.index('> "$OUTPUT_DIR/provenance/source-revision.txt"'):
    raise SystemExit("O arquivo source-revision não pode ser escrito antes de criar o diretório provenance.")

iso_workflow = Path(".github/workflows/iso-base.yml").read_text()
if '      - "scripts/qemu-screen-check.py"' in iso_workflow:
    raise SystemExit("Mudanças apenas no verificador host QEMU não devem reconstruir a ISO.")
for tls_guard in (
    "update-ca-certificates --fresh",
    "https://cloudfront.debian.net/debian-security/dists/trixie-security/InRelease",
    "-connect cloudfront.debian.net:443",
    "-servername cloudfront.debian.net",
    "-verify_return_error -showcerts",
    "APT::Update::Error-Mode=any",
):
    if tls_guard not in iso_workflow:
        raise SystemExit(f"Proteção/diagnóstico TLS ausente no workflow ISO: {tls_guard}")
if "https://security.debian.org/debian-security/" in iso_workflow or "http://cloudfront.debian.net/debian-security/" in iso_workflow:
    raise SystemExit("O diagnóstico do mirror de segurança deve permanecer no CloudFront HTTPS.")

for workflow_path in (".github/workflows/validate.yml", ".github/workflows/iso-base.yml"):
    workflow_text = Path(workflow_path).read_text()
    for line in workflow_text.splitlines():
        if "uses:" in line and "@" in line and not __import__("re").search(r"@[0-9a-f]{40}$", line.strip()):
            raise SystemExit(f"Action não fixada por SHA completo em {workflow_path}: {line.strip()}")

t495_audit = Path("scripts/blackstar-t495-audit.sh").read_text()
t495_cpu_report = Path("scripts/blackstar-t495-cpufreq-report.py").read_text()
t495_power = Path("scripts/blackstar-t495-power.py").read_text()
t495_power_desktop = Path("build/brasil-t495-power/desktop/blackstar-t495-power.desktop").read_text()
if "blackstar-t495-cpufreq-report.py" not in t495_audit:
    raise SystemExit("Auditoria T495 não chama o diagnóstico CPUFreq somente de leitura.")
for cpu_report_guard in (
    'def render_report(sysfs_root: Path = Path("/sys"))',
    '"devices/system/cpu/cpufreq/boost"',
    '"devices/system/cpu/amd_pstate/status"',
    '"firmware/acpi/platform_profile"',
    '"scaling_max_freq"',
    '"scaling_cur_freq"',
    "not guaranteed to equal the instantaneous hardware clock",
):
    if cpu_report_guard not in t495_cpu_report:
        raise SystemExit(f"Diagnóstico CPUFreq T495 incompleto: {cpu_report_guard}")
for forbidden_cpu_write in (".write_text(", "os.open(", "subprocess.run(", "subprocess.Popen("):
    if forbidden_cpu_write in t495_cpu_report:
        raise SystemExit(f"Diagnóstico CPUFreq deve ser somente leitura: {forbidden_cpu_write}")

for power_guard in (
    'TARGET_PRODUCT = re.compile(r"^20N[JK]"',
    'GPU_VENDOR = "0x1002"',
    'GPU_DEVICE = "0x15d8"',
    'driver != "amdgpu"',
    '["list-actions"]',
    '["configure-action", PPD_ACTION, verb]',
    'Path("/sys")',
):
    if power_guard not in t495_power:
        raise SystemExit(f"Detecção/controle AMDGPU DPM do T495 incompleto: {power_guard}")
for forbidden_write in (".write_text(", "os.open(", "Path('/sys"):
    if forbidden_write in t495_power:
        raise SystemExit(f"O utilitário T495 não deve escrever diretamente no sysfs: {forbidden_write}")
if "Exec=/usr/libexec/brasil-t495-power" not in t495_power_desktop:
    raise SystemExit("Atalho KDE de energia AMDGPU do T495 não está integrado corretamente.")
t495_power_service = Path("build/brasil-t495-power/systemd/brasil-t495-amdgpu-dpm-default.service").read_text()
for service_guard in (
    "Wants=power-profiles-daemon.service",
    "After=power-profiles-daemon.service",
    "ConditionPathExists=!/var/lib/brasil-linux/t495-amdgpu-dpm-default-applied",
    "ExecStart=/usr/libexec/brasil-t495-power --enable-default-if-eligible",
    "WantedBy=multi-user.target",
):
    if service_guard not in t495_power_service:
        raise SystemExit(f"Serviço do padrão de energia T495 incompleto: {service_guard}")
for firstboot_guard in (
    'def enable_default_if_eligible(',
    'marker = state_dir / "t495-amdgpu-dpm-default-applied"',
    'configure_action(True, runner=runner)',
    'result == "unsupported"',
    'result == "already-applied"',
    'live_marker: Path = Path("/run/live/medium")',
    'if live_marker.exists():',
    'return "live-session"',
):
    if firstboot_guard not in t495_power:
        raise SystemExit(f"Aplicação única do padrão Radeon T495 ausente: {firstboot_guard}")
if 'BRASIL_T495_POWER_PACKAGE_NAME="brasil-t495-power_1.0.0_all.deb"' not in build_script:
    raise SystemExit("Pacote Debian de energia AMDGPU do T495 não é construído.")
for t495_package_guard in (
    '"$ROOT/build/brasil-t495-power/control"',
    '"$ROOT/build/brasil-t495-power/postinst"',
    '"$ROOT/build/brasil-t495-power/prerm"',
    '"$ROOT/build/brasil-t495-power/postrm"',
    '"$ROOT/scripts/blackstar-t495-power.py"',
    '"$ROOT/build/brasil-t495-power/systemd/brasil-t495-amdgpu-dpm-default.service"',
    '"$ROOT/build/brasil-t495-power/desktop/blackstar-t495-power.desktop"',
    '"config/packages.chroot/$BRASIL_T495_POWER_PACKAGE_NAME"',
):
    if t495_package_guard not in build_script:
        raise SystemExit(f"Pacote T495 não inclui componente obrigatório: {t495_package_guard}")

for required_guard in (
    "umask 077",
    "set -o noclobber",
    '[[ -L "$REPORT" ]]',
    "blackstar-redact.py",
    'tee "/proc/$BASHPID/fd/$REPORT_FD"',
    'basename "$REPORT"',
    'BLACKSTAR_REDACT_HOSTNAME',
):
    if required_guard not in t495_audit:
        raise SystemExit(f"Proteção de privacidade T495 ausente: {required_guard}")
for unsafe in ('exec > >(tee "$REPORT")', 'touch "$REPORT"', 'REPORT="/tmp/'):
    if unsafe in t495_audit:
        raise SystemExit(f"Escrita insegura de relatório T495 detectada: {unsafe}")
iso_workflow = Path(".github/workflows/iso-base.yml").read_text()
for installer_workflow_guard in (
    "installer_profile:",
    "default: none",
    "options:",
    "- calamares",
    "BLACKSTAR_INSTALLER_PROFILE",
    "build-output-calamares",
    "qemu_diagnostic:",
    "type: boolean",
    "BLACKSTAR_QEMU_DIAGNOSTIC",
    "build-output-qemu-diagnostic",
):
    if installer_workflow_guard not in iso_workflow:
        raise SystemExit(f"Opção de build experimental do Calamares ausente: {installer_workflow_guard}")
if "pull_request:" in iso_workflow:
    raise SystemExit("Build privilegiado da ISO não pode executar em pull_request.")
menu_detection = 'if grep -Eqi \'l?ive system\' "$menu_ocr"; then'
menu_detection_index = iso_workflow.find(menu_detection)
menu_key_index = iso_workflow.find("sendkey ret")
if menu_detection_index < 0 or menu_key_index < menu_detection_index:
    raise SystemExit("Enter só pode ser enviado após confirmação OCR da entrada Live.")
if 'if [[ "$BLACKSTAR_QEMU_DIAGNOSTIC" != "true" || "$mode" != "bios" ]]; then' not in iso_workflow:
    raise SystemExit("A seleção por OCR deve cobrir UEFI e BIOS normal; BIOS diagnóstico mantém timeout ISOLINUX.")
if "BLACKSTAR_QEMU_PLASMA_SESSION_READY" not in iso_workflow:
    raise SystemExit("Readiness QEMU diagnóstico precisa do marcador de sessão Plasma via serial.")
if "visible" not in iso_workflow or "--minimum-visible-ratio 0.01" not in iso_workflow:
    raise SystemExit("A verificação de conteúdo VGA não pode ser relaxada.")
if "The standard production ISO is intentionally uninstrumented" in iso_workflow or "observational only" in iso_workflow:
    raise SystemExit("Nenhum boot QEMU sem marcador pode ser tratado como aprovação observacional.")
if "exit 0" in iso_workflow[iso_workflow.find("INCONCLUSIVE_NO_READINESS_MARKER"):iso_workflow.find("      - name: Upload boot-test logs")]:
    raise SystemExit("Um boot inconclusivo nunca pode terminar com sucesso no gate QEMU.")


vm_job_start = iso_workflow.find("\n  validate-vm:\n")
if vm_job_start < 0:
    raise SystemExit("QEMU validate-vm job is missing.")
vm_job = iso_workflow[vm_job_start:]
boot_policy_start = iso_workflow.find("          failures=0", vm_job_start)
boot_matrix_start = iso_workflow.find('          if [[ "$BLACKSTAR_QEMU_DIAGNOSTIC" == "true" ]]; then', boot_policy_start)
boot_policy_end = iso_workflow.find("      - name: Upload boot-test logs", boot_policy_start)
if min(boot_policy_start, boot_matrix_start, boot_policy_end) < 0:
    raise SystemExit("O bloco de política de boot QEMU está incompleto.")
standard_boot = iso_workflow[boot_policy_start:boot_matrix_start]
diagnostic_boot = iso_workflow[boot_matrix_start:boot_policy_end]
if "boot_test uefi " not in standard_boot or "boot_test bios" in standard_boot or "boot_test uefi-secure" in standard_boot:
    raise SystemExit("O smoke test recorrente deve executar somente um boot UEFI.")
if "boot_test bios" not in diagnostic_boot or "boot_test uefi-secure" not in diagnostic_boot:
    raise SystemExit("BIOS e Secure Boot devem permanecer apenas na matriz manual de diagnóstico.")

checkout_step = vm_job.find("      - name: Checkout QEMU validation source\n")
preflight_step = vm_job.find("      - name: Verify QEMU screen checker is available\n")
reuse_validation_step = vm_job.find("      - name: Validate optional existing ISO run selection\n")
download_step = vm_job.find("      - name: Download ISO artifact from build job\n")
reuse_download_step = vm_job.find("      - name: Download previously built base ISO without rebuilding\n")
if min(checkout_step, preflight_step, reuse_validation_step, download_step, reuse_download_step) < 0 or not checkout_step < preflight_step < reuse_validation_step < download_step < reuse_download_step:
    raise SystemExit("QEMU validation must verify its checkout, validate the optional run ID, then download exactly one ISO artifact.")
if "if: env.REUSE_BASE_ISO_RUN_ID == ''" not in vm_job[download_step:reuse_download_step]:
    raise SystemExit("The normal same-run ISO download must be skipped when reusing an existing artifact.")
reuse_download_block = vm_job[reuse_download_step:]
for reuse_guard in (
    "if: env.REUSE_BASE_ISO_RUN_ID != ''",
    "name: brasil-linux-base-amd64-experimental",
    "repository: ${{ github.repository }}",
    "run-id: ${{ env.REUSE_BASE_ISO_RUN_ID }}",
    "github-token: ${{ secrets.GITHUB_TOKEN }}",
):
    if reuse_guard not in reuse_download_block:
        raise SystemExit(f"Existing ISO artifact reuse is incomplete: {reuse_guard}")
if "REUSE_BASE_ISO_RUN_ID:" not in vm_job or "actions: read" not in iso_workflow:
    raise SystemExit("Existing ISO reuse requires a workflow input and read-only Actions permission.")
if "reuse_base_iso_run_id:" not in iso_workflow or "github.event.inputs.reuse_base_iso_run_id" not in iso_workflow:
    raise SystemExit("Manual recheck input is not wired to the build/validation job conditions.")
if "blackstar-base-iso-${{ github.ref }}-${{ github.event.inputs.reuse_base_iso_run_id || 'build' }}" not in iso_workflow:
    raise SystemExit("Artifact rechecks must not cancel a normal ISO build through the concurrency group.")
checksum_step = vm_job.find("      - name: Verify reused ISO checksum and artifact provenance\n")
if checksum_step < reuse_download_step:
    raise SystemExit("The ISO checksum/provenance must be verified after downloading the artifact.")
checksum_end_step = vm_job.find("      - name: Install only QEMU boot-test dependencies\n", checksum_step)
if checksum_end_step < checksum_step:
    raise SystemExit("The ISO integrity check must precede QEMU dependency installation.")
checksum_block = vm_job[checksum_step:checksum_end_step]
if "if: env.REUSE_BASE_ISO_RUN_ID != ''" not in checksum_block:
    raise SystemExit("ISO checksum/provenance verification must run only when reusing an existing artifact.")
for integrity_guard in (
    "sha256sum --check SHA256SUMS",
    'grep -Fxq "run_id=$REUSE_BASE_ISO_RUN_ID" provenance/source-revision.txt',
    "grep -Fxq 'installer_profile=none' provenance/source-revision.txt",
    "grep -Fxq 'qemu_diagnostic=false' provenance/source-revision.txt",
):
    if integrity_guard not in checksum_block:
        raise SystemExit(f"Existing ISO integrity validation is incomplete: {integrity_guard}")
if "uses: actions/checkout@3d3c42e5aac5ba805825da76410c181273ba90b1" not in vm_job[checkout_step:preflight_step]:
    raise SystemExit("QEMU validation checkout must use the repository-pinned actions/checkout SHA.")
if "persist-credentials: false" not in vm_job[checkout_step:preflight_step]:
    raise SystemExit("QEMU validation checkout must not persist GitHub credentials.")
if "run: test -x scripts/qemu-screen-check.py" not in vm_job[preflight_step:download_step]:
    raise SystemExit("QEMU screen checker must be verified before downloading/build-testing the ISO.")

screen_checker = Path("scripts/qemu-screen-check.py").read_text()
for screen_check_guard in ("P6", "minimum_visible_ratio", "minimum_center_visible_ratio", "center_visible_ratio", "visible_pixels", "visible_ratio"):
    if screen_check_guard not in screen_checker:
        raise SystemExit(f"QEMU visible-screen checker is incomplete: {screen_check_guard}")
for qemu_screen_guard in (
    "timeout-minutes: 25",
    "timeout-minutes: 35",
    "timeout 10s nc -U -w 5",
    "qemu-screen-check.py",
    "PLASMA_SESSION_MARKER_NO_VISIBLE_VGA",
    "PLASMA_SESSION_REACHED_SERIAL_VISIBLE_VGA",
    "for i in $(seq 1 48); do",
    "sendkey shift",
):
    if qemu_screen_guard not in iso_workflow:
        raise SystemExit(f"QEMU visible-screen/timeout guard missing: {qemu_screen_guard}")

for boot_guard in (
    "boot_test uefi ",
    'if [[ "$BLACKSTAR_QEMU_DIAGNOSTIC" == "true" ]]; then',
    "boot_test bios",
    "OVMF_CODE_4M.ms.fd",
    "OVMF_VARS_4M.ms.fd",
    "q35,smm=on,accel=tcg",
    "driver=cfi.pflash01,property=secure,value=on",
    "boot_test uefi-secure",
    "select_default_live_menu",
    "l?ive system",
    "PLASMA_SESSION_REACHED_SERIAL",
    "no Enter was sent",
):
    if boot_guard not in iso_workflow:
        raise SystemExit(f"Teste de inicialização BIOS/UEFI/Secure Boot ausente no workflow ISO: {boot_guard}")
for removed_iso_inspection in ("sbsigntool", "sbverify --list", "unsquashfs", "mtools"):
    if removed_iso_inspection in iso_workflow:
        raise SystemExit(f"Inspeção automatizada da ISO deveria ser manual: {removed_iso_inspection}")

print("Validação estrutural, identidade BRASIL, privacidade, mirrors HTTPS, APT estrito, Actions fixadas, firmware multi-vendor, KDE, auditorias e relator de bugs aprovados.")
PY

bash scripts/tests/test-brasil-release-package.sh
bash scripts/tests/test-brasil-wallpaper-package.sh
bash scripts/tests/test-privacy-redaction.sh
bash scripts/tests/test-t495-audit-privacy.sh
bash scripts/tests/test-t495-dolby-detect.sh
bash scripts/tests/test-bug-report.sh
bash scripts/tests/test-installer-profile.sh
bash scripts/tests/test-system-defaults.sh
bash scripts/tests/test-installer-apt-sources.sh
bash scripts/tests/test-calamares-helper-diversion.sh
bash scripts/tests/test-qemu-diagnostic-readiness.sh
bash scripts/tests/test-firmware-manifest.sh
bash scripts/tests/test-discover-fwupd.sh
bash scripts/tests/test-nvidia-driver-policy.sh
python3 scripts/tests/test-nvidia-gpu-report.py
python3 scripts/tests/test-t495-power.py
python3 scripts/tests/test-t495-cpufreq-report.py
bash scripts/tests/test-t495-power-package.sh
python3 scripts/tests/test-qemu-screen-check.py
bash scripts/blackstar-apply-profile.sh universal
bash scripts/blackstar-apply-profile.sh performance
