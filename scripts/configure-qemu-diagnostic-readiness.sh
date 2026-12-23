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

UNIT="$UNIT_DIR/blackstar-qemu-plasma-readiness.service"
TMPFILES="$TMPFILES_DIR/blackstar-qemu-readiness.conf"
AUTOSTART="$AUTOSTART_DIR/blackstar-qemu-plasma-readiness.desktop"
MARKER_HELPER="$LIBEXEC_DIR/blackstar-qemu-mark-plasma-session"
WAIT_HELPER="$LIBEXEC_DIR/blackstar-qemu-wait-plasma-session"
WANTS_LINK="$WANTS_DIR/blackstar-qemu-plasma-readiness.service"

for path in "$UNIT" "$TMPFILES" "$AUTOSTART" "$MARKER_HELPER" "$WAIT_HELPER" "$WANTS_LINK"; do
    if [[ -e "$path" || -L "$path" ]]; then
        echo "Recusando substituir arquivo existente: $path" >&2
        exit 1
    fi
done

install -d -m 0755 "$UNIT_DIR" "$TMPFILES_DIR" "$AUTOSTART_DIR" "$LIBEXEC_DIR" "$WANTS_DIR"

cat >"$MARKER_HELPER" <<'EOF'
#!/bin/sh
set -eu

uid="$(id -u)"
marker="/run/blackstar-qemu/plasma-session-ready-${uid}"
: >"$marker"
chmod 0600 "$marker"
EOF
chmod 0755 "$MARKER_HELPER"

cat >"$WAIT_HELPER" <<'EOF'
#!/bin/sh
set -eu

marker_dir="/run/blackstar-qemu"
attempt=0
while [ "$attempt" -lt 240 ]; do
    for marker in "$marker_dir"/plasma-session-ready-*; do
        [ -f "$marker" ] || continue
        [ -c /dev/ttyS0 ] || exit 1
        printf '%s\n' 'BLACKSTAR_QEMU_PLASMA_SESSION_READY' >/dev/ttyS0
        exit 0
    done
    attempt=$((attempt + 1))
    sleep 1
done

echo "Sessão Plasma não produziu o marcador de prontidão QEMU." >&2
exit 1
EOF
chmod 0755 "$WAIT_HELPER"

cat >"$TMPFILES" <<'EOF'
d /run/blackstar-qemu 1777 root root -
EOF
chmod 0644 "$TMPFILES"

cat >"$UNIT" <<'EOF'
[Unit]
Description=BLACKSTAR QEMU diagnostic Plasma session readiness
After=display-manager.service
Wants=display-manager.service
ConditionKernelCommandLine=console=ttyS0,115200

[Service]
Type=oneshot
ExecStart=/usr/local/libexec/blackstar-qemu-wait-plasma-session
TimeoutStartSec=250s

[Install]
WantedBy=graphical.target
EOF
chmod 0644 "$UNIT"

cat >"$AUTOSTART" <<'EOF'
[Desktop Entry]
Type=Application
Name=BLACKSTAR QEMU diagnostic session marker
Comment=Internal readiness marker used only by QEMU diagnostic images
Exec=/usr/local/libexec/blackstar-qemu-mark-plasma-session
OnlyShowIn=KDE;
NoDisplay=true
Terminal=false
X-KDE-autostart-phase=2
EOF
chmod 0644 "$AUTOSTART"

ln -s /usr/lib/systemd/system/blackstar-qemu-plasma-readiness.service "$WANTS_LINK"

for path in "$UNIT" "$TMPFILES" "$AUTOSTART" "$MARKER_HELPER" "$WAIT_HELPER"; do
    [[ -s "$path" ]] || {
        echo "Arquivo de prontidão QEMU não foi criado: $path" >&2
        exit 1
    }
done
[[ -L "$WANTS_LINK" ]] || {
    echo "Serviço de prontidão QEMU não foi habilitado em graphical.target." >&2
    exit 1
}

echo "Marcador de sessão Plasma instalado somente na imagem QEMU diagnóstica."
