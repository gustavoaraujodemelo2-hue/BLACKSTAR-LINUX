#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$ROOT/.build-base-work"
OUT="$ROOT/build-output"

if [[ "$EUID" -ne 0 ]]; then
    echo "Execute como root: sudo bash scripts/build-base-iso.sh" >&2
    exit 1
fi

for cmd in lb xorriso debootstrap unsquashfs sha256sum chroot dpkg-query; do
    command -v "$cmd" >/dev/null || {
        echo "Dependência ausente: $cmd" >&2
        exit 1
    }
done

rm -rf "$WORK"
mkdir -p "$WORK" "$OUT" "$OUT/provenance"
rm -f "$OUT/blackstar-linux-base-amd64-experimental.iso" "$OUT/SHA256SUMS"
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
    --apt-options "--yes -o APT::Update::Error-Mode=any -o Acquire::Retries=5 -o Acquire::https::Timeout=30 -o Acquire::https::CAInfo=/etc/ssl/certs/ca-certificates.crt" \
    --apt-source-archives true \
    --security true \
    --mirror-chroot-security "https://cloudfront.debian.net/debian-security/" \
    --mirror-binary-security "https://cloudfront.debian.net/debian-security/" \
    --checksums sha256 \
    --firmware-chroot true \
    --iso-application "BLACKSTAR LINUX" \
    --iso-volume "BLACKSTAR_LINUX" \
    --bootappend-live "boot=live components console=tty0 console=ttyS0,115200n8 earlycon=uart,io,0x3f8,115200n8 systemd.show_status=1 loglevel=7"

mkdir -p config/package-lists
cp "$ROOT/build/packages/base-live.list.chroot" config/package-lists/blackstar-base.list.chroot
cp "$ROOT/build/packages/desktop.list.chroot" config/package-lists/blackstar-desktop.list.chroot
cp "$ROOT/build/packages/amd.list.chroot" config/package-lists/blackstar-amd.list.chroot

mkdir -p config/includes.chroot/usr/local/bin config/includes.chroot/usr/share/applications
install -m 0755 "$ROOT/scripts/blackstar-test.sh" config/includes.chroot/usr/local/bin/blackstar-test
install -m 0755 "$ROOT/scripts/blackstar-hw-audit.sh" config/includes.chroot/usr/local/bin/blackstar-hw-audit
install -m 0644 "$ROOT/scripts/blackstar-redact.py" config/includes.chroot/usr/local/bin/blackstar-redact.py
install -m 0755 "$ROOT/scripts/blackstar-mr9a-audit.sh" config/includes.chroot/usr/local/bin/blackstar-mr9a-audit
install -m 0644 "$ROOT/build/includes.chroot/usr/share/applications/blackstar-mr9a-audit.desktop" config/includes.chroot/usr/share/applications/blackstar-mr9a-audit.desktop
install -m 0644 "$ROOT/build/includes.chroot/usr/share/applications/blackstar-test.desktop" config/includes.chroot/usr/share/applications/blackstar-test.desktop

echo "Validando configuração persistida do live-build..."
grep -Eq '^LB_SECURITY="true"$' config/chroot || {
    echo "ERRO: LB_SECURITY não está habilitado em config/chroot." >&2
    exit 1
}
grep -Eq '^LB_APT_SECURE="true"$' config/common || {
    echo "ERRO: verificação de assinaturas APT não está habilitada." >&2
    exit 1
}
grep -Fq 'LB_MIRROR_CHROOT_SECURITY="https://cloudfront.debian.net/debian-security/"' config/bootstrap || {
    echo "ERRO: mirror de segurança do chroot não corresponde ao Debian Trixie." >&2
    exit 1
}
grep -Fq 'LB_MIRROR_BINARY_SECURITY="https://cloudfront.debian.net/debian-security/"' config/bootstrap || {
    echo "ERRO: mirror de segurança da imagem final não corresponde ao Debian Trixie." >&2
    exit 1
}

lb config --dump >"$OUT/live-build-config.txt"

echo "Executando o bootstrap Debian Trixie..."
lb bootstrap

CA_BUNDLE="/etc/ssl/certs/ca-certificates.crt"
if [[ ! -s "$CA_BUNDLE" ]]; then
    echo "ERRO: o bundle CA atualizado não está disponível no ambiente Debian externo." >&2
    exit 1
fi

echo "Preparando o bundle CA antes do primeiro APT interno do live-build..."
for bootstrap_root in "$WORK/chroot" "$WORK/cache/bootstrap"; do
    if [[ -d "$bootstrap_root" ]]; then
        install -D -m 0644 "$CA_BUNDLE" "$bootstrap_root/etc/ssl/certs/ca-certificates.crt"
        cmp -s "$CA_BUNDLE" "$bootstrap_root/etc/ssl/certs/ca-certificates.crt" || {
            echo "ERRO: o bundle CA não foi copiado corretamente para $bootstrap_root." >&2
            exit 1
        }
        echo "Bundle CA instalado e conferido em $bootstrap_root."
    fi
done

if [[ ! -s "$WORK/chroot/etc/ssl/certs/ca-certificates.crt" ]]; then
    echo "ERRO: bundle CA ausente do chroot que será configurado." >&2
    exit 1
fi
if [[ -d "$WORK/cache/bootstrap" ]] && [[ ! -s "$WORK/cache/bootstrap/etc/ssl/certs/ca-certificates.crt" ]]; then
    echo "ERRO: bundle CA ausente do cache bootstrap que pode ser reutilizado na fase binary." >&2
    exit 1
fi

echo "Construindo o sistema live com as etapas oficiais do live-build..."
lb chroot
lb installer
lb binary
lb source

echo "Verificando fontes APT no sistema construído..."
CHROOT_APT="$WORK/chroot/etc/apt"
if [[ ! -d "$CHROOT_APT" ]] || ! grep -RqsE 'trixie-security' "$CHROOT_APT" || ! grep -RqsF 'cloudfront.debian.net/debian-security' "$CHROOT_APT"; then
    echo "ERRO: suite trixie-security ou hostname CloudFront Debian não foi encontrado nas fontes APT do chroot." >&2
    find "$CHROOT_APT" -maxdepth 3 -type f -print 2>/dev/null || true
    exit 1
fi

FILESYSTEM="$WORK/binary/live/filesystem.squashfs"
if [[ ! -f "$FILESYSTEM" ]]; then
    echo "ERRO: filesystem.squashfs não foi encontrado." >&2
    exit 1
fi

APT_CHECK="$WORK/apt-source-check"
mkdir -p "$APT_CHECK"
unsquashfs -no-progress -d "$APT_CHECK" "$FILESYSTEM" etc/apt
if [[ ! -d "$APT_CHECK/etc/apt" ]] || ! grep -RqsE 'trixie-security' "$APT_CHECK/etc/apt" || ! grep -RqsF 'cloudfront.debian.net/debian-security' "$APT_CHECK/etc/apt"; then
    echo "ERRO: suite trixie-security ou hostname CloudFront Debian não está presente nas fontes APT da imagem live final." >&2
    find "$APT_CHECK/etc/apt" -maxdepth 3 -type f -print 2>/dev/null || true
    exit 1
fi

echo "Registrando proveniência e inventário exato de pacotes..."
{
    printf 'build_utc='
    date -u +'%Y-%m-%dT%H:%M:%SZ'
    printf 'architecture='
    dpkg --print-architecture
    printf 'distribution='
    chroot "$WORK/chroot" /usr/bin/dpkg-query -W -f='${Version}\n' base-files 2>/dev/null | head -n 1 | sed 's/^/base-files_version=/'
    printf 'live_build='
    lb --version | head -n 1
    printf 'debootstrap='
    debootstrap --version 2>&1 | head -n 1
    printf 'xorriso='
    xorriso -version 2>&1 | head -n 1
} >"$OUT/provenance/build-environment.txt"
chroot "$WORK/chroot" /usr/bin/dpkg-query -W -f='${binary:Package}\t${Version}\t${Architecture}\n' | LC_ALL=C sort >"$OUT/provenance/package-manifest.tsv"
cp -a "$CHROOT_APT" "$OUT/provenance/apt-sources-chroot"
cp -a "$APT_CHECK/etc/apt" "$OUT/provenance/apt-sources-live"
test -s "$OUT/provenance/package-manifest.tsv"
test -s "$OUT/provenance/build-environment.txt"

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
