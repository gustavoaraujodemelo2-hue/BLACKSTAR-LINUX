#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
BIN="$TMP/bin"
LOG="$TMP/powerprofilesctl.log"
SERVICE_LOG="$TMP/systemctl.log"
mkdir -p "$BIN"
chmod 700 "$BIN"

cat >"$BIN/powerprofilesctl" <<'MOCK'
#!/usr/bin/env bash
set -Eeuo pipefail
case "${1:-}" in
    list)
        printf '%s\n' "Available power profiles:" "balanced" "performance" "power-saver"
        ;;
    get)
        printf '%s\n' "balanced"
        ;;
    set)
        printf '%s\n' "$2" >>"$BLACKSTAR_POWER_LOG"
        ;;
    *)
        exit 2
        ;;
esac
MOCK

cat >"$BIN/systemctl" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' "$*" >>"$BLACKSTAR_SERVICE_LOG"
MOCK
chmod 700 "$BIN/powerprofilesctl" "$BIN/systemctl"

export PATH="$BIN:$PATH"
export BLACKSTAR_POWER_LOG="$LOG"
export BLACKSTAR_SERVICE_LOG="$SERVICE_LOG"

universal_dry="$(bash "$ROOT/scripts/blackstar-apply-profile.sh" universal)"
grep -Fq "PLAN: powerprofilesctl set balanced" <<<"$universal_dry"

performance_dry="$(bash "$ROOT/scripts/blackstar-apply-profile.sh" performance)"
grep -Fq "PLAN: powerprofilesctl set performance" <<<"$performance_dry"

[[ ! -s "$LOG" ]] || {
    echo "Dry-run invoked powerprofilesctl set." >&2
    exit 1
}

sudo env PATH="$PATH" BLACKSTAR_POWER_LOG="$LOG" BLACKSTAR_SERVICE_LOG="$SERVICE_LOG" \
    bash "$ROOT/scripts/blackstar-apply-profile.sh" performance --apply
sudo env PATH="$PATH" BLACKSTAR_POWER_LOG="$LOG" BLACKSTAR_SERVICE_LOG="$SERVICE_LOG" \
    bash "$ROOT/scripts/blackstar-apply-profile.sh" universal --apply

mapfile -t applied <"$LOG"
[[ "${#applied[@]}" -eq 2 ]]
[[ "${applied[0]}" == "performance" ]]
[[ "${applied[1]}" == "balanced" ]]

if [[ -e "$SERVICE_LOG" && -s "$SERVICE_LOG" ]]; then
    echo "Power profile changed a system service; profile should leave ZRAM/swap untouched." >&2
    cat "$SERVICE_LOG" >&2
    exit 1
fi

if grep -q "zramswap.service" "$ROOT/scripts/blackstar-apply-profile.sh"; then
    echo "Profile script must not manage zramswap.service." >&2
    exit 1
fi

if bash "$ROOT/scripts/blackstar-apply-profile.sh" invalid >/dev/null 2>&1; then
    echo "Invalid profile name was accepted." >&2
    exit 1
fi

echo "Profile tests passed: dry-run, performance apply, balanced restore and no ZRAM service side effects."
