#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
umask 077

REPORT="$TMP/redaction-fixtures.txt"
printf '%s\n' \
    'mac=00:11:22:33:44:55 ipv4=192.0.2.44 ipv6=2001:db8::1' \
    'uuid=123e4567-e89b-12d3-a456-426614174000 home=/home/alice/private' |
    python3 "$ROOT/scripts/blackstar-redact.py" >"$REPORT"
[[ "$(stat -c '%a' "$REPORT")" == "600" ]]
grep -Fq '[MAC-REDACTED]' "$REPORT"
grep -Fq '[IP-REDACTED]' "$REPORT"
grep -Fq '[IPV6-REDACTED]' "$REPORT"
grep -Fq '[UUID-REDACTED]' "$REPORT"
grep -Fq '/home/[USER]/private' "$REPORT"
if grep -Eq '00:11:22:33:44:55|192\.0\.2\.44|2001:db8::1|123e4567-e89b-12d3-a456-426614174000|/home/alice' "$REPORT"; then
    echo "Sensitive fixture value survived redaction." >&2
    exit 1
fi

# Exercise the production report writers, not only the redactor fixture.
mkdir -p "$TMP/bin"
cat >"$TMP/bin/lspci" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' '00:01.0 VGA compatible controller: Fixture MAC=00:11:22:33:44:55 IPv4=192.0.2.44 UUID=123e4567-e89b-12d3-a456-426614174000 /home/alice/private'
MOCK
chmod 700 "$TMP/bin/lspci"
cat >"$TMP/bin/sysbench" <<'MOCK'
#!/usr/bin/env bash
if [[ "${1:-}" == "--version" ]]; then
    echo "sysbench mock 1.0"
else
    echo "mock benchmark completed"
fi
MOCK
chmod 700 "$TMP/bin/sysbench"
cat >"$TMP/bin/lsusb" <<'MOCK'
#!/usr/bin/env bash
# Simulate hosts where usbfs enumeration is unavailable.
exit 1
MOCK
chmod 700 "$TMP/bin/lsusb"

# The automatic suite must also create a private, redacted report.
auto_report="$TMP/blackstar-test.report"
if ! PATH="$TMP/bin:$PATH" bash "$ROOT/scripts/blackstar-test.sh" "$auto_report" >"$TMP/blackstar-test.stdout"; then
    echo "blackstar-test failed in privacy integration fixture; captured output follows:" >&2
    cat "$TMP/blackstar-test.stdout" >&2
    exit 1
fi
[[ "$(stat -c '%a' "$auto_report")" == "600" ]]
grep -Fq '[MAC-REDACTED]' "$auto_report"
grep -Fq '[IP-REDACTED]' "$auto_report"
grep -Fq '[UUID-REDACTED]' "$auto_report"
grep -Fq '/home/[USER]/private' "$auto_report"

for script in blackstar-test.sh blackstar-hw-audit.sh blackstar-mr9a-audit.sh; do
    existing="$TMP/$script.existing"
    printf 'preserve-existing-report\n' >"$existing"
    if PATH="$TMP/bin:$PATH" bash "$ROOT/scripts/$script" "$existing" >/dev/null 2>&1; then
        echo "Existing report target was overwritten: $script" >&2
        exit 1
    fi
    grep -Fxq 'preserve-existing-report' "$existing"
done

for script in blackstar-hw-audit.sh blackstar-mr9a-audit.sh; do
    report="$TMP/$script.report"
    PATH="$TMP/bin:$PATH" bash "$ROOT/scripts/$script" "$report" >"$TMP/$script.stdout"
    [[ "$(stat -c '%a' "$report")" == "600" ]]
    grep -Fq '[MAC-REDACTED]' "$report"
    grep -Fq '[IP-REDACTED]' "$report"
    grep -Fq '[UUID-REDACTED]' "$report"
    grep -Fq '/home/[USER]/private' "$report"
    if grep -Eq '00:11:22:33:44:55|192\.0\.2\.44|123e4567-e89b-12d3-a456-426614174000|/home/alice' "$report"; then
        echo "Sensitive value survived production report redaction: $script" >&2
        exit 1
    fi

    target="$TMP/$script.target"
    link="$TMP/$script.symlink"
    printf 'keep\n' >"$target"
    ln -s "$target" "$link"
    if PATH="$TMP/bin:$PATH" bash "$ROOT/scripts/$script" "$link" >/dev/null 2>&1; then
        echo "Symlink report target was accepted: $script" >&2
        exit 1
    fi
    [[ -L "$link" ]]
    grep -Fxq 'keep' "$target"
done

echo "Privacy fixtures, production report redaction, mode 0600 and symlink rejection passed."
