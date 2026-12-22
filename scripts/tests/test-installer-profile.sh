#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

fail() {
    echo "ERRO: $*" >&2
    exit 1
}

BASE_PACKAGES=(
    "build/packages/base-live.list.chroot"
    "build/packages/desktop.list.chroot"
    "build/packages/amd.list.chroot"
)
for manifest in "${BASE_PACKAGES[@]}"; do
    if grep -Eq '^[[:space:]]*(calamares|calamares-settings-debian)[[:space:]]*

grep -Fq 'BLACKSTAR_INSTALLER_PROFILE="${BLACKSTAR_INSTALLER_PROFILE:-none}"' scripts/build-base-iso.sh ||
    fail "O perfil padrão do build não é none."
grep -Fq 'WORK="$ROOT/.build-calamares-work"' scripts/build-base-iso.sh ||
    fail "O protótipo não tem workspace isolado."
grep -Fq 'OUT="$ROOT/build-output-calamares"' scripts/build-base-iso.sh ||
    fail "O protótipo não tem diretório de saída isolado."
grep -Fq -- '--debian-installer false' scripts/build-base-iso.sh ||
    fail "A opção Debian Installer foi alterada; a avaliação Calamares deve ser independente."

set +e
invalid_output="$(BLACKSTAR_INSTALLER_PROFILE=invalid bash scripts/build-base-iso.sh 2>&1)"
invalid_status=$?
set -e
if [[ "$invalid_status" -eq 0 ]]; then
    fail "Um perfil desconhecido foi aceito pelo script de build."
fi
grep -Fq 'Perfil de instalador inválido: invalid' <<<"$invalid_output" ||
    fail "O script não rejeitou explicitamente um perfil desconhecido."

echo "Perfil Calamares isolado, opt-in e ausente da ISO padrão: aprovado."
 "$manifest"; then
        fail "Calamares vazou para o manifesto padrão: $manifest"
    fi
done

grep -Eq '^[[:space:]]*calamares[[:space:]]*

grep -Fq 'BLACKSTAR_INSTALLER_PROFILE="${BLACKSTAR_INSTALLER_PROFILE:-none}"' scripts/build-base-iso.sh ||
    fail "O perfil padrão do build não é none."
grep -Fq 'WORK="$ROOT/.build-calamares-work"' scripts/build-base-iso.sh ||
    fail "O protótipo não tem workspace isolado."
grep -Fq 'OUT="$ROOT/build-output-calamares"' scripts/build-base-iso.sh ||
    fail "O protótipo não tem diretório de saída isolado."
grep -Fq -- '--debian-installer false' scripts/build-base-iso.sh ||
    fail "A opção Debian Installer foi alterada; a avaliação Calamares deve ser independente."

set +e
invalid_output="$(BLACKSTAR_INSTALLER_PROFILE=invalid bash scripts/build-base-iso.sh 2>&1)"
invalid_status=$?
set -e
if [[ "$invalid_status" -eq 0 ]]; then
    fail "Um perfil desconhecido foi aceito pelo script de build."
fi
grep -Fq 'Perfil de instalador inválido: invalid' <<<"$invalid_output" ||
    fail "O script não rejeitou explicitamente um perfil desconhecido."

echo "Perfil Calamares isolado, opt-in e ausente da ISO padrão: aprovado."
 build/packages/installer-calamares.list.chroot ||
    fail "Pacote Calamares ausente do perfil opcional."
grep -Eq '^[[:space:]]*calamares-settings-debian[[:space:]]*

grep -Fq 'BLACKSTAR_INSTALLER_PROFILE="${BLACKSTAR_INSTALLER_PROFILE:-none}"' scripts/build-base-iso.sh ||
    fail "O perfil padrão do build não é none."
grep -Fq 'WORK="$ROOT/.build-calamares-work"' scripts/build-base-iso.sh ||
    fail "O protótipo não tem workspace isolado."
grep -Fq 'OUT="$ROOT/build-output-calamares"' scripts/build-base-iso.sh ||
    fail "O protótipo não tem diretório de saída isolado."
grep -Fq -- '--debian-installer false' scripts/build-base-iso.sh ||
    fail "A opção Debian Installer foi alterada; a avaliação Calamares deve ser independente."

set +e
invalid_output="$(BLACKSTAR_INSTALLER_PROFILE=invalid bash scripts/build-base-iso.sh 2>&1)"
invalid_status=$?
set -e
if [[ "$invalid_status" -eq 0 ]]; then
    fail "Um perfil desconhecido foi aceito pelo script de build."
fi
grep -Fq 'Perfil de instalador inválido: invalid' <<<"$invalid_output" ||
    fail "O script não rejeitou explicitamente um perfil desconhecido."

echo "Perfil Calamares isolado, opt-in e ausente da ISO padrão: aprovado."
 build/packages/installer-calamares.list.chroot ||
    fail "Configurações Debian para Calamares ausentes do perfil opcional."

grep -Fq 'BLACKSTAR_INSTALLER_PROFILE="${BLACKSTAR_INSTALLER_PROFILE:-none}"' scripts/build-base-iso.sh ||
    fail "O perfil padrão do build não é none."
grep -Fq 'WORK="$ROOT/.build-calamares-work"' scripts/build-base-iso.sh ||
    fail "O protótipo não tem workspace isolado."
grep -Fq 'OUT="$ROOT/build-output-calamares"' scripts/build-base-iso.sh ||
    fail "O protótipo não tem diretório de saída isolado."
grep -Fq -- '--debian-installer false' scripts/build-base-iso.sh ||
    fail "A opção Debian Installer foi alterada; a avaliação Calamares deve ser independente."

set +e
invalid_output="$(BLACKSTAR_INSTALLER_PROFILE=invalid bash scripts/build-base-iso.sh 2>&1)"
invalid_status=$?
set -e
if [[ "$invalid_status" -eq 0 ]]; then
    fail "Um perfil desconhecido foi aceito pelo script de build."
fi
grep -Fq 'Perfil de instalador inválido: invalid' <<<"$invalid_output" ||
    fail "O script não rejeitou explicitamente um perfil desconhecido."

echo "Perfil Calamares isolado, opt-in e ausente da ISO padrão: aprovado."
