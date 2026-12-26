#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
cd "$ROOT"

DOC="docs/NVIDIA-GRAPHICS-DRIVERS.md"
[[ -s "$DOC" ]] || {
    echo "Política NVIDIA ausente." >&2
    exit 1
}

for required in \
    "Nouveau" \
    "firmware-nvidia-graphics" \
    "Kepler" \
    "470" \
    "Maxwell" \
    "Pascal" \
    "Volta" \
    "580" \
    "Turing" \
    "Blackwell" \
    "nvidia-open" \
    "Secure Boot" \
    "DKMS" \
    "repositório APT oficial da NVIDIA"; do
    if ! grep -Fq -- "$required" "$DOC"; then
        echo "Política NVIDIA incompleta: falta '$required'." >&2
        exit 1
    fi
done

if ! grep -Fxq 'firmware-nvidia-graphics' build/packages/base-live.list.chroot; then
    echo "Firmware NVIDIA redistribuível para Nouveau ausente do manifesto base." >&2
    exit 1
fi

for manifest in \
    build/packages/base-live.list.chroot \
    build/packages/desktop.list.chroot \
    build/packages/amd.list.chroot; do
    if awk '
        /^[[:space:]]*#/ || NF == 0 { next }
        tolower($1) ~ /^(nvidia-driver($|-)|nvidia-open$|cuda-drivers$|nvidia-kernel-dkms$|nvidia-dkms($|-)|nvidia-driver-local-repo($|-))/ {
            print FILENAME ":" FNR ": " $0
            found = 1
        }
        END { exit !found }
    ' "$manifest"; then
        echo "Driver proprietário NVIDIA não deve ser pré-instalado: $manifest" >&2
        exit 1
    fi
done

echo "Política NVIDIA, firmware Nouveau e ausência de driver proprietário pré-instalado aprovados."
