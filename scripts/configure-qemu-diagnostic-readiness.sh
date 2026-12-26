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
TIMERS_WANTS_DIR="$TARGET_ROOT/etc/systemd/system/timers.target.wants"

SERVICE="$UNIT_DIR/blackstar-qemu-plasma-readiness.service"
DIAGNOSTICS_SERVICE="$UNIT_DIR/blackstar-qemu-diagnostics.service"
DIAGNOSTICS_TIMER="$UNIT_DIR/blackstar-qemu-diagnostics.timer"
PATH_UNIT="$UNIT_DIR/blackstar-qemu-plasma-readiness.path"
TMPFILES="$TMPFILES_DIR/blackstar-qemu-readiness.conf"
AUTOSTART="$AUTOSTART_DIR/blackstar-qemu-plasma-readiness.desktop"
MARKER_HELPER="$LIBEXEC_DIR/blackstar-qemu-mark-plasma-session"
EMIT_HELPER="$LIBEXEC_DIR/blackstar-qemu-emit-plasma-session"
PATH_LINK="$WANTS_DIR/blackstar-qemu-plasma-readiness.path"
TIMER_LINK="$TIMERS_WANTS_DIR/blackstar-qemu-diagnostics.timer"

for path in "$SERVICE" "$DIAGNOSTICS_SERVICE" "$DIAGNOSTICS_TIMER" "$PATH_UNIT" "$TMPFILES" "$AUTOSTART" "$MARKER_HELPER" "$EMIT_HELPER" "$PATH_LINK" "$TIMER_LINK"; do
    if [[ -e "$path" || -L "$path" ]]; then
        echo "Recusando substituir arquivo existente: $path" >&2
        exit 1
    fi
done

install -d -m 0755 "$UNIT_DIR" "$TMPFILES_DIR" "$AUTOSTART_DIR" "$LIBEXEC_DIR" "$WANTS_DIR" "$TIMERS_WANTS_DIR"

cat >"$MARKER_HELPER" <<'EOF'
#!/bin/sh
set -eu

diagnostic_dir="/run/blackstar-qemu"
marker="$diagnostic_dir/plasma-session-ready"
user_log="$diagnostic_dir/user-session-diagnostics.log"
serial_device="/dev/ttyS0"

# This desktop entry is shipped with the live image, but must be a no-op on
# physical computers. Only a virtual machine with a serial device is tested.
if ! systemd-detect-virt --quiet --vm 2>/dev/null || [ ! -c "$serial_device" ]; then
    exit 0
fi

deadline=$(( $(date +%s) + 180 ))

# XDG autostart can run before the Plasma shell has finished starting.
# Require both the process and its well-known session D-Bus name.
while [ "$(date +%s)" -lt "$deadline" ]; do
    if pgrep -u "$(id -u)" -x plasmashell >/dev/null 2>&1 &&
        busctl --user --no-pager status org.kde.plasmashell >/dev/null 2>&1; then
        # Give the shell time to complete its first render before collecting evidence.
        sleep 10
        umask 077
        {
            printf '%s\n' '=== BLACKSTAR QEMU user-session diagnostics ==='
            date --iso-8601=ns
            printf 'uptime='
            cat /proc/uptime
            printf 'uid=%s user=%s\n' "$(id -u)" "$(id -un)"
            printf 'DISPLAY=%s\n' "$(printenv DISPLAY || echo '<unset>')"
            printf 'WAYLAND_DISPLAY=%s\n' "$(printenv WAYLAND_DISPLAY || echo '<unset>')"
            printf 'XDG_SESSION_TYPE=%s\n' "$(printenv XDG_SESSION_TYPE || echo '<unset>')"
            printf 'XDG_CURRENT_DESKTOP=%s\n' "$(printenv XDG_CURRENT_DESKTOP || echo '<unset>')"
            printf 'XDG_SESSION_ID=%s\n' "$(printenv XDG_SESSION_ID || echo '<unset>')"
            echo '--- Plasma/KWin process snapshot ---'
            ps -u "$(id -un)" -o pid,ppid,stat,comm --sort=pid || true
            echo '--- KDE session bus names ---'
            if command -v busctl >/dev/null 2>&1; then
                busctl --user --no-pager list 2>&1 | grep -Ei 'org\.kde|plasma|kwin' || true
            else
                echo 'busctl unavailable'
            fi
            echo '--- user journal (last 250 entries, monotonic timestamps) ---'
            if command -v journalctl >/dev/null 2>&1; then
                journalctl --user --boot --no-pager --output=short-monotonic --lines=250 || true
            else
                echo 'journalctl unavailable'
            fi
        } >"$user_log" 2>&1
        chmod 0600 "$user_log"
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

case "${1:-}" in
    --snapshot-only) emit_ready=false ;;
    --session-ready) emit_ready=true ;;
    *) echo "Uso: $0 --snapshot-only|--session-ready" >&2; exit 2 ;;
esac

serial_device="/dev/ttyS0"
diagnostic_dir="/run/blackstar-qemu"
user_log="$diagnostic_dir/user-session-diagnostics.log"

[ -c "$serial_device" ] || exit 1
exec >>"$serial_device" 2>&1

printf '%s\n' 'BLACKSTAR_QEMU_DIAGNOSTICS_BEGIN'
printf '%s\n' '=== BLACKSTAR QEMU system diagnostics ==='
date --iso-8601=ns
printf 'uptime='
cat /proc/uptime
echo '--- kernel and boot command line ---'
uname -a
cat /proc/cmdline
echo '--- failed systemd units ---'
systemctl --failed --no-pager --full || true
echo '--- display manager journal (SDDM/display-manager, monotonic timestamps) ---'
journalctl --boot --no-pager --output=short-monotonic --lines=200 \
    -u sddm.service -u display-manager.service || true
echo '--- system journal (last 300 entries, monotonic timestamps) ---'
journalctl --boot --no-pager --output=short-monotonic --lines=300 || true
echo '--- graphics/kernel warnings (monotonic timestamps) ---'
journalctl --boot --kernel --no-pager --output=short-monotonic |
    grep -Ei 'segfault|llvmpipe|drm|amdgpu|i915|gpu|general protection|trap|fault' || true
echo '--- relevant process snapshot ---'
ps -eo pid,ppid,user,stat,comm --sort=pid |
    grep -Ei '(^[[:space:]]*PID|sddm|Xorg|Xwayland|kwin|plasmashell|llvmpipe)' || true
echo '--- coredump index ---'
if command -v coredumpctl >/dev/null 2>&1; then
    coredumpctl --no-pager list || true
else
    echo 'coredumpctl unavailable; systemd-coredump is not installed in this image.'
fi
echo '--- user-session diagnostics collected inside Plasma ---'
if [ -s "$user_log" ]; then
    cat "$user_log"
else
    echo 'User-session diagnostics file is absent or empty.'
fi
printf '%s\n' 'BLACKSTAR_QEMU_DIAGNOSTICS_END'

# The host watches for this line. Emit it only after all diagnostic output
# has reached the serial log, so QEMU is not stopped while evidence is written.
if [ "$emit_ready" = true ]; then
    printf '%s\n' 'BLACKSTAR_QEMU_PLASMA_SESSION_READY'
fi
EOF
chmod 0755 "$EMIT_HELPER"

cat >"$TMPFILES" <<'EOF'
d /run/blackstar-qemu 1777 root root -
EOF
chmod 0644 "$TMPFILES"

cat >"$SERVICE" <<'EOF'
[Unit]
Description=BLACKSTAR QEMU diagnostic Plasma session readiness
ConditionVirtualization=vm
ConditionPathExists=/dev/ttyS0
Wants=blackstar-qemu-diagnostics.service
After=blackstar-qemu-diagnostics.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/libexec/blackstar-qemu-emit-plasma-session --session-ready
TimeoutStartSec=45s
EOF
chmod 0644 "$SERVICE"

cat >"$DIAGNOSTICS_SERVICE" <<'EOF'
[Unit]
Description=BLACKSTAR QEMU diagnostic snapshot before Plasma readiness
ConditionVirtualization=vm
ConditionPathExists=/dev/ttyS0
ConditionPathExists=!/run/blackstar-qemu/plasma-session-ready

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/libexec/blackstar-qemu-emit-plasma-session --snapshot-only
TimeoutStartSec=45s
EOF
chmod 0644 "$DIAGNOSTICS_SERVICE"

cat >"$DIAGNOSTICS_TIMER" <<'EOF'
[Unit]
Description=Capture BLACKSTAR QEMU guest diagnostics before the boot-test timeout
ConditionVirtualization=vm
ConditionPathExists=/dev/ttyS0

[Timer]
OnBootSec=120s
AccuracySec=1s
Unit=blackstar-qemu-diagnostics.service

[Install]
WantedBy=timers.target
EOF
chmod 0644 "$DIAGNOSTICS_TIMER"

cat >"$PATH_UNIT" <<'EOF'
[Unit]
Description=Watch for the BLACKSTAR QEMU diagnostic Plasma session marker
ConditionVirtualization=vm
ConditionPathExists=/dev/ttyS0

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
ln -s /usr/lib/systemd/system/blackstar-qemu-diagnostics.timer "$TIMER_LINK"

for path in "$SERVICE" "$DIAGNOSTICS_SERVICE" "$DIAGNOSTICS_TIMER" "$PATH_UNIT" "$TMPFILES" "$AUTOSTART" "$MARKER_HELPER" "$EMIT_HELPER"; do
    [[ -s "$path" ]] || {
        echo "Arquivo de prontidão QEMU não foi criado: $path" >&2
        exit 1
    }
done
[[ -L "$PATH_LINK" ]] || {
    echo "Path unit de prontidão QEMU não foi habilitada em graphical.target." >&2
    exit 1
}
[[ -L "$TIMER_LINK" ]] || {
    echo "Timer de diagnóstico QEMU não foi habilitado em timers.target." >&2
    exit 1
}

echo "Marcador de prontidão Plasma instalado; só atua em VMs com porta serial."
