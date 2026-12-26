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
install -m 0644 "$ROOT/build/brasil-wallpaper/wallpaper/contents/images/3840x2160.svg" \
    "$PACKAGE_ROOT/usr/share/desktop-base/brasil-theme/wallpaper/contents/images/3840x2160.svg"

dpkg-deb --build --root-owner-group "$PACKAGE_ROOT" "$PACKAGE" >/dev/null

[[ "$(dpkg-deb -f "$PACKAGE" Package)" == "brasil-wallpaper" ]]
[[ "$(dpkg-deb -f "$PACKAGE" Architecture)" == "all" ]]
dpkg-deb -f "$PACKAGE" Depends | grep -Fq "desktop-base"
dpkg-deb -f "$PACKAGE" Depends | grep -Fq "plasma-workspace"

python3 - "$PACKAGE_ROOT/usr/share/desktop-base/brasil-theme/wallpaper/metadata.json" \
    "$PACKAGE_ROOT/usr/share/desktop-base/brasil-theme/wallpaper/contents/images/3840x2160.svg" <<'PY'
import base64
import json
import re
import sys
import xml.etree.ElementTree as ET
from pathlib import Path

metadata = json.loads(Path(sys.argv[1]).read_text())
plugin = metadata["KPlugin"]
if plugin.get("Name") != "BRASIL Linux" or plugin.get("Id") != "BrasilLinux":
    raise SystemExit("Metadados do wallpaper Plasma inválidos.")
if plugin.get("License") != "CC-BY-4.0":
    raise SystemExit("Licença do wallpaper ausente ou inesperada.")

svg_path = Path(sys.argv[2])
svg_text = svg_path.read_text()
root = ET.fromstring(svg_text)
if root.attrib.get("viewBox") != "0 0 3840 2160":
    raise SystemExit("O wallpaper deve manter a proporção 16:9 em 4K.")
if "BRASIL Linux" not in svg_text:
    raise SystemExit("A descrição/identidade do wallpaper está ausente.")

image = next((node for node in root.iter() if node.tag.endswith("image")), None)
if image is None:
    raise SystemExit("A marca original não está incorporada ao wallpaper.")
href = image.attrib.get("{http://www.w3.org/1999/xlink}href", "")
match = re.fullmatch(r"data:image/jpeg;base64,([A-Za-z0-9+/=]+)", href)
if not match:
    raise SystemExit("A marca precisa estar incorporada em formato JPEG independente de rede.")
logo = base64.b64decode(match.group(1), validate=True)
if len(logo) < 10000 or not logo.startswith(b"\xff\xd8"):
    raise SystemExit("Dados incorporados da marca inválidos.")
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
