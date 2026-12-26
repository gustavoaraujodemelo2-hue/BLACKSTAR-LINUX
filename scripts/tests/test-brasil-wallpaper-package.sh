#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

for command in dpkg-deb update-alternatives; do
    command -v "$command" >/dev/null || {
        echo "Dependência ausente para testar o papel de parede BRASIL: $command" >&2
        exit 1
    }
done

PACKAGE_ROOT="$TMP/package"
PACKAGE="$TMP/brasil-wallpaper_1.0.0_all.deb"
mkdir -p "$PACKAGE_ROOT/DEBIAN" "$PACKAGE_ROOT/usr/share/doc/brasil-wallpaper" \
    "$PACKAGE_ROOT/usr/share/desktop-base/brasil-theme/wallpaper/contents/images"

install -m 0644 "$ROOT/build/brasil-wallpaper/control" "$PACKAGE_ROOT/DEBIAN/control"
install -m 0755 "$ROOT/build/brasil-wallpaper/postinst" "$PACKAGE_ROOT/DEBIAN/postinst"
install -m 0755 "$ROOT/build/brasil-wallpaper/postrm" "$PACKAGE_ROOT/DEBIAN/postrm"
install -m 0644 "$ROOT/build/brasil-wallpaper/copyright" \
    "$PACKAGE_ROOT/usr/share/doc/brasil-wallpaper/copyright"
install -m 0644 "$ROOT/build/brasil-wallpaper/wallpaper/metadata.json" \
    "$PACKAGE_ROOT/usr/share/desktop-base/brasil-theme/wallpaper/metadata.json"
for wallpaper_svg in "$ROOT"/build/brasil-wallpaper/wallpaper/contents/images/*.svg; do
    install -m 0644 "$wallpaper_svg" "$PACKAGE_ROOT/usr/share/desktop-base/brasil-theme/wallpaper/contents/images/$(basename "$wallpaper_svg")"
done

dpkg-deb --build --root-owner-group "$PACKAGE_ROOT" "$PACKAGE" >/dev/null

[[ "$(dpkg-deb -f "$PACKAGE" Package)" == "brasil-wallpaper" ]]
[[ "$(dpkg-deb -f "$PACKAGE" Architecture)" == "all" ]]
dpkg-deb -f "$PACKAGE" Depends | grep -Fq "desktop-base"
dpkg-deb -f "$PACKAGE" Depends | grep -Fq "plasma-workspace"

python3 - "$PACKAGE_ROOT/usr/share/desktop-base/brasil-theme/wallpaper/metadata.json" \
    "$PACKAGE_ROOT/usr/share/desktop-base/brasil-theme/wallpaper/contents/images" <<'PY'
import json
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

metadata = json.loads(Path(sys.argv[1]).read_text())
plugin = metadata["KPlugin"]
if plugin.get("Name") != "BRASIL Linux" or plugin.get("Id") != "BrasilLinux":
    raise SystemExit("Metadados do wallpaper Plasma inválidos.")
if plugin.get("License") != "LicenseRef-BRASIL-Linux-Artwork":
    raise SystemExit("Licença do wallpaper ausente ou inesperada.")

images = Path(sys.argv[2])
expected_sizes = {
    "1920x1080": (1920, 1080),
    "2560x1440": (2560, 1440),
    "3840x2160": (3840, 2160),
    "7680x4320": (7680, 4320),
    "3840x2400": (3840, 2400),
    "3840x2560": (3840, 2560),
    "3840x2880": (3840, 2880),
    "5120x2160": (5120, 2160),
    "7680x2160": (7680, 2160),
    "2160x3840": (2160, 3840),
}
for stem, size in expected_sizes.items():
    svg_path = images / f"{stem}.svg"
    if not svg_path.is_file():
        raise SystemExit(f"Variante de wallpaper ausente: {svg_path.name}")
    svg_text = svg_path.read_text()
    root = ET.fromstring(svg_text)
    expected_viewbox = f"0 0 {size[0]} {size[1]}"
    if root.attrib.get("viewBox") != expected_viewbox:
        raise SystemExit(f"ViewBox incompatível em {svg_path.name}")
    if root.attrib.get("width") != str(size[0]) or root.attrib.get("height") != str(size[1]):
        raise SystemExit(f"Dimensão incompatível em {svg_path.name}")
    if "BRASIL Linux" not in svg_text or "SISTEMA OPERACIONAL LIVRE" not in svg_text:
        raise SystemExit(f"Identidade visual ausente em {svg_path.name}")
    if not any(node.attrib.get("id") == "brasil-linux-mark" for node in root.iter()):
        raise SystemExit(f"Emblema vetorial ausente em {svg_path.name}")
    if not any(node.tag.endswith("path") and "C" in node.attrib.get("d", "") for node in root.iter()):
        raise SystemExit(f"Desenho vetorial do pinguim ausente em {svg_path.name}")
PY

TEST_ROOT="$TMP/root"
DEBIAN_WALLPAPER="$TEST_ROOT/usr/share/desktop-base/ceratopsian-theme/wallpaper"
BRASIL_WALLPAPER="$TEST_ROOT/usr/share/desktop-base/brasil-theme/wallpaper"
mkdir -p "$DEBIAN_WALLPAPER" "$BRASIL_WALLPAPER" "$TEST_ROOT/usr/share/wallpapers"
printf 'Debian wallpaper fixture\n' > "$DEBIAN_WALLPAPER/fixture"
printf 'BRASIL wallpaper fixture\n' > "$BRASIL_WALLPAPER/fixture"

# Model the alternative registered by Debian desktop-base before this package.
update-alternatives --root="$TEST_ROOT" --install \
    /usr/share/wallpapers/DebianTheme \
    desktop-plasma5-wallpaper \
    /usr/share/desktop-base/ceratopsian-theme/wallpaper 50

# Configure registers BRASIL at priority 60 and makes it the automatic default.
DPKG_ROOT="$TEST_ROOT" sh "$ROOT/build/brasil-wallpaper/postinst" configure
CURRENT="$(update-alternatives --root="$TEST_ROOT" --query desktop-plasma5-wallpaper | sed -n 's/^Value: //p')"
[[ "$CURRENT" == "/usr/share/desktop-base/brasil-theme/wallpaper" ]]

# No second wallpaper symlink is created, avoiding duplicate Plasma 6 entries.
[[ ! -e "$TEST_ROOT/usr/share/wallpapers/BRASIL" ]]
[[ ! -L "$TEST_ROOT/usr/share/wallpapers/BRASIL" ]]

# A manually selected wallpaper must not be overridden by package configuration.
update-alternatives --root="$TEST_ROOT" --set desktop-plasma5-wallpaper \
    /usr/share/desktop-base/ceratopsian-theme/wallpaper
DPKG_ROOT="$TEST_ROOT" sh "$ROOT/build/brasil-wallpaper/postinst" configure
CURRENT="$(update-alternatives --root="$TEST_ROOT" --query desktop-plasma5-wallpaper | sed -n 's/^Value: //p')"
[[ "$CURRENT" == "/usr/share/desktop-base/ceratopsian-theme/wallpaper" ]]

# Returning to automatic mode restores the higher-priority BRASIL default.
update-alternatives --root="$TEST_ROOT" --auto desktop-plasma5-wallpaper
CURRENT="$(update-alternatives --root="$TEST_ROOT" --query desktop-plasma5-wallpaper | sed -n 's/^Value: //p')"
[[ "$CURRENT" == "/usr/share/desktop-base/brasil-theme/wallpaper" ]]

# Removing the package removes only its alternative and restores Debian.
DPKG_ROOT="$TEST_ROOT" sh "$ROOT/build/brasil-wallpaper/postrm" remove
CURRENT="$(update-alternatives --root="$TEST_ROOT" --query desktop-plasma5-wallpaper | sed -n 's/^Value: //p')"
[[ "$CURRENT" == "/usr/share/desktop-base/ceratopsian-theme/wallpaper" ]]
if update-alternatives --root="$TEST_ROOT" --query desktop-plasma5-wallpaper | \
    grep -Fq '/usr/share/desktop-base/brasil-theme/wallpaper'; then
    echo "A alternativa BRASIL permaneceu registrada após remoção." >&2
    exit 1
fi

echo "Pacote de wallpaper BRASIL: instalação, prioridade, preferência manual e reversão aprovadas."
