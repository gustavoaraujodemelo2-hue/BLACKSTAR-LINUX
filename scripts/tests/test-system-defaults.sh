#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

fail() {
    echo "ERRO: $*" >&2
    exit 1
}

grep -Fxq "systemd-timesyncd" build/packages/base-live.list.chroot ||
    fail "systemd-timesyncd ausente do manifesto base."

grep -Fq 'LIVE_BOOT_APPEND="boot=live components"' scripts/build-base-iso.sh ||
    fail "Linha de boot padrão não está mínima."
grep -Fq 'if [[ "$QEMU_DIAGNOSTIC" == "true" ]]; then' scripts/build-base-iso.sh ||
    fail "A adição das consoles não está condicionada ao modo diagnóstico."
grep -Fq 'LIVE_BOOT_APPEND+=" console=ttyS0,115200 console=tty0"' scripts/build-base-iso.sh ||
    fail "A variante diagnóstica não preserva VGA e serial."
grep -Fq 'QEMU_DIAGNOSTIC="${BLACKSTAR_QEMU_DIAGNOSTIC:-false}"' scripts/build-base-iso.sh ||
    fail "O modo de diagnóstico QEMU não está desabilitado por padrão."
grep -Fq 'bash "$ROOT/scripts/configure-qemu-diagnostic-bootloader.sh"' scripts/build-base-iso.sh ||
    fail "O timeout do ISOLINUX não está integrado à variante diagnóstica."

set +e
invalid_diagnostic_output="$(BLACKSTAR_QEMU_DIAGNOSTIC=invalid bash scripts/build-base-iso.sh 2>&1)"
invalid_diagnostic_status=$?
set -e
if [[ "$invalid_diagnostic_status" -eq 0 ]]; then
    fail "Um valor inválido para o modo diagnóstico QEMU foi aceito."
fi
grep -Fq 'Valor inválido para BLACKSTAR_QEMU_DIAGNOSTIC: invalid' <<<"$invalid_diagnostic_output" ||
    fail "O build não rejeitou explicitamente o valor diagnóstico inválido."

for debug_parameter in "earlycon=" "systemd.show_status=1" "loglevel=7"; do
    if grep -Fq "$debug_parameter" scripts/build-base-iso.sh; then
        fail "Parâmetro não autorizado no boot padrão: $debug_parameter"
    fi
done

grep -Fq '[[ "${ID:-}" == debian || " ${ID_LIKE:-} " == *" debian "* ]]' scripts/blackstar-test.sh ||
    fail "O teste de hardware não reconhece corretamente distribuições derivadas de Debian."
grep -Fq 'Base Debian: %s (%s)' scripts/blackstar-test.sh ||
    fail "O teste de hardware não exibe a versão Debian da identidade BRASIL."

grep -Fq 'chroot "$LIVE_ROOT" /usr/bin/systemctl --root=/ enable systemd-timesyncd.service' scripts/build-base-iso.sh ||
    fail "O build não usa o systemctl do snapshot em modo offline."
grep -Fq 'LIVE_SYSTEMCTL="$LIVE_ROOT/usr/bin/systemctl"' scripts/build-base-iso.sh ||
    fail "O build não verifica o systemctl incluído no snapshot final."

command -v systemctl >/dev/null 2>&1 ||
    fail "systemctl é necessário para validar a habilitação offline do serviço."

TEST_ROOT="$(mktemp -d)"
trap 'rm -rf "$TEST_ROOT"' EXIT

BOOTLOADER_SOURCE="$TEST_ROOT/isolinux-default"
BOOTLOADER_DEST="$TEST_ROOT/config/bootloaders/isolinux"
mkdir -p "$BOOTLOADER_SOURCE"
cat >"$BOOTLOADER_SOURCE/isolinux.cfg" <<'EOF'
include menu.cfg
default vesamenu.c32
prompt 0
timeout 0
EOF
printf 'menu fixture\n' >"$BOOTLOADER_SOURCE/menu.cfg"

bash scripts/configure-qemu-diagnostic-bootloader.sh "$BOOTLOADER_SOURCE" "$BOOTLOADER_DEST" 50
grep -Fxq "timeout 50" "$BOOTLOADER_DEST/isolinux.cfg" ||
    fail "O timeout ISOLINUX padrão não foi substituído por cinco segundos."
TIMEOUT_COUNT="$(grep -Eic '^[[:space:]]*timeout[[:space:]]+[0-9]+$' "$BOOTLOADER_DEST/isolinux.cfg" || true)"
[[ "$TIMEOUT_COUNT" == "1" ]] ||
    fail "A configuração ISOLINUX deve conter exatamente uma diretiva timeout."
grep -Fxq "include menu.cfg" "$BOOTLOADER_DEST/isolinux.cfg" ||
    fail "A configuração padrão ISOLINUX perdeu o include do menu."
[[ -f "$BOOTLOADER_DEST/menu.cfg" ]] ||
    fail "Os arquivos padrão do bootloader não foram copiados."

NO_TIMEOUT_SOURCE="$TEST_ROOT/isolinux-no-timeout"
NO_TIMEOUT_DEST="$TEST_ROOT/config-no-timeout/isolinux"
mkdir -p "$NO_TIMEOUT_SOURCE"
cat >"$NO_TIMEOUT_SOURCE/isolinux.cfg" <<'EOF'
default vesamenu.c32
prompt 0
EOF
bash scripts/configure-qemu-diagnostic-bootloader.sh "$NO_TIMEOUT_SOURCE" "$NO_TIMEOUT_DEST" 30
grep -Fxq "timeout 30" "$NO_TIMEOUT_DEST/isolinux.cfg" ||
    fail "A diretiva timeout não foi criada quando estava ausente."

DUPLICATE_TIMEOUT_SOURCE="$TEST_ROOT/isolinux-duplicate-timeout"
DUPLICATE_TIMEOUT_DEST="$TEST_ROOT/config-duplicate-timeout/isolinux"
mkdir -p "$DUPLICATE_TIMEOUT_SOURCE"
cat >"$DUPLICATE_TIMEOUT_SOURCE/isolinux.cfg" <<'EOF'
timeout 0
timeout 10
EOF
if bash scripts/configure-qemu-diagnostic-bootloader.sh "$DUPLICATE_TIMEOUT_SOURCE" "$DUPLICATE_TIMEOUT_DEST" 50 >/dev/null 2>&1; then
    fail "Configuração ISOLINUX ambígua com timeout duplicado foi aceita."
fi

if bash scripts/configure-qemu-diagnostic-bootloader.sh "$NO_TIMEOUT_SOURCE" "$TEST_ROOT/invalid-timeout" 0 >/dev/null 2>&1; then
    fail "Um timeout ISOLINUX inválido foi aceito."
fi

mkdir -p "$TEST_ROOT/usr/lib/systemd/system"
cat >"$TEST_ROOT/usr/lib/systemd/system/sysinit.target" <<'EOF'
[Unit]
Description=Multi-User System
EOF

cat >"$TEST_ROOT/usr/lib/systemd/system/systemd-timesyncd.service" <<'EOF'
[Unit]
Description=Network Time Synchronization

[Service]
ExecStart=/usr/lib/systemd/systemd-timesyncd

[Install]
WantedBy=sysinit.target
EOF

systemctl --root="$TEST_ROOT" enable systemd-timesyncd.service >/dev/null

WANTS_LINK="$TEST_ROOT/etc/systemd/system/sysinit.target.wants/systemd-timesyncd.service"
[[ -L "$WANTS_LINK" ]] || fail "systemd-timesyncd não foi habilitado em sysinit.target."
[[ "$(readlink "$WANTS_LINK")" == "/usr/lib/systemd/system/systemd-timesyncd.service" ]] ||
    fail "Link de inicialização do serviço aponta para destino inesperado."
systemctl --root="$TEST_ROOT" is-enabled systemd-timesyncd.service >/dev/null ||
    fail "systemd-timesyncd não foi reconhecido como habilitado."

echo "Teste de boot mínimo, timeout BIOS de diagnóstico e habilitação NTP aprovado."
