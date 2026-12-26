#!/bin/sh
set -eu

ROOT=${1:-}
if [ -z "$ROOT" ] || [ ! -d "$ROOT" ]; then
    echo "Uso: $0 <raiz-do-sistema-live>" >&2
    exit 2
fi

VENDOR_OS_RELEASE="$ROOT/usr/lib/os-release"
LIVE_OS_RELEASE="$ROOT/etc/os-release"

if [ ! -s "$VENDOR_OS_RELEASE" ]; then
    echo "ERRO: /usr/lib/os-release ausente no sistema live." >&2
    exit 1
fi
if [ ! -f "$LIVE_OS_RELEASE" ] || [ -L "$LIVE_OS_RELEASE" ]; then
    echo "ERRO: live-build não gerou o os-release específico da mídia live." >&2
    exit 1
fi

for expected in \
    'NAME="BRASIL Linux"' \
    'ID=brasil' \
    'ID_LIKE=debian' \
    'BRASIL_BASE_ID=debian' \
    'BRASIL_BASE_VERSION=13' \
    'BRASIL_BASE_CODENAME=trixie'; do
    if ! grep -Fqx "$expected" "$VENDOR_OS_RELEASE"; then
        echo "ERRO: metadado de identidade ausente em /usr/lib/os-release: $expected" >&2
        exit 1
    fi
done

IMAGE_ID="$(sed -n 's/^IMAGE_ID=//p' "$LIVE_OS_RELEASE")"
BUILD_ID="$(sed -n 's/^BUILD_ID=//p' "$LIVE_OS_RELEASE")"
if [ "$IMAGE_ID" != "live" ]; then
    echo "ERRO: IMAGE_ID inesperado na mídia live: $IMAGE_ID" >&2
    exit 1
fi
case "$BUILD_ID" in
    '' | *[!A-Za-z0-9._+-]*)
        echo "ERRO: BUILD_ID ausente ou inválido na mídia live." >&2
        exit 1
        ;;
esac

# Debian live-build creates a regular /etc/os-release for the read-only live
# image. Keep its image markers, but take the distribution identity from the
# BRASIL vendor file so the live session identifies itself correctly.
TMP_OS_RELEASE="$(mktemp "$ROOT/etc/.os-release.XXXXXX")"
cleanup() {
    rm -f "$TMP_OS_RELEASE"
}
trap cleanup EXIT HUP INT TERM

cat "$VENDOR_OS_RELEASE" >"$TMP_OS_RELEASE"
printf 'IMAGE_ID=%s\nBUILD_ID=%s\n' "$IMAGE_ID" "$BUILD_ID" >>"$TMP_OS_RELEASE"
chmod 0644 "$TMP_OS_RELEASE"
mv -f "$TMP_OS_RELEASE" "$LIVE_OS_RELEASE"
trap - EXIT HUP INT TERM

grep -Fqx 'NAME="BRASIL Linux"' "$LIVE_OS_RELEASE"
grep -Fqx 'ID=brasil' "$LIVE_OS_RELEASE"
grep -Fqx 'IMAGE_ID=live' "$LIVE_OS_RELEASE"
grep -Fqx "BUILD_ID=$BUILD_ID" "$LIVE_OS_RELEASE"

echo "Identidade BRASIL aplicada ao os-release da mídia live; IMAGE_ID e BUILD_ID preservados."
