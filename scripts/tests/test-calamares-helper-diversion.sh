#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "\${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

fail() {
    echo "ERRO: $*" >&2
    exit 1
}

for command_name in dpkg dpkg-deb dpkg-divert install; do
    command -v "$command_name" >/dev/null ||
        fail "Dependência ausente para testar dpkg-divert: $command_name"
done

TEST_ROOT="$(mktemp -d)"
trap 'rm -rf "$TEST_ROOT"' EXIT
DPKG_ROOT="$TEST_ROOT/dpkg-root"

HELPER="/usr/share/calamares/helpers/calamares-sources-final"
DIVERTED="\${HELPER}.debian"
PACKAGE_NAME="blackstar-calamares-diversion-test"
BLACKSTAR_HELPER="$TEST_ROOT/blackstar-calamares-sources-final"
REMOVE_LOG="$TEST_ROOT/diversion-remove.log"

create_test_package() {
    local version="$1"
    local helper_content="$2"
    local package_dir="$TEST_ROOT/package-\${version}"
    local package_file="$TEST_ROOT/\${PACKAGE_NAME}_\${version}_all.deb"

    mkdir -p "$package_dir/DEBIAN" "$package_dir$(dirname "$HELPER")"
    cat >"$package_dir/DEBIAN/control" <<EOF
Package: \${PACKAGE_NAME}
Version: \${version}
Architecture: all
Maintainer: BLACKSTAR Linux tests <tests@example.invalid>
Description: Temporary package for the BLACKSTAR dpkg-divert test
EOF
    printf '%s\n' "$helper_content" >"$package_dir$HELPER"
    dpkg-deb --build "$package_dir" "$package_file" >/dev/null
    printf '%s\n' "$package_file"
}

assert_file_content() {
    local path="$1"
    local expected="$2"
    local description="$3"

    [[ -f "$path" ]] || fail "$description: arquivo ausente ($path)."
    grep -Fqx "$expected" "$path" ||
        fail "$description: conteúdo inesperado em $path."
}

PACKAGE_V1="$(create_test_package "1.0" "Debian helper version 1")"
PACKAGE_V2="$(create_test_package "2.0" "Debian helper version 2")"

echo "Instalando pacote sintético inicial em uma raiz dpkg temporária..."
dpkg --root="$DPKG_ROOT" \
    --force-not-root \
    --force-script-chrootless \
    --unpack "$PACKAGE_V1" >/dev/null
assert_file_content "$DPKG_ROOT$HELPER" "Debian helper version 1" \
    "Helper Debian inicial"

echo "Aplicando a diversion local idêntica à usada pelo build BLACKSTAR..."
dpkg-divert --root="$DPKG_ROOT" \
    --local --add --rename \
    --divert "$DIVERTED" "$HELPER" >/dev/null
assert_file_content "$DPKG_ROOT$DIVERTED" "Debian helper version 1" \
    "Helper Debian desviado"

DIVERSION_LIST="$(dpkg-divert --root="$DPKG_ROOT" --list "$HELPER")"
grep -Fq "local diversion of $HELPER to $DIVERTED" <<<"$DIVERSION_LIST" ||
    fail "O registro da diversion local não foi encontrado."

printf '%s\n' "BLACKSTAR helper active" >"$BLACKSTAR_HELPER"
install -D -m 0755 "$BLACKSTAR_HELPER" "$DPKG_ROOT$HELPER"
assert_file_content "$DPKG_ROOT$HELPER" "BLACKSTAR helper active" \
    "Helper BLACKSTAR ativo"

echo "Atualizando o pacote sintético enquanto a diversion permanece registrada..."
dpkg --root="$DPKG_ROOT" \
    --force-not-root \
    --force-script-chrootless \
    --unpack "$PACKAGE_V2" >/dev/null

assert_file_content "$DPKG_ROOT$HELPER" "BLACKSTAR helper active" \
    "Helper BLACKSTAR após atualização Debian"
assert_file_content "$DPKG_ROOT$DIVERTED" "Debian helper version 2" \
    "Helper Debian atualizado no caminho desviado"

echo "Verificando que remover a diversion não sobrescreve o helper BLACKSTAR..."
if dpkg-divert --root="$DPKG_ROOT" \
    --local --remove --rename \
    --divert "$DIVERTED" "$HELPER" >"$REMOVE_LOG" 2>&1; then
    fail "A remoção da diversion deveria recusar a sobrescrita do helper BLACKSTAR."
fi
assert_file_content "$DPKG_ROOT$HELPER" "BLACKSTAR helper active" \
    "Helper BLACKSTAR após tentativa de remoção"
assert_file_content "$DPKG_ROOT$DIVERTED" "Debian helper version 2" \
    "Helper Debian após tentativa de remoção"

DIVERSION_LIST="$(dpkg-divert --root="$DPKG_ROOT" --list "$HELPER")"
grep -Fq "local diversion of $HELPER to $DIVERTED" <<<"$DIVERSION_LIST" ||
    fail "A diversion deveria permanecer registrada após a remoção recusada."

echo "Restaurando o helper Debian em uma sequência explícita e sem sobrescrita..."
mv "$DPKG_ROOT$HELPER" "$TEST_ROOT/blackstar-helper-backup"
dpkg-divert --root="$DPKG_ROOT" \
    --local --remove --rename \
    --divert "$DIVERTED" "$HELPER" >/dev/null
assert_file_content "$DPKG_ROOT$HELPER" "Debian helper version 2" \
    "Helper Debian restaurado"
assert_file_content "$TEST_ROOT/blackstar-helper-backup" "BLACKSTAR helper active" \
    "Backup do helper BLACKSTAR"

DIVERSION_LIST="$(dpkg-divert --root="$DPKG_ROOT" --list "$HELPER")"
[[ -z "$DIVERSION_LIST" ]] ||
    fail "A diversion permaneceu registrada após a remoção controlada."

echo "Teste dpkg-divert Calamares: atualização preserva o override; remoção insegura é recusada; restauração controlada aprovada."
