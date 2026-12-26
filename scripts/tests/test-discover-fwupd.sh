#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
MANIFEST="$ROOT/build/packages/desktop.list.chroot"

required=(
    fwupd
    fwupd-amd64-signed
    plasma-discover-backend-fwupd
)

packages=()
while IFS= read -r line; do
    [[ -n "$line" ]] || continue
    [[ "$line" =~ ^[[:space:]]*# ]] && continue
    packages+=("${line%%[[:space:]]*}")
done <"$MANIFEST"

for package in "${required[@]}"; do
    found=false
    for listed in "${packages[@]}"; do
        if [[ "$listed" == "$package" ]]; then
            found=true
            break
        fi
    done
    if [[ "$found" != true ]]; then
        echo "KDE firmware update package missing from desktop manifest: $package" >&2
        exit 1
    fi
done

duplicates="$(printf '%s\n' "${packages[@]}" | LC_ALL=C sort | uniq -d)"
if [[ -n "$duplicates" ]]; then
    echo "Duplicate packages in the desktop manifest:" >&2
    printf '%s\n' "$duplicates" >&2
    exit 1
fi

if [[ "${1:-}" == "--apt-simulate" ]]; then
    if [[ $EUID -ne 0 ]] || ! command -v apt-get >/dev/null 2>&1; then
        echo "APT simulation must run as root inside Debian Trixie CI." >&2
        exit 1
    fi

    shopt -s nullglob
    sources=(/etc/apt/sources.list.d/*.sources)
    if (("${#sources[@]}" == 0)); then
        echo "Debian Deb822 APT source configuration was not found." >&2
        exit 1
    fi
    for source in "${sources[@]}"; do
        sed -i -E 's/^Components:.*/Components: main contrib non-free non-free-firmware/' "$source"
    done
    apt-get update
    apt-get install --simulate --no-install-recommends "${required[@]}"
elif [[ $# -gt 0 ]]; then
    echo "Usage: $0 [--apt-simulate]" >&2
    exit 2
fi

echo "Debian Trixie fwupd and KDE Discover firmware backend are available."
