#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

for command in dpkg-deb grep; do
    command -v "$command" >/dev/null 2>&1 || {
        echo "Dependência ausente para o teste do pacote T495: $command" >&2
        exit 1
    }
done

PACKAGE_ROOT="$TMP/package"
PACKAGE="$TMP/brasil-t495-power_1.0.0_all.deb"
mkdir -p \
    "$PACKAGE_ROOT/DEBIAN" \
    "$PACKAGE_ROOT/usr/libexec" \
    "$PACKAGE_ROOT/usr/lib/systemd/system" \
    "$PACKAGE_ROOT/usr/share/applications"

install -m 0644 "$ROOT/build/brasil-t495-power/control" "$PACKAGE_ROOT/DEBIAN/control"
install -m 0755 "$ROOT/build/brasil-t495-power/postinst" "$PACKAGE_ROOT/DEBIAN/postinst"
install -m 0755 "$ROOT/build/brasil-t495-power/prerm" "$PACKAGE_ROOT/DEBIAN/prerm"
install -m 0755 "$ROOT/build/brasil-t495-power/postrm" "$PACKAGE_ROOT/DEBIAN/postrm"
install -m 0755 "$ROOT/scripts/blackstar-t495-power.py" "$PACKAGE_ROOT/usr/libexec/brasil-t495-power"
install -m 0644 "$ROOT/build/brasil-t495-power/systemd/brasil-t495-amdgpu-dpm-default.service" \
    "$PACKAGE_ROOT/usr/lib/systemd/system/brasil-t495-amdgpu-dpm-default.service"
install -m 0644 "$ROOT/build/brasil-t495-power/desktop/blackstar-t495-power.desktop" \
    "$PACKAGE_ROOT/usr/share/applications/blackstar-t495-power.desktop"

dpkg-deb --build --root-owner-group "$PACKAGE_ROOT" "$PACKAGE" >/dev/null

[[ "$(dpkg-deb -f "$PACKAGE" Package)" == "brasil-t495-power" ]]
[[ "$(dpkg-deb -f "$PACKAGE" Architecture)" == "all" ]]
dpkg-deb -f "$PACKAGE" Depends | grep -Fq "power-profiles-daemon (>= 0.30)"
dpkg-deb -f "$PACKAGE" Depends | grep -Fq "plasma-workspace"
dpkg-deb -f "$PACKAGE" Depends | grep -Fq "kdialog"
dpkg-deb -c "$PACKAGE" | grep -Fq "./usr/libexec/brasil-t495-power"
dpkg-deb -c "$PACKAGE" | grep -Fq "./usr/lib/systemd/system/brasil-t495-amdgpu-dpm-default.service"
dpkg-deb -c "$PACKAGE" | grep -Fq "./usr/share/applications/blackstar-t495-power.desktop"

SERVICE="$PACKAGE_ROOT/usr/lib/systemd/system/brasil-t495-amdgpu-dpm-default.service"
grep -Fq 'Wants=power-profiles-daemon.service' "$SERVICE"
grep -Fq 'After=power-profiles-daemon.service' "$SERVICE"
grep -Fq 'ConditionPathExists=!/var/lib/brasil-linux/t495-amdgpu-dpm-default-applied' "$SERVICE"
grep -Fq 'ExecStart=/usr/libexec/brasil-t495-power --enable-default-if-eligible' "$SERVICE"
grep -Fq 'WantedBy=multi-user.target' "$SERVICE"

grep -Fq 'Exec=/usr/libexec/brasil-t495-power' \
    "$PACKAGE_ROOT/usr/share/applications/blackstar-t495-power.desktop"

# Exercise Debian's service-registration hooks using harmless test doubles.
FAKE_BIN="$TMP/fake-bin"
mkdir -p "$FAKE_BIN"
export T495_FAKE_SYSTEMD_LOG="$TMP/systemd-hooks.log"
cat >"$FAKE_BIN/deb-systemd-helper" <<'SH'
#!/bin/sh
printf 'helper %s\n' "$*" >>"$T495_FAKE_SYSTEMD_LOG"
SH
cat >"$FAKE_BIN/deb-systemd-invoke" <<'SH'
#!/bin/sh
printf 'invoke %s\n' "$*" >>"$T495_FAKE_SYSTEMD_LOG"
SH
chmod 0755 "$FAKE_BIN/deb-systemd-helper" "$FAKE_BIN/deb-systemd-invoke"

PATH="$FAKE_BIN:$PATH" sh "$PACKAGE_ROOT/DEBIAN/postinst" configure
PATH="$FAKE_BIN:$PATH" sh "$PACKAGE_ROOT/DEBIAN/prerm" remove
PATH="$FAKE_BIN:$PATH" sh "$PACKAGE_ROOT/DEBIAN/postrm" remove
PATH="$FAKE_BIN:$PATH" sh "$PACKAGE_ROOT/DEBIAN/postrm" purge

grep -Fq 'helper enable brasil-t495-amdgpu-dpm-default.service' "$T495_FAKE_SYSTEMD_LOG"
grep -Fq 'invoke start brasil-t495-amdgpu-dpm-default.service' "$T495_FAKE_SYSTEMD_LOG"
grep -Fq 'invoke stop brasil-t495-amdgpu-dpm-default.service' "$T495_FAKE_SYSTEMD_LOG"
grep -Fq 'helper disable brasil-t495-amdgpu-dpm-default.service' "$T495_FAKE_SYSTEMD_LOG"
grep -Fq 'helper purge brasil-t495-amdgpu-dpm-default.service' "$T495_FAKE_SYSTEMD_LOG"

echo "Pacote T495: conteúdo, integração KDE, serviço de primeira inicialização e remoção aprovados."
