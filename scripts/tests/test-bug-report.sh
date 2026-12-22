#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
umask 077
BIN="$TMP/bin"
OUT="$TMP/reports"
mkdir -p "$BIN" "$OUT"
chmod 700 "$BIN" "$OUT"
TEST_HOST="bug-report-host-fixture"

cat >"$BIN/journalctl" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' "host=$TEST_HOST MAC=00:11:22:33:44:55 IP=192.0.2.44 UUID=123e4567-e89b-12d3-a456-426614174000 password=FixturePassword123 api_key=FixtureApiKey123 authorization=Bearer FixtureBearerToken123 machineid=0123456789abcdef0123456789abcdef SSID=\"Private-WiFi\" serial=FixtureSerial123 email=alice@example.invalid path=/home/alice/private"
MOCK
chmod 700 "$BIN/journalctl"

REPORT="$(
    TEST_HOST="$TEST_HOST" BLACKSTAR_REDACT_HOSTNAME="$TEST_HOST" PATH="$BIN:$PATH" python3 "$ROOT/scripts/blackstar-bug-report.py" \
        --batch \
        --category graphics \
        --title "Falha de renderização de teste" \
        --application "kwin" \
        --description "A janela de teste fica preta." \
        --steps "Abrir a janela de teste." \
        --timeframe day \
        --output-dir "$OUT" \
        | sed -n '1p'
)"
[[ -s "$REPORT" ]]
[[ "$(stat -c '%a' "$REPORT")" == "600" ]]
[[ "$(stat -c '%a' "$OUT")" == "700" ]]

python3 - "$REPORT" <<'PY'
import sys
import tarfile

archive = sys.argv[1]
with tarfile.open(archive, "r:gz") as bundle:
    names = bundle.getnames()
    assert "report-summary.txt" in names
    assert "logs/system-journal-warning-and-errors.txt" in names
    assert "logs/kernel-journal-warning-and-errors.txt" in names
    assert "logs/user-session-journal-warning-and-errors.txt" in names
    assert "hardware/pci-devices-and-drivers.txt" in names
    assert "system/packages-and-versions.tsv" in names
    combined = "\n".join(
        bundle.extractfile(name).read().decode("utf-8", errors="replace")
        for name in names if name.endswith(".txt") or name.endswith(".tsv")
    )
    for marker in (
        "[MAC-REDACTED]", "[IP-REDACTED]", "[UUID-REDACTED]",
        "[SECRET-REDACTED]", "[SSID-REDACTED]", "[SERIAL-REDACTED]",
        "[EMAIL-REDACTED]", "[HOSTNAME-REDACTED]", "[MACHINE-ID-REDACTED]", "/home/[USER]",
    ):
        assert marker in combined, f"missing redaction marker: {marker}"
    for secret in (
        "00:11:22:33:44:55", "192.0.2.44",
        "123e4567-e89b-12d3-a456-426614174000",
        "FixturePassword123", "FixtureApiKey123", "FixtureBearerToken123", "0123456789abcdef0123456789abcdef", "Private-WiFi",
        "FixtureSerial123", "alice@example.invalid", "/home/alice",
    ):
        assert secret not in combined, f"private fixture survived: {secret}"
    for member in bundle.getmembers():
        assert member.isfile(), f"unexpected non-regular archive member: {member.name}"
        assert member.uid == 0 and member.gid == 0
        assert member.uname == "" and member.gname == ""
        assert member.mode & 0o777 == 0o600
print("Bug reporter collected bounded logs and redacted privacy fixtures.")
PY

echo "BLACKSTAR bug reporter archive and privacy test passed."
