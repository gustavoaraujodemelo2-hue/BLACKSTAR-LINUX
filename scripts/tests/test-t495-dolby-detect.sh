#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
DETECTOR="$ROOT/scripts/blackstar-t495-dolby-detect.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

DMI="$TMP/dmi"
ASOUND="$TMP/asound"
mkdir -p "$DMI" "$ASOUND/card0"
printf '%s\n' "ThinkPad T495" >"$DMI/product_name"
printf '%s\n' "ThinkPad" >"$DMI/product_version"

write_codec() {
    local vendor="$1"
    local subsystem="$2"
    cat >"$ASOUND/card0/codec#0" <<EOF
Codec: Realtek ALC257
Vendor Id: $vendor
Subsystem Id: $subsystem
EOF
}

run_detector() {
    BLACKSTAR_DMI_ROOT="$DMI" BLACKSTAR_ASOUND_ROOT="$ASOUND" bash "$DETECTOR"
}

write_codec "0x10ec0257" "0x17aa5125"
if ! output="$(run_detector)"; then
    echo "FAIL: matching T495 identity was rejected." >&2
    exit 1
fi
grep -Fq "hardware identity confirmed; Dolby processing remains disabled." <<<"$output"

printf '%s\n' "Other model" >"$DMI/product_name"
if run_detector >/dev/null 2>&1; then
    echo "FAIL: non-T495 DMI identity was accepted." >&2
    exit 1
fi

printf '%s\n' "ThinkPad T495" >"$DMI/product_name"
write_codec "0x10ec0298" "0x17aa5125"
if run_detector >/dev/null 2>&1; then
    echo "FAIL: wrong codec was accepted." >&2
    exit 1
fi

write_codec "0x10ec0257" "0x00000000"
if run_detector >/dev/null 2>&1; then
    echo "FAIL: wrong subsystem was accepted." >&2
    exit 1
fi

rm -f "$ASOUND/card0/codec#0"
set +e
run_detector >/dev/null 2>&1
status=$?
set -e
if [[ "$status" -ne 2 ]]; then
    echo "FAIL: missing codec inventory returned $status instead of 2." >&2
    exit 1
fi

echo "PASS: T495 Dolby detector positive, negative, and missing-inventory cases."
