#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

if [[ "${EUID}" -ne 0 ]]; then
  echo "Execute com sudo: sudo ./scripts/build-iso.sh" >&2
  exit 1
fi
command -v lb >/dev/null || { echo "live-build não encontrado" >&2; exit 1; }
command -v xorriso >/dev/null || { echo "xorriso não encontrado" >&2; exit 1; }

rm -rf .build-work build-output
mkdir -p .build-work build-output
cd .build-work

lb config \
  --mode debian \
  --distribution trixie \
  --architectures amd64 \
  --binary-images iso-hybrid \
  --debian-installer false \
  --archive-areas "main contrib non-free non-free-firmware" \
  --apt-recommends true \
  --iso-application "BLACKSTAR LINUX" \
  --iso-volume "BLACKSTAR_LINUX" \
  --bootappend-live "boot=live components quiet"

mkdir -p config/package-lists
cp "$ROOT"/build/packages/*.list.chroot config/package-lists/
lb build

iso="$(find . -maxdepth 1 -type f -name '*.iso' -print -quit)"
if [[ -z "$iso" ]]; then
  echo "Build terminou sem ISO encontrada." >&2
  exit 1
fi
cp "$iso" "$ROOT/build-output/blackstar-linux-amd64-experimental.iso"
sha256sum "$ROOT/build-output/blackstar-linux-amd64-experimental.iso" > "$ROOT/build-output/SHA256SUMS"
echo "ISO e checksum disponíveis em build-output/"
