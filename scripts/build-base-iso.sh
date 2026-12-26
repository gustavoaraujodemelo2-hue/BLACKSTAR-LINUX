#!/usr/bin/env bash
set -Eeuo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
INSTALLER_PROFILE="${BLACKSTAR_INSTALLER_PROFILE:-none}"
QEMU_DIAGNOSTIC="${BLACKSTAR_QEMU_DIAGNOSTIC:-false}"
LIVE_BOOT_APPEND="boot=live components"

case "$QEMU_DIAGNOSTIC" in
true | false) ;;
*)
    echo "Valor inválido para BLACKSTAR_QEMU_DIAGNOSTIC: $QEMU_DIAGNOSTIC (use true ou false)." >&2
    exit 2
    ;;
esac

case "$INSTALLER_PROFILE:$QEMU_DIAGNOSTIC" in
none:false)
    WORK="$ROOT/.build-base-work"
    OUT="$ROOT/build-output"
    ISO_NAME="brasil-linux-base-amd64-experimental.iso"
    ;;
calamares:false)
    WORK="$ROOT/.build-calamares-work"
    OUT="$ROOT/build-output-calamares"
    ISO_NAME="brasil-linux-calamares-installer-prototype-amd64.iso"
    ;;
none:true)
    WORK="$ROOT/.build-qemu-diagnostic-work"
    OUT="$ROOT/build-output-qemu-diagnostic"
    ISO_NAME="brasil-linux-qemu-diagnostic-amd64.iso"
    ;;
calamares:true)
    WORK="$ROOT/.build-calamares-qemu-diagnostic-work"
    OUT="$ROOT/build-output-calamares-qemu-diagnostic"
    ISO_NAME="brasil-linux-calamares-qemu-diagnostic-amd64.iso"
    ;;
*)
    echo "Perfil de instalador inválido: $INSTALLER_PROFILE (opções: none, calamares)." >&2
    exit 2
    ;;
esac

if [[ "$QEMU_DIAGNOSTIC" == "true" ]]; then
    LIVE_BOOT_APPEND+=" console=ttyS0,115200 console=tty0"
fi

if [[ "$EUID" -ne 0 ]]; then
    echo "Execute como root: sudo bash scripts/build-base-iso.sh" >&2
    exit 1
fi

for cmd in lb xorriso debootstrap sha256sum chroot dpkg-query dpkg-deb; do
    command -v "$cmd" >/dev/null || {
        echo "Dependência ausente: $cmd" >&2
        exit 1
    }
done

rm -rf "$WORK"
mkdir -p "$WORK" "$OUT" "$OUT/provenance"
rm -f "$OUT/$ISO_NAME" "$OUT/SHA256SUMS"
: >"$OUT/build-base.log"
exec > >(tee -a "$OUT/build-base.log") 2>&1

cd "$WORK"

echo "Perfil de instalador selecionado: $INSTALLER_PROFILE"
echo "Build diagnóstico QEMU: $QEMU_DIAGNOSTIC"
echo "Configurando live-build para Debian Trixie amd64..."
lb config noauto --ignore-system-defaults \
    --mode debian \
    --distribution trixie \
    --architectures amd64 \
    --binary-images iso-hybrid \
    --debian-installer false \
    --archive-areas "main contrib non-free non-free-firmware" \
    --apt-recommends true \
    --apt-secure true \
    --apt-options "--yes -o APT::Update::Error-Mode=any -o Acquire::Retries=5 -o Acquire::https::Timeout=30 -o Acquire::https::CAInfo=/etc/ssl/certs/ca-certificates.crt" \
    --apt-source-archives true \
    --security true \
    --mirror-chroot-security "https://cloudfront.debian.net/debian-security/" \
    --mirror-binary-security "https://cloudfront.debian.net/debian-security/" \
    --checksums sha256 \
    --firmware-chroot true \
    --iso-application "BRASIL Linux" \
    --iso-volume "BRASIL_LINUX" \
    --bootappend-live "$LIVE_BOOT_APPEND"

if [[ "$QEMU_DIAGNOSTIC" == "true" ]]; then
    bash "$ROOT/scripts/configure-qemu-diagnostic-bootloader.sh" \
        "/usr/share/live/build/bootloaders/isolinux" \
        "$WORK/config/bootloaders/isolinux" 50
fi

mkdir -p config/package-lists
cp "$ROOT/build/packages/base-live.list.chroot" config/package-lists/blackstar-base.list.chroot
cp "$ROOT/build/packages/desktop.list.chroot" config/package-lists/blackstar-desktop.list.chroot
cp "$ROOT/build/packages/amd.list.chroot" config/package-lists/blackstar-amd.list.chroot

mkdir -p config/includes.chroot/usr/local/bin config/includes.chroot/usr/share/applications
if [[ "$INSTALLER_PROFILE" == "calamares" ]]; then
    cp "$ROOT/build/packages/installer-calamares.list.chroot" config/package-lists/blackstar-installer.list.chroot
    install -m 0644 "$ROOT/build/includes.chroot/usr/share/applications/calamares-install-debian.desktop" config/includes.chroot/usr/share/applications/calamares-install-debian.desktop
fi
install -m 0755 "$ROOT/scripts/blackstar-test.sh" config/includes.chroot/usr/local/bin/blackstar-test
install -m 0755 "$ROOT/scripts/blackstar-hw-audit.sh" config/includes.chroot/usr/local/bin/blackstar-hw-audit
install -m 0644 "$ROOT/scripts/blackstar-redact.py" config/includes.chroot/usr/local/bin/blackstar-redact.py
install -m 0755 "$ROOT/scripts/blackstar-bug-report.py" config/includes.chroot/usr/local/bin/blackstar-bug-report
install -m 0644 "$ROOT/build/includes.chroot/usr/share/applications/blackstar-bug-report.desktop" config/includes.chroot/usr/share/applications/blackstar-bug-report.desktop
install -m 0755 "$ROOT/scripts/blackstar-mr9a-audit.sh" config/includes.chroot/usr/local/bin/blackstar-mr9a-audit
install -m 0644 "$ROOT/build/includes.chroot/usr/share/applications/blackstar-mr9a-audit.desktop" config/includes.chroot/usr/share/applications/blackstar-mr9a-audit.desktop
install -m 0644 "$ROOT/build/includes.chroot/usr/share/applications/blackstar-test.desktop" config/includes.chroot/usr/share/applications/blackstar-test.desktop

echo "Preparando o pacote de identidade da distribuição BRASIL..."
BRASIL_RELEASE_PACKAGE_DIR="$WORK/brasil-release-package"
BRASIL_RELEASE_PACKAGE_NAME="brasil-release_1.0.0_all.deb"
mkdir -p "$BRASIL_RELEASE_PACKAGE_DIR/DEBIAN" "$BRASIL_RELEASE_PACKAGE_DIR/usr/lib" config/packages.chroot
install -m 0644 "$ROOT/build/brasil-release/control" "$BRASIL_RELEASE_PACKAGE_DIR/DEBIAN/control"
install -m 0755 "$ROOT/build/brasil-release/preinst" "$BRASIL_RELEASE_PACKAGE_DIR/DEBIAN/preinst"
install -m 0755 "$ROOT/build/brasil-release/postrm" "$BRASIL_RELEASE_PACKAGE_DIR/DEBIAN/postrm"
install -m 0644 "$ROOT/build/brasil-release/os-release" "$BRASIL_RELEASE_PACKAGE_DIR/usr/lib/os-release"
dpkg-deb --build --root-owner-group "$BRASIL_RELEASE_PACKAGE_DIR" "config/packages.chroot/$BRASIL_RELEASE_PACKAGE_NAME" >/dev/null

echo "Validando configuração persistida do live-build..."
grep -Eq '^LB_SECURITY="true"$' config/chroot || {
    echo "ERRO: LB_SECURITY não está habilitado em config/chroot." >&2
    exit 1
}
grep -Eq '^LB_APT_SECURE="true"$' config/common || {
    echo "ERRO: verificação de assinaturas APT não está habilitada." >&2
    exit 1
}
grep -Fq 'LB_MIRROR_CHROOT_SECURITY="https://cloudfront.debian.net/debian-security/"' config/bootstrap || {
    echo "ERRO: mirror de segurança do chroot não corresponde ao Debian Trixie." >&2
    exit 1
}
grep -Fq 'LB_MIRROR_BINARY_SECURITY="https://cloudfront.debian.net/debian-security/"' config/bootstrap || {
    echo "ERRO: mirror de segurança da imagem final não corresponde ao Debian Trixie." >&2
    exit 1
}

lb config --dump >"$OUT/live-build-config.txt"

echo "Executando o bootstrap Debian Trixie..."
lb bootstrap

CA_BUNDLE="/etc/ssl/certs/ca-certificates.crt"
if [[ ! -s "$CA_BUNDLE" ]]; then
    echo "ERRO: o bundle CA atualizado não está disponível no ambiente Debian externo." >&2
    exit 1
fi

echo "Preparando o bundle CA antes do primeiro APT interno do live-build..."
for bootstrap_root in "$WORK/chroot" "$WORK/cache/bootstrap"; do
    if [[ -d "$bootstrap_root" ]]; then
        install -D -m 0644 "$CA_BUNDLE" "$bootstrap_root/etc/ssl/certs/ca-certificates.crt"
        cmp -s "$CA_BUNDLE" "$bootstrap_root/etc/ssl/certs/ca-certificates.crt" || {
            echo "ERRO: o bundle CA não foi copiado corretamente para $bootstrap_root." >&2
            exit 1
        }
        echo "Bundle CA instalado e conferido em $bootstrap_root."
    fi
done

if [[ ! -s "$WORK/chroot/etc/ssl/certs/ca-certificates.crt" ]]; then
    echo "ERRO: bundle CA ausente do chroot que será configurado." >&2
    exit 1
fi
if [[ -d "$WORK/cache/bootstrap" ]] && [[ ! -s "$WORK/cache/bootstrap/etc/ssl/certs/ca-certificates.crt" ]]; then
    echo "ERRO: bundle CA ausente do cache bootstrap que pode ser reutilizado na fase binary." >&2
    exit 1
fi

echo "Construindo o sistema live com as etapas oficiais do live-build..."
lb chroot
lb installer

echo "Criando o snapshot final do sistema live com live-build..."
lb binary_chroot

LIVE_ROOT="$WORK/chroot/chroot"
LIVE_ROOT_APT="$LIVE_ROOT/etc/apt"
LIVE_APT_SOURCES_DIR="$LIVE_ROOT_APT/sources.list.d"
LIVE_DEBIAN_KEYRING="$LIVE_ROOT/usr/share/keyrings/debian-archive-keyring.pgp"
LIVE_VENDOR_OS_RELEASE="$LIVE_ROOT/usr/lib/os-release"
LIVE_OS_RELEASE="$LIVE_ROOT/etc/os-release"
LIVE_DEBIAN_VERSION_FILE="$LIVE_ROOT/etc/debian_version"
LIVE_TIMESYNCD_WANTS="$LIVE_ROOT/etc/systemd/system/sysinit.target.wants/systemd-timesyncd.service"
LIVE_SYSTEMCTL="$LIVE_ROOT/usr/bin/systemctl"

echo "Aplicando a identidade BRASIL aos metadados da mídia live..."
sh "$ROOT/scripts/configure-brasil-live-os-release.sh" "$LIVE_ROOT"

echo "Verificando a identidade BRASIL Linux e a preservação do arquivo Debian..."
BRASIL_RELEASE_STATUS="$(chroot "$LIVE_ROOT" /usr/bin/dpkg-query -W -f='${Status}' brasil-release 2>/dev/null || true)"
if [[ "$BRASIL_RELEASE_STATUS" != "install ok installed" ]] ||
    [[ ! -s "$LIVE_VENDOR_OS_RELEASE" ]] ||
    [[ ! -s "$LIVE_ROOT/usr/lib/os-release.debian" ]] ||
    [[ ! -f "$LIVE_OS_RELEASE" ]] ||
    [[ -L "$LIVE_OS_RELEASE" ]] ||
    ! grep -Fqx 'NAME="BRASIL Linux"' "$LIVE_VENDOR_OS_RELEASE" ||
    ! grep -Fqx 'ID=brasil' "$LIVE_VENDOR_OS_RELEASE" ||
    ! grep -Fqx 'ID_LIKE=debian' "$LIVE_VENDOR_OS_RELEASE" ||
    ! grep -Fqx 'BRASIL_BASE_ID=debian' "$LIVE_VENDOR_OS_RELEASE" ||
    ! grep -Fqx 'BRASIL_BASE_VERSION=13' "$LIVE_VENDOR_OS_RELEASE" ||
    ! grep -Fqx 'BRASIL_BASE_CODENAME=trixie' "$LIVE_VENDOR_OS_RELEASE" ||
    ! grep -Fqx 'NAME="BRASIL Linux"' "$LIVE_OS_RELEASE" ||
    ! grep -Fqx 'ID=brasil' "$LIVE_OS_RELEASE" ||
    ! grep -Fqx 'IMAGE_ID=live' "$LIVE_OS_RELEASE" ||
    ! grep -Eq '^BUILD_ID=[A-Za-z0-9._+-]+
echo "Instalando verificador de prontidão Plasma (inativo em hardware físico)..."
bash "$ROOT/scripts/configure-qemu-diagnostic-readiness.sh" "$LIVE_ROOT"

echo "Habilitando a sincronização automática de horário no snapshot final..."
TIMESYNCD_STATUS="$(chroot "$LIVE_ROOT" /usr/bin/dpkg-query -W -f='${Status}' systemd-timesyncd 2>/dev/null || true)"
if [[ "$TIMESYNCD_STATUS" != "install ok installed" ]]; then
    echo "ERRO: systemd-timesyncd não está instalado corretamente no snapshot final." >&2
    exit 1
fi
if [[ ! -x "$LIVE_SYSTEMCTL" ]]; then
    echo "ERRO: systemctl não está disponível no snapshot final." >&2
    exit 1
fi
# The build runs in a minimal bootstrap chroot without systemctl. Use the
# systemctl binary and libraries from the target root in offline mode.
chroot "$LIVE_ROOT" /usr/bin/systemctl --root=/ enable systemd-timesyncd.service
if [[ ! -L "$LIVE_TIMESYNCD_WANTS" ]] ||
    [[ "$(readlink "$LIVE_TIMESYNCD_WANTS")" != "/usr/lib/systemd/system/systemd-timesyncd.service" ]] ||
    ! chroot "$LIVE_ROOT" /usr/bin/systemctl --root=/ is-enabled systemd-timesyncd.service >/dev/null; then
    echo "ERRO: systemd-timesyncd não ficou habilitado em sysinit.target." >&2
    exit 1
fi

if [[ "$INSTALLER_PROFILE" == "calamares" ]]; then
    CALAMARES_SOURCES_HELPER="/usr/share/calamares/helpers/calamares-sources-final"
    CALAMARES_SOURCES_DISTRIBUTION="${CALAMARES_SOURCES_HELPER}.debian"
    echo "Aplicando a integração APT Deb822 específica do Calamares..."
    if [[ ! -x "$LIVE_ROOT$CALAMARES_SOURCES_HELPER" ]] ||
        [[ -e "$LIVE_ROOT$CALAMARES_SOURCES_DISTRIBUTION" ]]; then
        echo "ERRO: helper Debian do Calamares ausente ou já possui uma diversion inesperada." >&2
        exit 1
    fi
    chroot "$LIVE_ROOT" /usr/bin/dpkg-divert --local --add --rename --divert "$CALAMARES_SOURCES_DISTRIBUTION" "$CALAMARES_SOURCES_HELPER"
    install -D -m 0755 "$ROOT/build/installer/calamares-sources-final" "$LIVE_ROOT$CALAMARES_SOURCES_HELPER"
    if [[ ! -x "$LIVE_ROOT$CALAMARES_SOURCES_HELPER" ]] ||
        [[ ! -s "$LIVE_ROOT$CALAMARES_SOURCES_DISTRIBUTION" ]] ||
        ! chroot "$LIVE_ROOT" /usr/bin/dpkg-divert --list "$CALAMARES_SOURCES_HELPER" | grep -Fq "$CALAMARES_SOURCES_DISTRIBUTION"; then
        echo "ERRO: a substituição registrada do helper APT Calamares não foi validada." >&2
        exit 1
    fi
fi

echo "Configurando as fontes APT Deb822 diretamente no snapshot final..."
if [[ ! -s "$LIVE_DEBIAN_KEYRING" ]]; then
    echo "ERRO: chaveiro oficial debian-archive-keyring ausente do snapshot live." >&2
    exit 1
fi
mkdir -p "$LIVE_APT_SOURCES_DIR"
rm -f "$LIVE_ROOT_APT/sources.list"
find "$LIVE_APT_SOURCES_DIR" -maxdepth 1 -type f \( -name '*.list' -o -name '*.sources' \) -delete
cat >"$LIVE_APT_SOURCES_DIR/debian.sources" <<'EOF'
Types: deb deb-src
URIs: https://deb.debian.org/debian/
Suites: trixie trixie-updates
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp

Types: deb deb-src
URIs: https://cloudfront.debian.net/debian-security/
Suites: trixie-security
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp
EOF
chmod 0644 "$LIVE_APT_SOURCES_DIR/debian.sources"

echo "Verificando identidade BRASIL e fontes APT no snapshot que será usado na ISO..."
if [[ ! -s "$LIVE_OS_RELEASE" ]] ||
    ! grep -Fqx 'ID=brasil' "$LIVE_OS_RELEASE" ||
    ! grep -Fqx 'ID_LIKE=debian' "$LIVE_OS_RELEASE" ||
    ! grep -Fqx 'BRASIL_BASE_ID=debian' "$LIVE_OS_RELEASE" ||
    ! grep -Fqx 'BRASIL_BASE_VERSION=13' "$LIVE_OS_RELEASE" ||
    ! grep -Fqx 'BRASIL_BASE_CODENAME=trixie' "$LIVE_OS_RELEASE" ||
    [[ ! -s "$LIVE_DEBIAN_VERSION_FILE" ]]; then
    echo "ERRO: o snapshot não corresponde ao BRASIL Linux baseado em Debian 13 Trixie." >&2
    cat "$LIVE_OS_RELEASE" 2>/dev/null || true
    cat "$LIVE_DEBIAN_VERSION_FILE" 2>/dev/null || true
    exit 1
fi
DEBIAN_VERSION="$(tr -d '\r\n' <"$LIVE_DEBIAN_VERSION_FILE")"
if [[ ! "$DEBIAN_VERSION" =~ ^13(\.[0-9]+)?$ ]]; then
    echo "ERRO: versão Debian inesperada no snapshot: $DEBIAN_VERSION" >&2
    exit 1
fi

if [[ ! -d "$LIVE_ROOT" ]] ||
    [[ -e "$LIVE_ROOT_APT/sources.list" ]] ||
    [[ ! -s "$LIVE_APT_SOURCES_DIR/debian.sources" ]] ||
    [[ ! -s "$LIVE_DEBIAN_KEYRING" ]] ||
    ! grep -Fqx 'Types: deb deb-src' "$LIVE_APT_SOURCES_DIR/debian.sources" ||
    ! grep -Fqx 'URIs: https://deb.debian.org/debian/' "$LIVE_APT_SOURCES_DIR/debian.sources" ||
    ! grep -Fqx 'Suites: trixie trixie-updates' "$LIVE_APT_SOURCES_DIR/debian.sources" ||
    ! grep -Fqx 'URIs: https://cloudfront.debian.net/debian-security/' "$LIVE_APT_SOURCES_DIR/debian.sources" ||
    ! grep -Fqx 'Suites: trixie-security' "$LIVE_APT_SOURCES_DIR/debian.sources" ||
    ! grep -Fqx 'Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp' "$LIVE_APT_SOURCES_DIR/debian.sources" ||
    find "$LIVE_APT_SOURCES_DIR" -maxdepth 1 -type f \( -name '*.list' -o -name '*.sources' \) ! -name 'debian.sources' -print -quit | grep -q .; then
    echo "ERRO: o snapshot final não contém somente as fontes APT deb822 esperadas para Debian Trixie." >&2
    find "$LIVE_ROOT_APT" -maxdepth 3 -type f -print 2>/dev/null || true
    exit 1
fi

echo "Registrando proveniência e inventário exato de pacotes do snapshot live..."
{
    printf 'build_utc='
    date -u +'%Y-%m-%dT%H:%M:%SZ'
    printf 'installer_profile=%s\n' "$INSTALLER_PROFILE"
    printf 'qemu_diagnostic=%s\n' "$QEMU_DIAGNOSTIC"
    printf 'architecture='
    dpkg --print-architecture
    printf 'debian_version=%s\n' "$DEBIAN_VERSION"
    printf 'os_id='
    sed -n 's/^ID=//p' "$LIVE_OS_RELEASE"
    printf 'os_id_like='
    sed -n 's/^ID_LIKE=//p' "$LIVE_OS_RELEASE"
    printf 'debian_base_id='
    sed -n 's/^BRASIL_BASE_ID=//p' "$LIVE_OS_RELEASE"
    printf 'debian_base_version='
    sed -n 's/^BRASIL_BASE_VERSION=//p' "$LIVE_OS_RELEASE"
    printf 'debian_base_codename='
    sed -n 's/^BRASIL_BASE_CODENAME=//p' "$LIVE_OS_RELEASE"
    printf 'base-files_version='
    chroot "$LIVE_ROOT" /usr/bin/dpkg-query -W -f='${Version}\n' base-files
    printf 'live_build='
    lb --version | head -n 1
    printf 'debootstrap='
    debootstrap --version 2>&1 | head -n 1
    printf 'xorriso='
    xorriso -version 2>&1 | head -n 1
} >"$OUT/provenance/build-environment.txt"
chroot "$LIVE_ROOT" /usr/bin/dpkg-query -W -f='${binary:Package}\t${Version}\t${Architecture}\n' | LC_ALL=C sort >"$OUT/provenance/package-manifest.tsv"
rm -rf "$OUT/provenance/apt-sources-chroot"
cp -a "$LIVE_ROOT_APT" "$OUT/provenance/apt-sources-chroot"
test -s "$OUT/provenance/package-manifest.tsv"
test -s "$OUT/provenance/build-environment.txt"
test -s "$OUT/provenance/apt-sources-chroot/sources.list.d/debian.sources"

echo "Gerando a imagem a partir do snapshot já conferido..."
lb binary
lb source

iso="$(find "$WORK" -maxdepth 1 -type f -name '*.iso' -print -quit)"
if [[ -z "$iso" ]]; then
    echo "ERRO: build terminou sem arquivo ISO." >&2
    exit 1
fi

install -m 0644 "$iso" "$OUT/$ISO_NAME"
(
    cd "$OUT"
    sha256sum "$ISO_NAME" >SHA256SUMS
)

echo "Build e verificações de repositório concluídos."
ls -lh "$OUT/$ISO_NAME" "$OUT/SHA256SUMS"
cat "$OUT/SHA256SUMS"
 "$LIVE_OS_RELEASE" ||
    ! grep -Fqx 'NAME="Debian GNU/Linux"' "$LIVE_ROOT/usr/lib/os-release.debian" ||
    ! chroot "$LIVE_ROOT" /usr/bin/dpkg-divert --list /usr/lib/os-release | grep -Fq 'diversion of /usr/lib/os-release to /usr/lib/os-release.debian by brasil-release'; then
    echo "ERRO: a identidade BRASIL não foi instalada com a diversion Debian esperada." >&2
    cat "$LIVE_OS_RELEASE" 2>/dev/null || true
    cat "$LIVE_VENDOR_OS_RELEASE" 2>/dev/null || true
    chroot "$LIVE_ROOT" /usr/bin/dpkg-divert --list /usr/lib/os-release 2>/dev/null || true
    exit 1
fi

echo "Instalando verificador de prontidão Plasma (inativo em hardware físico)..."
bash "$ROOT/scripts/configure-qemu-diagnostic-readiness.sh" "$LIVE_ROOT"

echo "Habilitando a sincronização automática de horário no snapshot final..."
TIMESYNCD_STATUS="$(chroot "$LIVE_ROOT" /usr/bin/dpkg-query -W -f='${Status}' systemd-timesyncd 2>/dev/null || true)"
if [[ "$TIMESYNCD_STATUS" != "install ok installed" ]]; then
    echo "ERRO: systemd-timesyncd não está instalado corretamente no snapshot final." >&2
    exit 1
fi
if [[ ! -x "$LIVE_SYSTEMCTL" ]]; then
    echo "ERRO: systemctl não está disponível no snapshot final." >&2
    exit 1
fi
# The build runs in a minimal bootstrap chroot without systemctl. Use the
# systemctl binary and libraries from the target root in offline mode.
chroot "$LIVE_ROOT" /usr/bin/systemctl --root=/ enable systemd-timesyncd.service
if [[ ! -L "$LIVE_TIMESYNCD_WANTS" ]] ||
    [[ "$(readlink "$LIVE_TIMESYNCD_WANTS")" != "/usr/lib/systemd/system/systemd-timesyncd.service" ]] ||
    ! chroot "$LIVE_ROOT" /usr/bin/systemctl --root=/ is-enabled systemd-timesyncd.service >/dev/null; then
    echo "ERRO: systemd-timesyncd não ficou habilitado em sysinit.target." >&2
    exit 1
fi

if [[ "$INSTALLER_PROFILE" == "calamares" ]]; then
    CALAMARES_SOURCES_HELPER="/usr/share/calamares/helpers/calamares-sources-final"
    CALAMARES_SOURCES_DISTRIBUTION="${CALAMARES_SOURCES_HELPER}.debian"
    echo "Aplicando a integração APT Deb822 específica do Calamares..."
    if [[ ! -x "$LIVE_ROOT$CALAMARES_SOURCES_HELPER" ]] ||
        [[ -e "$LIVE_ROOT$CALAMARES_SOURCES_DISTRIBUTION" ]]; then
        echo "ERRO: helper Debian do Calamares ausente ou já possui uma diversion inesperada." >&2
        exit 1
    fi
    chroot "$LIVE_ROOT" /usr/bin/dpkg-divert --local --add --rename --divert "$CALAMARES_SOURCES_DISTRIBUTION" "$CALAMARES_SOURCES_HELPER"
    install -D -m 0755 "$ROOT/build/installer/calamares-sources-final" "$LIVE_ROOT$CALAMARES_SOURCES_HELPER"
    if [[ ! -x "$LIVE_ROOT$CALAMARES_SOURCES_HELPER" ]] ||
        [[ ! -s "$LIVE_ROOT$CALAMARES_SOURCES_DISTRIBUTION" ]] ||
        ! chroot "$LIVE_ROOT" /usr/bin/dpkg-divert --list "$CALAMARES_SOURCES_HELPER" | grep -Fq "$CALAMARES_SOURCES_DISTRIBUTION"; then
        echo "ERRO: a substituição registrada do helper APT Calamares não foi validada." >&2
        exit 1
    fi
fi

echo "Configurando as fontes APT Deb822 diretamente no snapshot final..."
if [[ ! -s "$LIVE_DEBIAN_KEYRING" ]]; then
    echo "ERRO: chaveiro oficial debian-archive-keyring ausente do snapshot live." >&2
    exit 1
fi
mkdir -p "$LIVE_APT_SOURCES_DIR"
rm -f "$LIVE_ROOT_APT/sources.list"
find "$LIVE_APT_SOURCES_DIR" -maxdepth 1 -type f \( -name '*.list' -o -name '*.sources' \) -delete
cat >"$LIVE_APT_SOURCES_DIR/debian.sources" <<'EOF'
Types: deb deb-src
URIs: https://deb.debian.org/debian/
Suites: trixie trixie-updates
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp

Types: deb deb-src
URIs: https://cloudfront.debian.net/debian-security/
Suites: trixie-security
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp
EOF
chmod 0644 "$LIVE_APT_SOURCES_DIR/debian.sources"

echo "Verificando identidade BRASIL e fontes APT no snapshot que será usado na ISO..."
if [[ ! -s "$LIVE_OS_RELEASE" ]] ||
    ! grep -Fqx 'ID=brasil' "$LIVE_OS_RELEASE" ||
    ! grep -Fqx 'ID_LIKE=debian' "$LIVE_OS_RELEASE" ||
    ! grep -Fqx 'BRASIL_BASE_ID=debian' "$LIVE_OS_RELEASE" ||
    ! grep -Fqx 'BRASIL_BASE_VERSION=13' "$LIVE_OS_RELEASE" ||
    ! grep -Fqx 'BRASIL_BASE_CODENAME=trixie' "$LIVE_OS_RELEASE" ||
    [[ ! -s "$LIVE_DEBIAN_VERSION_FILE" ]]; then
    echo "ERRO: o snapshot não corresponde ao BRASIL Linux baseado em Debian 13 Trixie." >&2
    cat "$LIVE_OS_RELEASE" 2>/dev/null || true
    cat "$LIVE_DEBIAN_VERSION_FILE" 2>/dev/null || true
    exit 1
fi
DEBIAN_VERSION="$(tr -d '\r\n' <"$LIVE_DEBIAN_VERSION_FILE")"
if [[ ! "$DEBIAN_VERSION" =~ ^13(\.[0-9]+)?$ ]]; then
    echo "ERRO: versão Debian inesperada no snapshot: $DEBIAN_VERSION" >&2
    exit 1
fi

if [[ ! -d "$LIVE_ROOT" ]] ||
    [[ -e "$LIVE_ROOT_APT/sources.list" ]] ||
    [[ ! -s "$LIVE_APT_SOURCES_DIR/debian.sources" ]] ||
    [[ ! -s "$LIVE_DEBIAN_KEYRING" ]] ||
    ! grep -Fqx 'Types: deb deb-src' "$LIVE_APT_SOURCES_DIR/debian.sources" ||
    ! grep -Fqx 'URIs: https://deb.debian.org/debian/' "$LIVE_APT_SOURCES_DIR/debian.sources" ||
    ! grep -Fqx 'Suites: trixie trixie-updates' "$LIVE_APT_SOURCES_DIR/debian.sources" ||
    ! grep -Fqx 'URIs: https://cloudfront.debian.net/debian-security/' "$LIVE_APT_SOURCES_DIR/debian.sources" ||
    ! grep -Fqx 'Suites: trixie-security' "$LIVE_APT_SOURCES_DIR/debian.sources" ||
    ! grep -Fqx 'Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp' "$LIVE_APT_SOURCES_DIR/debian.sources" ||
    find "$LIVE_APT_SOURCES_DIR" -maxdepth 1 -type f \( -name '*.list' -o -name '*.sources' \) ! -name 'debian.sources' -print -quit | grep -q .; then
    echo "ERRO: o snapshot final não contém somente as fontes APT deb822 esperadas para Debian Trixie." >&2
    find "$LIVE_ROOT_APT" -maxdepth 3 -type f -print 2>/dev/null || true
    exit 1
fi

echo "Registrando proveniência e inventário exato de pacotes do snapshot live..."
{
    printf 'build_utc='
    date -u +'%Y-%m-%dT%H:%M:%SZ'
    printf 'installer_profile=%s\n' "$INSTALLER_PROFILE"
    printf 'qemu_diagnostic=%s\n' "$QEMU_DIAGNOSTIC"
    printf 'architecture='
    dpkg --print-architecture
    printf 'debian_version=%s\n' "$DEBIAN_VERSION"
    printf 'os_id='
    sed -n 's/^ID=//p' "$LIVE_OS_RELEASE"
    printf 'os_id_like='
    sed -n 's/^ID_LIKE=//p' "$LIVE_OS_RELEASE"
    printf 'debian_base_id='
    sed -n 's/^BRASIL_BASE_ID=//p' "$LIVE_OS_RELEASE"
    printf 'debian_base_version='
    sed -n 's/^BRASIL_BASE_VERSION=//p' "$LIVE_OS_RELEASE"
    printf 'debian_base_codename='
    sed -n 's/^BRASIL_BASE_CODENAME=//p' "$LIVE_OS_RELEASE"
    printf 'base-files_version='
    chroot "$LIVE_ROOT" /usr/bin/dpkg-query -W -f='${Version}\n' base-files
    printf 'live_build='
    lb --version | head -n 1
    printf 'debootstrap='
    debootstrap --version 2>&1 | head -n 1
    printf 'xorriso='
    xorriso -version 2>&1 | head -n 1
} >"$OUT/provenance/build-environment.txt"
chroot "$LIVE_ROOT" /usr/bin/dpkg-query -W -f='${binary:Package}\t${Version}\t${Architecture}\n' | LC_ALL=C sort >"$OUT/provenance/package-manifest.tsv"
rm -rf "$OUT/provenance/apt-sources-chroot"
cp -a "$LIVE_ROOT_APT" "$OUT/provenance/apt-sources-chroot"
test -s "$OUT/provenance/package-manifest.tsv"
test -s "$OUT/provenance/build-environment.txt"
test -s "$OUT/provenance/apt-sources-chroot/sources.list.d/debian.sources"

echo "Gerando a imagem a partir do snapshot já conferido..."
lb binary
lb source

iso="$(find "$WORK" -maxdepth 1 -type f -name '*.iso' -print -quit)"
if [[ -z "$iso" ]]; then
    echo "ERRO: build terminou sem arquivo ISO." >&2
    exit 1
fi

install -m 0644 "$iso" "$OUT/$ISO_NAME"
(
    cd "$OUT"
    sha256sum "$ISO_NAME" >SHA256SUMS
)

echo "Build e verificações de repositório concluídos."
ls -lh "$OUT/$ISO_NAME" "$OUT/SHA256SUMS"
cat "$OUT/SHA256SUMS"
