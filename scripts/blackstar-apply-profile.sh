#!/usr/bin/env bash
set -Eeuo pipefail

usage() {
    echo "Usage: $0 <universal|performance> [--apply]"
    echo "Without --apply, only reports planned actions."
}

if [[ $# -lt 1 || $# -gt 2 ]]; then
    usage
    exit 2
fi
PROFILE="$1"
MODE="${2:---dry-run}"
if [[ "$PROFILE" != "universal" && "$PROFILE" != "performance" ]]; then
    usage
    exit 2
fi
if [[ "$MODE" != "--apply" && "$MODE" != "--dry-run" ]]; then
    usage
    exit 2
fi
if [[ "$MODE" == "--apply" && "$EUID" -ne 0 ]]; then
    echo "Run with sudo when using --apply." >&2
    exit 1
fi

echo "BRASIL Linux profile: $PROFILE"
echo "Mode: $MODE"
echo "No kernel boot parameters, overclocking, undervolting, or unsafe sysctl values are changed."

apply_power_profile() {
    local target="$1"
    if ! command -v powerprofilesctl >/dev/null 2>&1; then
        echo "SKIP: powerprofilesctl unavailable."
        return 0
    fi
    if ! powerprofilesctl list 2>/dev/null | grep -Eq "^[[:space:]]*${target}(:|[[:space:]]|$)"; then
        echo "SKIP: power profile '$target' is not advertised."
        return 0
    fi
    if [[ "$MODE" == "--apply" ]]; then
        powerprofilesctl set "$target"
    else
        echo "PLAN: powerprofilesctl set $target"
    fi
}

if [[ "$PROFILE" == "universal" ]]; then
    apply_power_profile balanced
    echo "Universal keeps firmware, kernel, scheduler and memory defaults."
else
    apply_power_profile performance
    if command -v systemctl >/dev/null 2>&1 && systemctl list-unit-files zramswap.service --no-legend 2>/dev/null | grep -q zramswap.service; then
        if [[ "$MODE" == "--apply" ]]; then
            systemctl enable --now zramswap.service
        else
            echo "PLAN: enable and start zramswap.service."
        fi
    else
        echo "SKIP: zramswap.service unavailable; no swap configuration changed."
    fi
    echo "No fixed CPU governor is forced; the platform power daemon remains in control."
fi

echo "Profile operation complete. Verify temperatures, stability and workload performance."
