#!/usr/bin/env bash
set -Eeuo pipefail

# Read-only eligibility check for the T495 Dolby profile.
# This script never generates presets, starts DSP services, or changes routing.

EXPECTED_CODEC="0x10ec0257"
EXPECTED_SUBSYSTEM="0x17aa5125"
DMI_ROOT="${BLACKSTAR_DMI_ROOT:-/sys/class/dmi/id}"
ASOUND_ROOT="${BLACKSTAR_ASOUND_ROOT:-/proc/asound}"
found=0

read_dmi() {
    local field="$1"
    [[ -r "$DMI_ROOT/$field" ]] && tr -d '\\r\\n' < "$DMI_ROOT/$field"
}

model_name="$(read_dmi product_name || true)"
model_version="$(read_dmi product_version || true)"
if [[ "$model_name $model_version" != *"ThinkPad T495"* ]]; then
    echo "INELIGIBLE: DMI identity does not confirm ThinkPad T495."
    echo "STATUS: no Dolby profile will be selected or activated."
    exit 1
fi

shopt -s nullglob
codec_files=("$ASOUND_ROOT"/card*/codec#*)
if (("${#codec_files[@]}" == 0)); then
    echo "INELIGIBLE: no HDA codec inventory found."
    exit 2
fi

for file in "${codec_files[@]}"; do
    [[ -r "$file" ]] || continue
    codec_id="$(awk -F': *' '/^Vendor Id:/ {print tolower($2); exit}' "$file")"
    subsystem_id="$(awk -F': *' '/^Subsystem Id:/ {print tolower($2); exit}' "$file")"
    if [[ "$codec_id" == "$EXPECTED_CODEC" && "$subsystem_id" == "$EXPECTED_SUBSYSTEM" ]]; then
        found=1
        break
    fi
done

if (( found )); then
    echo "MATCH: ThinkPad T495 with Realtek ALC257 / Lenovo subsystem 17AA:5125 detected."
    echo "STATUS: hardware identity confirmed; Dolby processing remains disabled."
    echo "NEXT: require a reviewed local preset and physical T495 validation before activation."
    exit 0
fi

echo "INELIGIBLE: expected codec/subsystem 10EC:0257 / 17AA:5125 not detected."
echo "STATUS: no Dolby profile will be selected or activated."
exit 1
