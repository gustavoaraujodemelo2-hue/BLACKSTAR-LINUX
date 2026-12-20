#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "\${BASH_SOURCE[0]}")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
REPORT="$TMP/report.txt"
umask 077
printf '%s\n' \
  'mac=00:11:22:33:44:55 ipv4=192.0.2.44 ipv6=2001:db8::1' \
  'uuid=123e4567-e89b-12d3-a456-426614174000 home=/home/alice/private' |
  python3 "$ROOT/scripts/blackstar-redact.py" > "$REPORT"
chmod 600 "$REPORT"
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
echo "Privacy redaction fixtures and report mode 0600 passed."
