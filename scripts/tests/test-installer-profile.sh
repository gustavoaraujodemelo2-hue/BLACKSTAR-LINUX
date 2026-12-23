#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

fail() {
    echo "ERRO: $*" >&2
    exit 1
}

base_manifests=(
    "build/packages/base-live.list.chroot"
    "build/packages/desktop.list.chroot"
    "build/packages/amd.list.chroot"
)
for manifest in "${base_manifests[@]}"; do
    if grep -Eq '^[[:space:]]*(calamares|calamares-settings-debian|x11-xserver-utils)[[:space:]]*$' "$manifest"; then
        fail "Dependência do instalador vazou para a ISO padrão: $manifest"
    fi
done

installer_manifest="build/packages/installer-calamares.list.chroot"
for package in calamares calamares-settings-debian x11-xserver-utils; do
    if ! grep -Eq "^[[:space:]]*${package}[[:space:]]*$" "$installer_manifest"; then
        fail "Pacote obrigatório ausente do perfil Calamares: $package"
    fi
done

build_script="scripts/build-base-iso.sh"
grep -Fq 'INSTALLER_PROFILE="${BLACKSTAR_INSTALLER_PROFILE:-none}"' "$build_script" ||
    fail "O perfil padrão do build não é none."
grep -Fq 'WORK="$ROOT/.build-calamares-work"' "$build_script" ||
    fail "O protótipo não tem workspace isolado."
grep -Fq 'OUT="$ROOT/build-output-calamares"' "$build_script" ||
    fail "O protótipo não tem diretório de saída isolado."
grep -Fq 'WORK="$ROOT/.build-qemu-diagnostic-work"' "$build_script" ||
    fail "A ISO diagnóstica QEMU não tem workspace exclusivo."
grep -Fq 'OUT="$ROOT/build-output-qemu-diagnostic"' "$build_script" ||
    fail "A ISO diagnóstica QEMU não tem diretório de saída exclusivo."
grep -Fq 'WORK="$ROOT/.build-calamares-qemu-diagnostic-work"' "$build_script" ||
    fail "A variante Calamares diagnóstica não tem workspace exclusivo."
grep -Fq 'OUT="$ROOT/build-output-calamares-qemu-diagnostic"' "$build_script" ||
    fail "A variante Calamares diagnóstica não tem diretório de saída exclusivo."
grep -Fq -- '--debian-installer false' "$build_script" ||
    fail "A opção Debian Installer foi alterada."
grep -Fq 'installer_profile=%s' "$build_script" ||
    fail "A proveniência não registra o perfil de instalador."

set +e
invalid_output="$(BLACKSTAR_INSTALLER_PROFILE=invalid bash "$build_script" 2>&1)"
invalid_status=$?
set -e
if [[ "$invalid_status" -eq 0 ]]; then
    fail "Um perfil desconhecido foi aceito pelo script de build."
fi
if ! grep -Fq 'Perfil de instalador inválido: invalid' <<<"$invalid_output"; then
    fail "O script não rejeitou explicitamente um perfil inválido."
fi

launcher="build/includes.chroot/usr/share/applications/calamares-install-debian.desktop"
for launcher_guard in \
    "Exec=calamares-install-debian" \
    "TryExec=calamares-install-debian" \
    "Icon=install-debian"; do
    if ! grep -Fq "$launcher_guard" "$launcher"; then
        fail "Integração gráfica do Calamares incompleta: $launcher_guard"
    fi
done

echo "Perfil Calamares isolado, opt-in e ausente da ISO padrão: aprovado."
