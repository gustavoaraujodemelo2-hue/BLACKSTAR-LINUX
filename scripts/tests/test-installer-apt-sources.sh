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
TARGET="$TEST_ROOT/calamares-root"
FAKE_BIN="$TEST_ROOT/fake-bin"
APT_DIR="$TARGET/etc/apt"
SOURCES_DIR="$APT_DIR/sources.list.d"

mkdir -p "$TARGET/proc" "$TARGET/usr/share/keyrings" "$SOURCES_DIR" "$FAKE_BIN"
printf 'test-keyring\n' >"$TARGET/usr/share/keyrings/debian-archive-keyring.gpg"
printf 'deb http://deb.debian.org/debian trixie main\n' >"$APT_DIR/sources.list"
printf 'deb http://deb.debian.org/debian trixie main\n' >"$SOURCES_DIR/old-debian.list"
cat >"$SOURCES_DIR/inherited-debian.sources" <<'EOF'
Types: deb
URIs: https://deb.debian.org/debian/
Suites: trixie
Components: main
EOF

cat >"$FAKE_BIN/mount" <<'EOF'
#!/bin/sh
printf 'proc on %s/proc type proc (rw,relatime)\n' "$CALAMARES_TEST_TARGET"
EOF
chmod 0755 "$FAKE_BIN/mount"

CALAMARES_TEST_TARGET="$TARGET" PATH="$FAKE_BIN:$PATH" sh "$HELPER"

[[ ! -e "$APT_DIR/sources.list" ]] ||
    fail "O sources.list legado permaneceu ativo."
[[ -s "$SOURCES_DIR/debian.sources" ]] ||
    fail "O arquivo Deb822 canônico não foi criado."

shopt -s nullglob
active_sources=("$SOURCES_DIR"/*.list "$SOURCES_DIR"/*.sources)
[[ "${#active_sources[@]}" -eq 1 ]] ||
    fail "Esperava exatamente um arquivo APT ativo, encontrei ${#active_sources[@]}."
[[ "${active_sources[0]}" == "$SOURCES_DIR/debian.sources" ]] ||
    fail "O único arquivo APT ativo não é debian.sources."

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

echo "Teste de fontes APT Deb822 pós-Calamares aprovado."
