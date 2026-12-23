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

grep -Fq 'chroot "$LIVE_ROOT" /usr/bin/systemctl --root=/ enable systemd-timesyncd.service' scripts/build-base-iso.sh ||
    fail "O build não usa o systemctl do snapshot em modo offline."
grep -Fq 'LIVE_SYSTEMCTL="$LIVE_ROOT/usr/bin/systemctl"' scripts/build-base-iso.sh ||
    fail "O build não verifica o systemctl incluído no snapshot final."

command -v systemctl >/dev/null 2>&1 ||
    fail "systemctl é necessário para validar a habilitação offline do serviço."

TEST_ROOT="$(mktemp -d)"
trap 'rm -rf "$TEST_ROOT"' EXIT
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

echo "Teste de padrões de boot mínimo e habilitação NTP aprovado."
