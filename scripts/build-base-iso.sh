#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
WORK="$ROOT/.build-base-work"
OUT="$ROOT/build-output"
cd "$ROOT"

if [[ "$EUID" -ne 0 ]]; then
  echo "Execute com sudo: sudo bash scripts/build-base-iso.sh" >&2
  exit 1
fi
for cmd in lb xorriso debootstrap; do
  command -v "$cmd" >/dev/null || { echo "Dependência ausente: $cmd" >&2; exit 1; }
done

rm -rf "$WORK"
mkdir -p "$WORK" "$OUT"
cd "$WORK"

lb config noauto \
  --mode debian \
  --distribution trixie \
  --architectures amd64 \
  --binary-images iso-hybrid \
  --debian-installer false \
  --archive-areas "main contrib non-free non-free-firmware" \
  --apt-recommends true \
  --security false \
  --iso-application "BLACKSTAR LINUX" \
  --iso-volume "BLACKSTAR_LINUX_BASE" \
  --bootappend-live "boot=live components quiet"

mkdir -p config/package-lists
cp "$ROOT/build/packages/base-live.list.chroot" config/package-lists/blackstar-base.list.chroot

echo "Building Debian Trixie amd64 live image..."
lb build 2>&1 | tee "$OUT/build-base.log"

iso="$(find "$WORK" -maxdepth 1 -type f -name '*.iso' -print -quit)"
if [[ -z "$iso" ]]; then
  echo "Build terminou sem arquivo ISO." >&2
  exit 1
fi
install -m 0644 "$iso" "$OUT/blackstar-linux-base-amd64-experimental.iso"
(cd "$OUT" && sha256sum blackstar-linux-base-amd64-experimental.iso > SHA256SUMS)
ls -lh "$OUT/blackstar-linux-base-amd64-experimental.iso" "$OUT/SHA256SUMS"
