#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$#" -ne 1 ]]; then
    echo "Uso: $0 <raiz-do-sistema-live>" >&2
    exit 2
fi

TARGET_ROOT="$1"
if [[ ! -d "$TARGET_ROOT/etc" || ! -d "$TARGET_ROOT/usr" ]]; then
    echo "Raiz do sistema live inválida: $TARGET_ROOT" >&2
    exit 1
fi

UNIT_DIR="$TARGET_ROOT/usr/lib/systemd/system"
TMPFILES_DIR="$TARGET_ROOT/usr/lib/tmpfiles.d"
AUTOSTART_DIR="$TARGET_ROOT/etc/xdg/autostart"
LIBEXEC_DIR="$TARGET_ROOT/usr/local/libexec"
WANTS_DIR="$TARGET_ROOT/etc/systemd/system/graphical.target.wants"

SERVICE="$UNIT_DIR/blackstar-qemu-plasma-readiness.service"
PATH_UNIT="$UNIT_DIR/blackstar-qemu-plasma-readiness.path"
TMPFILES="$TMPFILES_DIR/blackstar-qemu-readiness.conf"
AUTOSTART="$AUTOSTART_DIR/blackstar-qemu-plasma-readiness.desktop"
MARKER_HELPER="$LIBEXEC_DIR/blackstar-qemu-mark-plasma-session"
EMIT_HELPER="$LIBEXEC_DIR/blackstar-qemu-emit-plasma-session"
PATH_LINK="$WANTS_DIR/blackstar-qemu-plasma-readiness.path"

for path in "$SERVICE" "$PATH_UNIT" "$TMPFILES" "$AUTOSTART" "$MARKER_HELPER" "$EMIT_HELPER" "$PATH_LINK"; do
    if [[ -e "$path" || -L "$path" ]]; then
        echo "Recusando substituir arquivo existente: $path" >&2
        exit 1
    fi
done

install -d -m 0755 "$UNIT_DIR" "$TMPFILES_DIR" "$AUTOSTART_DIR" "$LIBEXEC_DIR" "$WANTS_DIR"

cat >"$MARKER_HELPER" <<'EOF'
#!/bin/sh
set -eu

marker="/run/blackstar-qemu/plasma-session-ready"
deadline=$(( $(date +%s) + 180 ))

# XDG autostart can run before the Plasma shell has finished starting.
# Require both the process and its well-known session D-Bus name.
while [ "$(date +%s)" -lt "$deadline" ]; do
    if pgrep -u "$(id -u)" -x plasmashell >/dev/null 2>&1 &&
        busctl --user --no-pager status org.kde.plasmashell >/dev/null 2>&1; then
        # Give the shell time to complete its first render before signaling QEMU.
        sleep 10
        umask 077
        : >"$marker"
        chmod 0600 "$marker"
        exit 0
    fi
    sleep 1
done

echo "Plasma shell did not become ready within 180 seconds." >&2
exit 1
EOF
chmod 0755 "$MARKER_HELPER"

cat >"$EMIT_HELPER" <<'EOF'
#!/bin/sh
set -eu

[ -c /dev/ttyS0 ] || exit 1
printf '%s\n' 'BLACKSTAR_QEMU_PLASMA_SESSION_READY' >/dev/ttyS0
EOF
chmod 0755 "$EMIT_HELPER"

cat >"$TMPFILES" <<'EOF'
d /run/blackstar-qemu 1777 root root -
EOF
chmod 0644 "$TMPFILES"

cat >"$SERVICE" <<'EOF'
[Unit]
Description=BLACKSTAR QEMU diagnostic Plasma session readiness
ConditionKernelCommandLine=console=ttyS0,115200

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/libexec/blackstar-qemu-emit-plasma-session
TimeoutStartSec=30s
EOF
chmod 0644 "$SERVICE"

cat >"$PATH_UNIT" <<'EOF'
[Unit]
Description=Watch for the BLACKSTAR QEMU diagnostic Plasma session marker
ConditionKernelCommandLine=console=ttyS0,115200

[Path]
PathExists=/run/blackstar-qemu/plasma-session-ready
Unit=blackstar-qemu-plasma-readiness.service

[Install]
WantedBy=graphical.target
EOF
chmod 0644 "$PATH_UNIT"

cat >"$AUTOSTART" <<'EOF'
[Desktop Entry]
Type=Application
Name=BLACKSTAR QEMU diagnostic session marker
Comment=Internal readiness marker used only by QEMU diagnostic images
Exec=/usr/local/libexec/blackstar-qemu-mark-plasma-session
OnlyShowIn=KDE;
NoDisplay=true
Terminal=false
EOF
chmod 0644 "$AUTOSTART"

ln -s /usr/lib/systemd/system/blackstar-qemu-plasma-readiness.path "$PATH_LINK"

for path in "$SERVICE" "$PATH_UNIT" "$TMPFILES" "$AUTOSTART" "$MARKER_HELPER" "$EMIT_HELPER"; do
    [[ -s "$path" ]] || {
        echo "Arquivo de prontidão QEMU não foi criado: $path" >&2
        exit 1
    }
done
[[ -L "$PATH_LINK" ]] || {
    echo "Path unit de prontidão QEMU não foi habilitada em graphical.target." >&2
    exit 1
}

echo "Marcador de sessão Plasma instalado somente na imagem QEMU diagnóstica."
