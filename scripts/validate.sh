#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

for script in scripts/*.sh scripts/tests/*.sh; do
    bash -n "$script"
done
python3 -m py_compile scripts/blackstar-redact.py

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
    "scripts/blackstar-test.sh",
    "scripts/blackstar-redact.py",
    "scripts/tests/test-privacy-redaction.sh",
    "scripts/blackstar-t495-audit.sh",
    "scripts/blackstar-t495-dolby-detect.sh",
    "scripts/tests/test-t495-audit-privacy.sh",
    "scripts/tests/test-t495-dolby-detect.sh",
    "scripts/tests/test-profiles.sh",
    "docs/THINKPAD-T495-COMPATIBILITY.md",
    "docs/THINKPAD-T495-DOLBY-AUDIO.md",
    "scripts/blackstar-mr9a-audit.sh",
    "docs/MR9A-PRO.md",
    "build/includes.chroot/usr/share/applications/blackstar-mr9a-audit.desktop",
    "build/includes.chroot/usr/share/applications/blackstar-test.desktop",
    "build/includes.chroot/etc/skel/Desktop/blackstar-welcome.desktop",
    "build/includes.chroot/etc/live/config.conf.d/blackstar.conf",
    "build/includes.chroot/etc/sddm.conf.d/10-blackstar-live-autologin.conf",
    "build/packages/base-live.list.chroot",
    "build/packages/desktop.list.chroot",
    "build/packages/amd.list.chroot",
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
expected_desktop = {"task-kde-desktop", "sddm", "plasma-workspace", "plasma-desktop", "plasma-discover", "plasma-welcome"}
missing_desktop = expected_desktop - desktop
if missing_desktop:
    raise SystemExit("Pacotes KDE ausentes: " + ", ".join(sorted(missing_desktop)))

expected_locale = {
    "firefox-esr-l10n-pt-br",
    "libreoffice-l10n-pt-br",
    "libreoffice-help-pt-br",
    "hunspell-pt-br",
    "hyphen-pt-br",
    "mythes-pt-br",
    "libreoffice-lightproof-pt-br",
}
missing_locale = expected_locale - desktop
if missing_locale:
    raise SystemExit("Pacotes de português brasileiro ausentes: " + ", ".join(sorted(missing_locale)))

expected_apps = {
    "firefox-esr",
    "libreoffice-writer",
    "libreoffice-calc",
    "libreoffice-impress",
    "dolphin",
    "okular",
    "ark",
    "gwenview",
    "kde-spectacle",
    "vlc",
}
missing_apps = expected_apps - desktop
if missing_apps:
    raise SystemExit("Aplicativos comuns ausentes: " + ", ".join(sorted(missing_apps)))

base = packages("build/packages/base-live.list.chroot")
expected_hardware = {
    "intel-microcode", "amd64-microcode", "firmware-iwlwifi", "firmware-realtek",
    "user-setup", "locales", "keyboard-configuration", "console-setup",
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
if 'install -m 0644 "$ROOT/scripts/blackstar-redact.py" config/includes.chroot/usr/local/bin/blackstar-redact.py' not in build_script:
    raise SystemExit("Redator de privacidade não está integrado ao filesystem da ISO.")
if 'install -m 0755 "$ROOT/scripts/blackstar-mr9a-audit.sh" config/includes.chroot/usr/local/bin/blackstar-mr9a-audit' not in build_script:
    raise SystemExit("Auditoria MR9A não está integrada ao filesystem da ISO.")
if 'install -m 0755 "$ROOT/scripts/blackstar-hw-audit.sh" config/includes.chroot/usr/local/bin/blackstar-hw-audit' not in build_script:
    raise SystemExit("Auditoria geral de hardware não está integrada ao filesystem da ISO.")
if 'install -m 0755 "$ROOT/scripts/blackstar-apply-profile.sh" config/includes.chroot/usr/local/bin/blackstar-apply-profile' not in build_script:
    raise SystemExit("Comando de perfis não está integrado ao filesystem da ISO.")
if 'install -m 0755 "$ROOT/build/includes.chroot/etc/skel/Desktop/blackstar-welcome.desktop" config/includes.chroot/etc/skel/Desktop/blackstar-welcome.desktop' not in build_script:
    raise SystemExit("Atalho de boas-vindas não é instalado no perfil do usuário live.")
if 'install -m 0644 "$ROOT/build/includes.chroot/etc/sddm.conf.d/10-blackstar-live-autologin.conf" config/includes.chroot/etc/sddm.conf.d/10-blackstar-live-autologin.conf' not in build_script:
    raise SystemExit("Configuração de autologin do SDDM não está integrada à ISO.")
sddm_autologin = Path("build/includes.chroot/etc/sddm.conf.d/10-blackstar-live-autologin.conf").read_text()
for setting in ("[Autologin]", "User=blackstar", "Session=plasma.desktop", "Relogin=false"):
    if setting not in sddm_autologin:
        raise SystemExit(f"Configuração SDDM de primeiro boot ausente: {setting}")
live_config_path = Path("build/includes.chroot/etc/live/config.conf.d/blackstar.conf")
live_config = live_config_path.read_text()
for setting in ("LIVE_USERNAME=blackstar", "LIVE_LOCALES=pt_BR.UTF-8", "LIVE_KEYBOARD_MODEL=pc105", "LIVE_KEYBOARD_LAYOUTS=br", "LIVE_KEYBOARD_VARIANTS=abnt2"):
    if setting not in live_config:
        raise SystemExit(f"Configuração live-config ausente: {setting}")
if 'install -m 0644 "$ROOT/build/includes.chroot/etc/live/config.conf.d/blackstar.conf" config/includes.chroot/etc/live/config.conf.d/blackstar.conf' not in build_script:
    raise SystemExit("Defaults BLACKSTAR do live-config não estão integrados ao filesystem da ISO.")
expected_bootappend = '--bootappend-live "boot=live components console=tty0 console=ttyS0,115200n8"'
if expected_bootappend not in build_script:
    raise SystemExit("A linha padrão do GRUB deve conter apenas boot=live, components e os consoles local/serial.")
for removed_option in ("username=blackstar", "locales=pt_BR.UTF-8", "keyboard-layouts=br", "keyboard-variants=abnt2", "keyboard-model=pc105", "earlycon=", "systemd.show_status=1", "loglevel=7"):
    if removed_option in build_script:
        raise SystemExit(f"Parâmetro removido ainda está na linha de boot: {removed_option}")
blackstar_welcome = Path("build/includes.chroot/etc/skel/Desktop/blackstar-welcome.desktop").read_text()
if "Exec=plasma-welcome" not in blackstar_welcome or "BLACKSTAR - INICIAR AQUI" not in blackstar_welcome:
    raise SystemExit("Atalho BLACKSTAR de boas-vindas inválido.")
workflow = Path(".github/workflows/iso-base.yml").read_text()
vm_step_marker = "      - name: Boot-test BIOS, UEFI and Secure Boot in QEMU\n"
if vm_step_marker not in workflow:
    raise SystemExit("Etapa QEMU não encontrada no workflow ISO.")
vm_run_start = workflow.index("        run: |\n", workflow.index(vm_step_marker)) + len("        run: |\n")
vm_next_step = workflow.find("\n      - name: ", vm_run_start)
if vm_next_step < 0:
    raise SystemExit("Não foi possível delimitar o script Bash da etapa QEMU.")
vm_script_lines = []
for line in workflow[vm_run_start:vm_next_step].splitlines():
    if line.startswith("          "):
        vm_script_lines.append(line[10:])
    elif line.strip():
        raise SystemExit("Indentação inesperada no script Bash embutido do QEMU.")
vm_syntax = subprocess.run(
    ["bash", "-n"],
    input="\n".join(vm_script_lines) + "\n",
    text=True,
    capture_output=True,
    check=False,
)
if vm_syntax.returncode:
    raise SystemExit("Sintaxe Bash inválida no workflow QEMU: " + vm_syntax.stderr)
if "grep -qi 'BLACKSTAR'" not in workflow or "grep -qi 'INICIAR'" not in workflow:
    raise SystemExit("O teste QEMU precisa detectar o atalho BLACKSTAR no desktop, não apenas a tela de login.")
if "Finished .*live-config" not in workflow or "Started .*sddm" not in workflow:
    raise SystemExit("O teste QEMU precisa aguardar live-config e SDDM antes de capturar o desktop.")
if "timeout 5s nc -U -q 1" not in workflow:
    raise SystemExit("As chamadas ao monitor QEMU precisam ter limite para não bloquear as capturas.")
if "-vga std" not in workflow or "-m 4096" not in workflow:
    raise SystemExit("O teste gráfico QEMU deve usar VGA padrão e memória suficiente.")
if (
    '      qemu_smp:' not in workflow
    or 'default: "1"' not in workflow
    or 'options: ["1", "4"]' not in workflow
    or 'QEMU_SMP: ${{ github.ref == \'refs/heads/main\' && \'4\' || inputs.qemu_smp || \'1\' }}' not in workflow
    or 'local qemu_smp="${QEMU_SMP:-4}"' not in workflow
    or '-cpu "$cpu_model" -m 4096 -smp "$qemu_smp"' not in workflow
):
    raise SystemExit("O teste QEMU precisa permitir diagnóstico com 1 vCPU em branches e impor 4 vCPUs em main.")
if "python3-pil" not in workflow or "Captured display:" not in workflow:
    raise SystemExit("O teste gráfico QEMU precisa converter e caracterizar as capturas de tela.")
if "seq 1 18" not in workflow or "tesseract" not in workflow or "--psm 6" not in workflow or "--psm 11" not in workflow:
    raise SystemExit("O teste gráfico QEMU precisa aguardar o desktop e analisar capturas em mais de um modo OCR.")
if 'grep -qi \'BLACKSTAR\' "$capture_ocr"' not in workflow or 'grep -qi \'INICIAR\' "$capture_ocr"' not in workflow:
    raise SystemExit("A aprovação gráfica precisa encontrar BLACKSTAR e INICIAR na mesma captura.")
for stable_guard in (
    "local stable_welcome_frames=0",
    "stable_welcome_frames=0",
    "stable_welcome_frames=$((stable_welcome_frames + 1))",
    '[[ "$stable_welcome_frames" -ge 3 ]]',
    "Gerenciador de falhas.*plasmashell",
    "plasmashell fechou de forma inesperada",
    "llvmpipe.*segfault|segfault.*llvmpipe",
):
    if stable_guard not in workflow:
        raise SystemExit(f"Validação gráfica estável incompleta: {stable_guard}")
if "info status\\n" not in workflow or "monitor transcript" not in workflow:
    raise SystemExit("O teste gráfico QEMU precisa preservar o estado e a resposta do monitor.")
if "timeout-minutes: 45" not in workflow:
    raise SystemExit("A etapa QEMU precisa de tempo suficiente para os três modos de boot.")
if 'local cpu_model="${QEMU_CPU_MODEL:-max}"' not in workflow or 'local qemu_smp="${QEMU_SMP:-4}"' not in workflow:
    raise SystemExit("O QEMU precisa permitir selecionar explicitamente CPU e quantidade de vCPUs para diagnósticos.")
if "max,-avx2" in workflow or "bios-no-avx2" in workflow:
    raise SystemExit("O diagnóstico AVX2 antigo, que gerava traps inválidos em Qt, não deve voltar.")
if "llvmpipe.*segfault|segfault.*llvmpipe" not in workflow or "plasmashell fechou de forma inesperada" not in workflow:
    raise SystemExit("O workflow precisa identificar falha de llvmpipe e crash do plasmashell nos logs.")
if "Remove reconstructed filesystem from the evidence bundle" not in workflow:
    raise SystemExit("O artefato de diagnóstico deve excluir a cópia expandida do SquashFS.")
for diagnostic_guard in (
    "boot_failures=0",
    "graphics_passes=0",
    "graphics_inconclusive=0",
    "graphics_failures=0",
    "return 2",
    "return 3",
    "QEMU recorded a llvmpipe/Qt/QML rendering-process fault",
    "$GITHUB_STEP_SUMMARY",
):
    if diagnostic_guard not in workflow:
        raise SystemExit(f"Separação entre boot e diagnóstico gráfico QEMU ausente: {diagnostic_guard}")
if 'if [[ "$boot_failures" -gt 0 || "$graphics_failures" -gt 0 ]]' not in workflow:
    raise SystemExit("Falha gráfica inconclusiva do QEMU não pode ser tratada como aprovação ou falha de boot.")
if "failures=$((failures + 1))" in workflow:
    raise SystemExit("Os contadores do workflow QEMU precisam separar boot de diagnóstico gráfico.")
if "scripts/blackstar-mr9a-audit.sh" not in workflow or "usr/local/bin/blackstar-mr9a-audit" not in workflow:
    raise SystemExit("Workflow da ISO não acompanha/verifica a auditoria MR9A.")
if "usr/local/bin/blackstar-hw-audit" not in workflow:
    raise SystemExit("Workflow da ISO não verifica a auditoria geral de hardware.")
if "scripts/blackstar-apply-profile.sh" not in workflow or "usr/local/bin/blackstar-apply-profile" not in workflow:
    raise SystemExit("Workflow da ISO não acompanha/verifica o comando de perfis.")
if "plasma-discover" not in workflow or "usr/bin/plasma-discover" not in workflow or "org.kde.discover.desktop" not in workflow:
    raise SystemExit("Workflow da ISO não verifica a loja gráfica KDE Discover.")

mr9a_launcher = Path("build/includes.chroot/usr/share/applications/blackstar-mr9a-audit.desktop").read_text()
if "Exec=konsole -e sudo /usr/local/bin/blackstar-mr9a-audit" not in mr9a_launcher:
    raise SystemExit("Launcher KDE da auditoria MR9A inválido.")
if "blackstar-mr9a-audit.desktop" not in build_script:
    raise SystemExit("Launcher KDE da auditoria MR9A não está integrado à ISO.")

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

iso_workflow = Path(".github/workflows/iso-base.yml").read_text()
iso_workflow_lines = iso_workflow.splitlines()
for index, line in enumerate(iso_workflow_lines[:-1]):
    if line.rstrip().endswith("\\") and iso_workflow_lines[index + 1].lstrip().startswith("#"):
        raise SystemExit(
            "Comentário dentro de comando Bash com continuação por barra invertida "
            f"em .github/workflows/iso-base.yml:{index + 1}; mova o comentário para antes do comando."
        )
if '-no-reboot -d guest_errors -D "$debug_log" "$@" &' not in iso_workflow:
    raise SystemExit("O processo QEMU precisa ser iniciado em segundo plano para permitir monitoramento e timeout.")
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
for required_guard in (
    "umask 077",
    "set -o noclobber",
    '[[ -L "$REPORT" ]]',
    "blackstar-redact.py",
    'tee "/proc/$BASHPID/fd/$REPORT_FD"',
    'basename "$REPORT"',
):
    if required_guard not in t495_audit:
        raise SystemExit(f"Proteção de privacidade T495 ausente: {required_guard}")
for unsafe in ('exec > >(tee "$REPORT")', 'touch "$REPORT"', 'REPORT="/tmp/'):
    if unsafe in t495_audit:
        raise SystemExit(f"Escrita insegura de relatório T495 detectada: {unsafe}")
iso_workflow = Path(".github/workflows/iso-base.yml").read_text()
if "pull_request:" in iso_workflow:
    raise SystemExit("Build privilegiado da ISO não pode executar em pull_request.")
build_guard = "  build:" + chr(10) + "    if: github.ref == 'refs/heads/main'"
if build_guard not in iso_workflow:
    raise SystemExit("Build privilegiado da ISO deve executar somente na branch main.")
if "if: github.ref == 'refs/heads/main' ||" in iso_workflow or "refs/heads/fix/" in iso_workflow:
    raise SystemExit("Despacho manual não pode liberar o build privilegiado da ISO em branches.")
for safe_vm_guard in (
    "source_run_id",
    "run-id: ${{ inputs.source_run_id || github.run_id }}",
    "github.ref != 'refs/heads/main'",
    "-vga std",
):
    if safe_vm_guard not in iso_workflow:
        raise SystemExit(f"Validação não privilegiada da ISO ausente: {safe_vm_guard}")
for unsafe_vm_setting in ("-vga virtio", "max,-avx2"):
    if unsafe_vm_setting in iso_workflow:
        raise SystemExit(f"Configuração de teste QEMU não suportada permanece: {unsafe_vm_setting}")

for secure_boot_guard in (
    "sbsigntool",
    "mtools",
    "El Torito img path",
    "sbverify --list",
    "OVMF_CODE_4M.ms.fd",
    "OVMF_VARS_4M.ms.fd",
    "q35,smm=on,accel=tcg",
    "driver=cfi.pflash01,property=secure,value=on",
    "run_mode uefi-secure",
):
    if secure_boot_guard not in iso_workflow:
        raise SystemExit(f"Validação UEFI Secure Boot ausente no workflow ISO: {secure_boot_guard}")

print("Validação estrutural, privacidade, mirrors HTTPS, APT estrito, Actions fixadas, firmware AMD/rede, KDE e auditorias T495 aprovadas.")
PY

bash scripts/tests/test-privacy-redaction.sh
bash scripts/tests/test-t495-audit-privacy.sh
bash scripts/tests/test-t495-dolby-detect.sh
bash scripts/tests/test-profiles.sh
bash scripts/blackstar-apply-profile.sh universal
bash scripts/blackstar-apply-profile.sh performance
