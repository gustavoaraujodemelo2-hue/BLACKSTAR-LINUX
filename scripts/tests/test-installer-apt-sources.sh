#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

fail() {
    echo "ERRO: $*" >&2
    exit 1
}

HELPER="build/installer/calamares-sources-final"
[[ -s "$HELPER" ]] || fail "Helper final APT do Calamares ausente."
sh -n "$HELPER"

TEST_ROOT="$(mktemp -d)"
trap 'rm -rf "$TEST_ROOT"' EXIT
FAKE_BIN="$TEST_ROOT/fake-bin"
mkdir -p "$FAKE_BIN"

cat >"$FAKE_BIN/mount" <<'EOF'
#!/bin/sh
printf '%s\n' "${CALAMARES_TEST_MOUNT_OUTPUT:-}"
EOF
chmod 0755 "$FAKE_BIN/mount"

new_target() {
    local target="$TEST_ROOT/$1/calamares-root"
    mkdir -p "$target/proc" "$target/usr/share/keyrings" "$target/etc/apt/sources.list.d"
    printf 'test-keyring\n' >"$target/usr/share/keyrings/debian-archive-keyring.gpg"
    printf 'deb http://deb.debian.org/debian trixie main\n' >"$target/etc/apt/sources.list"
    printf 'deb http://deb.debian.org/debian trixie main\n' >"$target/etc/apt/sources.list.d/old-debian.list"
    cat >"$target/etc/apt/sources.list.d/inherited-debian.sources" <<'EOF'
Types: deb
URIs: https://deb.debian.org/debian/
Suites: trixie
Components: main
EOF
    printf '%s\n' "$target"
}

mount_output() {
    printf 'proc on %s/proc type proc (rw,relatime)\n' "$1"
}

run_helper() {
    local target="$1"
    CALAMARES_TEST_MOUNT_OUTPUT="$(mount_output "$target")" \
    PATH="$FAKE_BIN:$PATH" sh "$HELPER"
}

assert_original_sources_preserved() {
    local target="$1"
    [[ -s "$target/etc/apt/sources.list" ]] ||
        fail "O sources.list original foi removido após uma falha."
    [[ -s "$target/etc/apt/sources.list.d/old-debian.list" ]] ||
        fail "A fonte .list original foi removida após uma falha."
    [[ -s "$target/etc/apt/sources.list.d/inherited-debian.sources" ]] ||
        fail "A fonte Deb822 original foi removida após uma falha."
    [[ ! -e "$target/etc/apt/sources.list.d/debian.sources" ]] ||
        fail "Uma fonte final incompleta foi deixada após uma falha."
    local temporary_source
    for temporary_source in "$target/etc/apt/sources.list.d"/.debian.sources.*; do
        [[ ! -e "$temporary_source" ]] ||
            fail "Um arquivo temporário APT permaneceu após uma falha."
    done
}

# Caminho de sucesso: normaliza as fontes para um único arquivo Deb822.
TARGET="$(new_target success)"
run_helper "$TARGET"

APT_DIR="$TARGET/etc/apt"
SOURCES_DIR="$APT_DIR/sources.list.d"
[[ ! -e "$APT_DIR/sources.list" ]] ||
    fail "O sources.list legado permaneceu ativo."
[[ -s "$SOURCES_DIR/debian.sources" ]] ||
    fail "O arquivo Deb822 canônico não foi criado."

shopt -s nullglob
active_sources=("$SOURCES_DIR"/*.list "$SOURCES_DIR"/*.sources)
[[ "${#active_sources[@]}" -eq 1 ]] ||
    fail "Esperava uma fonte APT ativa, encontrei ${#active_sources[@]}."
[[ "${active_sources[0]}" == "$SOURCES_DIR/debian.sources" ]] ||
    fail "A fonte ativa não é debian.sources."

for expected in \
    "Types: deb deb-src" \
    "URIs: https://deb.debian.org/debian/" \
    "Suites: trixie trixie-updates" \
    "URIs: https://cloudfront.debian.net/debian-security/" \
    "Suites: trixie-security" \
    "Signed-By: /usr/share/keyrings/debian-archive-keyring.gpg"; do
    grep -Fqx "$expected" "$SOURCES_DIR/debian.sources" ||
        fail "Fonte Deb822 esperada ausente: $expected"
done

if grep -Fq "trixie-backports" "$SOURCES_DIR/debian.sources"; then
    fail "Backports não devem ser habilitados automaticamente."
fi

# Chaveiro ausente: falhar sem modificar as fontes existentes.
TARGET="$(new_target missing-keyring)"
rm -f "$TARGET/usr/share/keyrings/debian-archive-keyring.gpg"
if run_helper "$TARGET" >/dev/null 2>&1; then
    fail "O helper aceitou um chaveiro Debian ausente."
fi
assert_original_sources_preserved "$TARGET"

# Montagem não reconhecida: falhar sem tocar no sistema de destino.
TARGET="$(new_target invalid-mount)"
if CALAMARES_TEST_MOUNT_OUTPUT="tmpfs on /run type tmpfs (rw)" \
    PATH="$FAKE_BIN:$PATH" sh "$HELPER" >/dev/null 2>&1; then
    fail "O helper aceitou um alvo Calamares não identificado."
fi
assert_original_sources_preserved "$TARGET"

# Falha na criação do temporário: preservar as fontes antigas.
TARGET="$(new_target mktemp-failure)"
cat >"$FAKE_BIN/mktemp" <<'EOF'
#!/bin/sh
exit 1
EOF
chmod 0755 "$FAKE_BIN/mktemp"
if run_helper "$TARGET" >/dev/null 2>&1; then
    fail "O helper ignorou a falha ao criar o arquivo temporário."
fi
assert_original_sources_preserved "$TARGET"
rm -f "$FAKE_BIN/mktemp"

# Falha durante a gravação: remover o temporário parcial e preservar as fontes.
TARGET="$(new_target write-failure)"
cat >"$FAKE_BIN/cat" <<'EOF'
#!/bin/sh
/bin/cat
exit 1
EOF
chmod 0755 "$FAKE_BIN/cat"
if run_helper "$TARGET" >/dev/null 2>&1; then
    fail "O helper ignorou a falha durante a gravação das fontes."
fi
assert_original_sources_preserved "$TARGET"
rm -f "$FAKE_BIN/cat"

# Falha na substituição atômica: preservar as fontes antigas e limpar o temporário.
TARGET="$(new_target rename-failure)"
cat >"$FAKE_BIN/mv" <<'EOF'
#!/bin/sh
exit 1
EOF
chmod 0755 "$FAKE_BIN/mv"
if run_helper "$TARGET" >/dev/null 2>&1; then
    fail "O helper ignorou a falha na substituição atômica."
fi
assert_original_sources_preserved "$TARGET"
rm -f "$FAKE_BIN/mv"

echo "Testes APT Deb822: sucesso, pré-condições, gravação e substituição aprovados."
