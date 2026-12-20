#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$ROOT/.build-base-work"
OUT="$ROOT/build-output"

if [[ "$EUID" -ne 0 ]]; then
    echo "Execute como root: sudo bash scripts/build-base-iso.sh" >&2
    exit 1
fi

for cmd in lb xorriso debootstrap unsquashfs sha256sum python3; do
    command -v "$cmd" >/dev/null || {
        echo "Dependência ausente: $cmd" >&2
        exit 1
    }
done

rm -rf "$WORK"
mkdir -p "$WORK" "$OUT"
rm -f "$OUT/blackstar-linux-base-amd64-experimental.iso" "$OUT/SHA256SUMS"
rm -rf "$OUT/license-inventory"
: >"$OUT/build-base.log"
exec > >(tee -a "$OUT/build-base.log") 2>&1

cd "$WORK"

echo "Configurando live-build para Debian Trixie amd64..."
lb config noauto --ignore-system-defaults \
    --mode debian \
    --distribution trixie \
    --architectures amd64 \
    --binary-images iso-hybrid \
    --debian-installer false \
    --archive-areas "main contrib non-free non-free-firmware" \
    --apt-recommends true \
    --apt-secure true \
    --apt-source-archives true \
    --security true \
    --mirror-chroot-security "https://deb.debian.org/debian-security/" \
    --mirror-binary-security "https://deb.debian.org/debian-security/" \
    --checksums sha256 \
    --firmware-chroot true \
    --iso-application "BLACKSTAR LINUX" \
    --iso-volume "BLACKSTAR_LINUX" \
    --bootappend-live "boot=live components console=tty0 console=ttyS0,115200n8 earlycon=uart,io,0x3f8,115200n8 systemd.show_status=1 loglevel=7"

mkdir -p config/package-lists
cp "$ROOT/build/packages/base-live.list.chroot" config/package-lists/blackstar-base.list.chroot
cp "$ROOT/build/packages/desktop.list.chroot" config/package-lists/blackstar-desktop.list.chroot

mkdir -p config/includes.chroot/usr/local/bin config/includes.chroot/usr/share/applications
install -m 0755 "$ROOT/scripts/blackstar-test.sh" config/includes.chroot/usr/local/bin/blackstar-test
install -m 0644 "$ROOT/build/includes.chroot/usr/share/applications/blackstar-test.desktop" config/includes.chroot/usr/share/applications/blackstar-test.desktop
install -m 0755 "$ROOT/scripts/blackstar-mr9a-audit.sh" config/includes.chroot/usr/local/bin/blackstar-mr9a-audit
install -m 0644 "$ROOT/build/includes.chroot/usr/share/applications/blackstar-mr9a-audit.desktop" config/includes.chroot/usr/share/applications/blackstar-mr9a-audit.desktop

echo "Validando configuração persistida do live-build..."
grep -Eq '^LB_SECURITY="true"$' config/chroot || {
    echo "ERRO: LB_SECURITY não está habilitado em config/chroot." >&2
    exit 1
}
grep -Eq '^LB_APT_SECURE="true"$' config/common || {
    echo "ERRO: verificação de assinaturas APT não está habilitada." >&2
    exit 1
}
grep -Fq 'LB_MIRROR_CHROOT_SECURITY="https://deb.debian.org/debian-security/"' config/bootstrap || {
    echo "ERRO: mirror de segurança do chroot não corresponde ao Debian Trixie." >&2
    exit 1
}
grep -Fq 'LB_MIRROR_BINARY_SECURITY="https://deb.debian.org/debian-security/"' config/bootstrap || {
    echo "ERRO: mirror de segurança da imagem final não corresponde ao Debian Trixie." >&2
    exit 1
}

lb config --dump >"$OUT/live-build-config.txt"

echo "Construindo ISO live com KDE Plasma..."
lb build

echo "Verificando fontes APT no sistema construído..."
CHROOT_APT="$WORK/chroot/etc/apt"
if [[ ! -d "$CHROOT_APT" ]]; then
    echo "ERRO: diretório APT do chroot ausente." >&2
    exit 1
fi
python3 "$ROOT/scripts/check-apt-security.py" "$WORK/chroot"

FILESYSTEM="$WORK/binary/live/filesystem.squashfs"
if [[ ! -f "$FILESYSTEM" ]]; then
    echo "ERRO: filesystem.squashfs não foi encontrado." >&2
    exit 1
fi

APT_CHECK="$WORK/apt-source-check"
mkdir -p "$APT_CHECK"
unsquashfs -no-progress -d "$APT_CHECK" "$FILESYSTEM" etc/apt usr/share/keyrings/debian-archive-keyring.gpg
python3 "$ROOT/scripts/check-apt-security.py" "$APT_CHECK"

echo "Gerando inventário de pacotes instalados e arquivos copyright..."
LICENSE_ROOT="$WORK/license-inventory-root"
mkdir -p "$LICENSE_ROOT"
unsquashfs -no-progress -d "$LICENSE_ROOT" "$FILESYSTEM" var/lib/dpkg/status usr/share/doc usr/sbin/NetworkManager usr/bin/lsblk usr/bin/findmnt usr/sbin/blkid usr/bin/udevadm usr/lib/systemd/systemd-udevd usr/lib/systemd/system etc/fstab
python3 "$ROOT/scripts/check-live-system.py" --root "$LICENSE_ROOT"
python3 "$ROOT/scripts/generate-license-inventory.py" "$LICENSE_ROOT" --output-dir "$OUT/license-inventory"

iso="$(find "$WORK" -maxdepth 1 -type f -name '*.iso' -print -quit)"
if [[ -z "$iso" ]]; then
    echo "ERRO: build terminou sem arquivo ISO." >&2
    exit 1
fi

install -m 0644 "$iso" "$OUT/blackstar-linux-base-amd64-experimental.iso"
(
    cd "$OUT"
    sha256sum blackstar-linux-base-amd64-experimental.iso >SHA256SUMS
)

echo "Build e verificações de repositório concluídos."
ls -lh "$OUT/blackstar-linux-base-amd64-experimental.iso" "$OUT/SHA256SUMS"
cat "$OUT/SHA256SUMS"
