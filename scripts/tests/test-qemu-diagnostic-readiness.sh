#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

TARGET="$TMP/live-root"
mkdir -p "$TARGET/etc" "$TARGET/usr"
bash "$ROOT/scripts/configure-qemu-diagnostic-readiness.sh" "$TARGET"

UNIT="$TARGET/usr/lib/systemd/system/blackstar-qemu-plasma-readiness.service"
TMPFILES="$TARGET/usr/lib/tmpfiles.d/blackstar-qemu-readiness.conf"
AUTOSTART="$TARGET/etc/xdg/autostart/blackstar-qemu-plasma-readiness.desktop"
MARKER="$TARGET/usr/local/libexec/blackstar-qemu-mark-plasma-session"
WAITER="$TARGET/usr/local/libexec/blackstar-qemu-wait-plasma-session"
WANTS="$TARGET/etc/systemd/system/graphical.target.wants/blackstar-qemu-plasma-readiness.service"

test -s "$UNIT"
test -s "$TMPFILES"
test -s "$AUTOSTART"
test -x "$MARKER"
test -x "$WAITER"
test -L "$WANTS"
grep -Fqx 'ConditionKernelCommandLine=console=ttyS0,115200' "$UNIT"
grep -Fqx 'WantedBy=graphical.target' "$UNIT"
grep -Fqx 'OnlyShowIn=KDE;' "$AUTOSTART"
grep -Fqx 'NoDisplay=true' "$AUTOSTART"
grep -Fq 'BLACKSTAR_QEMU_PLASMA_SESSION_READY' "$WAITER"
grep -Fqx 'd /run/blackstar-qemu 1777 root root -' "$TMPFILES"

if bash "$ROOT/scripts/configure-qemu-diagnostic-readiness.sh" "$TARGET" >/dev/null 2>&1; then
    echo "A instalação duplicada deveria ser recusada." >&2
    exit 1
fi

echo "Teste de instrumentação de sessão Plasma QEMU aprovado."
