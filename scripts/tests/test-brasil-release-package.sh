#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

for command in dpkg dpkg-deb dpkg-divert; do
    command -v "$command" >/dev/null || {
        echo "Dependência ausente para testar o pacote BRASIL: $command" >&2
        exit 1
    }
done

PACKAGE="$TMP/brasil-release_1.0.0_all.deb"
PACKAGE_ROOT="$TMP/package"
mkdir -p "$PACKAGE_ROOT/DEBIAN" "$PACKAGE_ROOT/usr/lib"
install -m 0644 "$ROOT/build/brasil-release/control" "$PACKAGE_ROOT/DEBIAN/control"
install -m 0755 "$ROOT/build/brasil-release/preinst" "$PACKAGE_ROOT/DEBIAN/preinst"
install -m 0755 "$ROOT/build/brasil-release/postrm" "$PACKAGE_ROOT/DEBIAN/postrm"
install -m 0644 "$ROOT/build/brasil-release/os-release" "$PACKAGE_ROOT/usr/lib/os-release"
dpkg-deb --build --root-owner-group "$PACKAGE_ROOT" "$PACKAGE" >/dev/null

TEST_ROOT="$TMP/root"
mkdir -p "$TEST_ROOT/usr/lib" "$TEST_ROOT/etc" "$TEST_ROOT/var/lib/dpkg"
cat >"$TEST_ROOT/usr/lib/os-release" <<'EOF'
NAME="Debian GNU/Linux"
PRETTY_NAME="Debian GNU/Linux 13 (trixie)"
ID=debian
VERSION_ID="13"
VERSION_CODENAME=trixie
EOF
ln -s ../usr/lib/os-release "$TEST_ROOT/etc/os-release"

DPKG_ROOT="$TEST_ROOT" dpkg --force-not-root --log="$TMP/dpkg.log" --root="$TEST_ROOT" --force-script-chrootless --force-depends \
    --admindir="$TEST_ROOT/var/lib/dpkg" --instdir="$TEST_ROOT" \
    --install "$PACKAGE" >"$TMP/install.log" 2>&1 || {
    cat "$TMP/install.log" >&2
    exit 1
}

[[ -L "$TEST_ROOT/etc/os-release" ]]
[[ "$(readlink "$TEST_ROOT/etc/os-release")" == "../usr/lib/os-release" ]]
grep -Fqx 'NAME="BRASIL Linux"' "$TEST_ROOT/usr/lib/os-release"
grep -Fqx 'ID=brasil' "$TEST_ROOT/usr/lib/os-release"
grep -Fqx 'ID_LIKE=debian' "$TEST_ROOT/usr/lib/os-release"
grep -Fqx 'BRASIL_BASE_VERSION=13' "$TEST_ROOT/usr/lib/os-release"
dpkg-divert --root="$TEST_ROOT" --list /usr/lib/os-release | grep -Fq \
    'diversion of /usr/lib/os-release to /usr/lib/os-release.debian by brasil-release'

# Exercise preinst's upgrade path. The diversion already belongs to this
# package, so the script must not try to rename the active BRASIL file again.
DPKG_ROOT="$TEST_ROOT" sh "$ROOT/build/brasil-release/preinst" upgrade 1.0.0
grep -Fq 'BRASIL Linux' "$TEST_ROOT/usr/lib/os-release"
[[ -s "$TEST_ROOT/usr/lib/os-release.debian" ]]

# Simulate a base-files update while the BRASIL-owned diversion is active.
cat >"$TEST_ROOT/usr/lib/os-release.debian" <<'EOF'
NAME="Debian GNU/Linux"
PRETTY_NAME="Debian GNU/Linux 13.9 (trixie)"
ID=debian
VERSION_ID="13"
VERSION_CODENAME=trixie
EOF
grep -Fq 'Debian GNU/Linux 13.9' "$TEST_ROOT/usr/lib/os-release.debian"
grep -Fq 'BRASIL Linux' "$TEST_ROOT/usr/lib/os-release"

DPKG_ROOT="$TEST_ROOT" dpkg --force-not-root --log="$TMP/dpkg.log" --root="$TEST_ROOT" --force-script-chrootless --force-depends \
    --admindir="$TEST_ROOT/var/lib/dpkg" --instdir="$TEST_ROOT" \
    --remove brasil-release >"$TMP/remove.log" 2>&1 || {
    cat "$TMP/remove.log" >&2
    exit 1
}

[[ -L "$TEST_ROOT/etc/os-release" ]]
[[ "$(readlink "$TEST_ROOT/etc/os-release")" == "../usr/lib/os-release" ]]
grep -Fq 'Debian GNU/Linux 13.9' "$TEST_ROOT/usr/lib/os-release"
if dpkg-divert --root="$TEST_ROOT" --list /usr/lib/os-release | grep -q .; then
    echo "A diversion de /usr/lib/os-release não foi removida." >&2
    exit 1
fi

echo "Ciclo de instalação, atualização e remoção do pacote brasil-release aprovado."
