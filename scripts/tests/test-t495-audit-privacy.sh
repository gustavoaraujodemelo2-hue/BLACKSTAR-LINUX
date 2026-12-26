#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
BIN="$TMP/bin"
mkdir -p "$BIN"
chmod 700 "$BIN"

cat >"$BIN/lspci" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' '00:01.0 VGA compatible controller: Fixture MAC=00:11:22:33:44:55 IPv4=192.0.2.44 UUID=123e4567-e89b-12d3-a456-426614174000 /home/alice/private'
MOCK
cat >"$BIN/lsusb" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' 'USB fixture UUID=123e4567-e89b-12d3-a456-426614174000'
MOCK
cat >"$BIN/bluetoothctl" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' 'Controller 00:11:22:33:44:55 BLACKSTAR-fixture'
MOCK
cat >"$BIN/hostname" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' 'BLACKSTAR-fixture'
MOCK
cat >"$BIN/journalctl" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' 'amdgpu kernel fixture IPv6=2001:db8::1 MAC=00:11:22:33:44:55'
MOCK
chmod 700 "$BIN"/*

REPORT="$TMP/t495-audit.txt"
if ! HOME="$TMP/home" PATH="$BIN:$PATH" bash "$ROOT/scripts/blackstar-t495-audit.sh" "$REPORT" >"$TMP/stdout.txt"; then
    echo "T495 inventory failed in privacy fixture." >&2
    cat "$TMP/stdout.txt" >&2
    exit 1
fi
[[ "$(stat -c '%a' "$REPORT")" == "600" ]]
for marker in '[MAC-REDACTED]' '[IP-REDACTED]' '[IPV6-REDACTED]' '[UUID-REDACTED]' '/home/[USER]' '[HOSTNAME-REDACTED]'; do
    grep -Fq "$marker" "$REPORT" || {
        echo "Expected redaction marker missing: $marker" >&2
        exit 1
    }
done
if grep -Eq '00:11:22:33:44:55|192\.0\.2\.44|2001:db8::1|123e4567-e89b-12d3-a456-426614174000|/home/alice|BLACKSTAR-fixture' "$REPORT"; then
    echo "Sensitive fixture value survived T495 report redaction." >&2
    exit 1
fi
if grep -Fq "$TMP" "$REPORT"; then
    echo "Unexpected self-reference in report." >&2
    exit 1
fi

EXISTING="$TMP/existing.txt"
printf 'keep-existing-report\n' >"$EXISTING"
if PATH="$BIN:$PATH" bash "$ROOT/scripts/blackstar-t495-audit.sh" "$EXISTING" >/dev/null 2>&1; then
    echo "T495 inventory overwrote an existing report." >&2
    exit 1
fi
grep -Fxq 'keep-existing-report' "$EXISTING"

TARGET="$TMP/symlink-target.txt"
LINK="$TMP/symlink-report.txt"
printf 'keep-symlink-target\n' >"$TARGET"
ln -s "$TARGET" "$LINK"
if PATH="$BIN:$PATH" bash "$ROOT/scripts/blackstar-t495-audit.sh" "$LINK" >/dev/null 2>&1; then
    echo "T495 inventory accepted a symlink report target." >&2
    exit 1
fi
[[ -L "$LINK" ]]
grep -Fxq 'keep-symlink-target' "$TARGET"

echo "T495 report privacy, mode 0600, existing-file protection and symlink rejection passed."
