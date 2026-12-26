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
printf '%s\n' "host=$TEST_HOST MAC=00:11:22:33:44:55 IP=192.0.2.44 UUID=123e4567-e89b-12d3-a456-426614174000 password=FixturePassword123 api_key=FixtureApiKey123 authorization=Bearer FixtureBearerToken123 machineid=0123456789abcdef0123456789abcdef SSID=\"Private-WiFi\" serial=FixtureSerial123 email=alice@example.invalid path=/home/alice/private rootpath=/root/private url=https://fixtureuser:FixtureUrlPassword123@example.invalid/path"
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
        --output-dir "$OUT" |
        sed -n '1p'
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
        "[EMAIL-REDACTED]", "[HOSTNAME-REDACTED]", "[MACHINE-ID-REDACTED]", "[REDACTED-CREDENTIALS]", "/home/[USER]", "/root/[ROOT]",
    ):
        assert marker in combined, f"missing redaction marker: {marker}"
    assert "BRASIL LINUX — RELATÓRIO DE PROBLEMA" in combined
    assert "O BRASIL Linux não envia este arquivo automaticamente." in combined
    for secret in (
        "00:11:22:33:44:55", "192.0.2.44",
        "123e4567-e89b-12d3-a456-426614174000",
        "FixturePassword123", "FixtureApiKey123", "FixtureBearerToken123", "0123456789abcdef0123456789abcdef", "Private-WiFi",
        "FixtureSerial123", "alice@example.invalid", "FixtureUrlPassword123", "/home/alice", "/root/private",
    ):
        assert secret not in combined, f"private fixture survived: {secret}"
    for member in bundle.getmembers():
        assert member.isfile(), f"unexpected non-regular archive member: {member.name}"
        assert member.uid == 0 and member.gid == 0
        assert member.uname == "" and member.gname == ""
        assert member.mode & 0o777 == 0o600
print("Bug reporter collected bounded logs and redacted privacy fixtures.")
PY

# Exercise the KDE flow with a fake KDialog and verify the issue form URL.
cat >"$BIN/kdialog" <<'MOCK'
#!/usr/bin/env bash
printf '%q ' "$@" >>"$KDL_LOG"
printf '\n' >>"$KDL_LOG"
printf '%s\n' "$@" >>"$KDL_PLAIN_LOG"
for arg in "$@"; do
    if [[ "$arg" == "0" ]]; then
        echo "Unexpected zero geometry argument passed to KDialog." >&2
        exit 90
    fi
done
case "${3:-}" in
    --menu)
        case "${4:-}" in
            "Onde o problema aconteceu?") printf '%s\n' graphics ;;
            "Quando o problema aconteceu? Isso limita os logs coletados.") printf '%s\n' day ;;
            *) exit 91 ;;
        esac
        ;;
    --inputbox)
        case "${4:-}" in
            "Título curto do problema (obrigatório):") printf '%s\n' "Falha GUI de teste" ;;
            "Aplicativo ou pacote afetado (opcional):") printf '%s\n' "kwin" ;;
            "O que você estava fazendo e o que aconteceu? (máximo 500 caracteres):") printf '%s\n' "Tela preta no compositor." ;;
            "Passos para reproduzir o problema (opcional; máximo 500 caracteres):") printf '%s\n' "Abrir o menu." ;;
            *) exit 92 ;;
        esac
        ;;
    --yesno)
        count="$(cat "$KDL_YES_COUNT" 2>/dev/null || printf '0')"
        count=$((count + 1))
        printf '%s\n' "$count" >"$KDL_YES_COUNT"
        # No to opening the folder; yes to opening the GitHub issue form.
        [[ "$count" -eq 1 ]] && exit 1
        exit 0
        ;;
    --textbox|--msgbox)
        exit 0
        ;;
    *)
        exit 93
        ;;
esac
MOCK
cat >"$BIN/xdg-open" <<'MOCK'
#!/usr/bin/env bash
printf '%s\n' "$1" >>"$XDG_OPEN_LOG"
MOCK
chmod 700 "$BIN/kdialog" "$BIN/xdg-open"

GUI_DATA="$TMP/gui-data"
mkdir -p "$GUI_DATA"
KDL_LOG="$TMP/kdialog.log"
KDL_PLAIN_LOG="$TMP/kdialog-plain.log"
KDL_YES_COUNT="$TMP/kdialog-yes-count"
XDG_OPEN_LOG="$TMP/xdg-open.log"
export KDL_LOG KDL_PLAIN_LOG KDL_YES_COUNT XDG_OPEN_LOG
TEST_HOST="$TEST_HOST" BLACKSTAR_REDACT_HOSTNAME="$TEST_HOST" \
    XDG_DATA_HOME="$GUI_DATA" PATH="$BIN:$PATH" \
    python3 "$ROOT/scripts/blackstar-bug-report.py"
GUI_REPORT="$(find "$GUI_DATA/blackstar/bug-reports" -maxdepth 1 -type f -name 'brasil-bug-report-*.tar.gz' -print -quit)"
[[ -s "$GUI_REPORT" ]]
[[ "$(stat -c '%a' "$GUI_REPORT")" == "600" ]]
for attempt in {1..20}; do
    [[ -s "$XDG_OPEN_LOG" ]] && break
    sleep 0.1
done
grep -Fq 'template=bug_report.yml' "$XDG_OPEN_LOG"
grep -Fq 'application=kwin' "$XDG_OPEN_LOG"
grep -Fq 'component=' "$XDG_OPEN_LOG"
grep -Fq -- '--menu' "$KDL_LOG"
grep -Fq 'BRASIL — Relatar um problema' "$KDL_PLAIN_LOG"
if grep -Fq ' 0 ' "$KDL_LOG"; then
    echo "KDialog received an invalid zero placeholder argument." >&2
    exit 1
fi

echo "KDE dialog flow, GitHub issue URL prefill and manual review flow passed."

echo "BRASIL bug reporter archive and privacy test passed."
