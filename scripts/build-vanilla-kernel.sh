#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

KERNEL_VERSION="${1:-6.18.71}"
EXPECTED_GREG_FINGERPRINT="647F28654894E3BD457199BE38DBBDC86092693E"
KERNEL_MOK_SIGNING_PEM_FILE="${KERNEL_MOK_SIGNING_PEM_FILE:?KERNEL_MOK_SIGNING_PEM_FILE não definido}"
KERNEL_MOK_PASSPHRASE="${KERNEL_MOK_PASSPHRASE:?KERNEL_MOK_PASSPHRASE não definido}"
WORK_ROOT="${RUNNER_TEMP:-${TMPDIR:-/tmp}}/brasil-vanilla-kernel"
ARTIFACT_DIR="${GITHUB_WORKSPACE:-$PWD}/kernel-artifacts"
BUILD_JOBS="${KERNEL_BUILD_JOBS:-2}"

if [[ ! "$KERNEL_VERSION" =~ ^6\.18\.[0-9]+$ ]]; then
    echo "Versão inválida. Informe uma versão da série 6.18, por exemplo 6.18.71." >&2
    exit 2
fi

if [[ ! -r "$KERNEL_MOK_SIGNING_PEM_FILE" ]]; then
    echo "Arquivo de assinatura MOK não está legível." >&2
    exit 1
fi

command -v apt-get >/dev/null 2>&1 || {
    echo "Dependência ausente: apt-get" >&2
    exit 1
}

rm -rf "$WORK_ROOT" "$ARTIFACT_DIR"
mkdir -p "$WORK_ROOT" "$ARTIFACT_DIR"
chmod 700 "$WORK_ROOT"
export KBUILD_SIGN_PIN="$KERNEL_MOK_PASSPHRASE"
export DEBIAN_FRONTEND=noninteractive

cleanup_signing_material() {
    rm -f "$WORK_ROOT/kernel-signing.key" "$WORK_ROOT/kernel-signing.crt"
    if [[ -n "${SOURCE_DIR:-}" ]]; then
        rm -f "$SOURCE_DIR/certs/signing_key.pem"
    fi
    unset KBUILD_SIGN_PIN KERNEL_MOK_PASSPHRASE
}
trap cleanup_signing_material EXIT

SOURCE_BASE="https://cdn.kernel.org/pub/linux/kernel/v6.x"
SOURCE_ARCHIVE="linux-${KERNEL_VERSION}.tar.xz"
SOURCE_SIGNATURE="linux-${KERNEL_VERSION}.tar.sign"
GNUPGHOME="$WORK_ROOT/gnupg"
mkdir -m 700 "$GNUPGHOME"
export GNUPGHOME

echo "== Instalando dependências de compilação Debian Trixie =="
apt-get update
apt-get install -y --no-install-recommends \
    bc \
    bison \
    build-essential \
    ca-certificates \
    cpio \
    curl \
    debhelper \
    dirmngr \
    dpkg-dev \
    dwarves \
    fakeroot \
    flex \
    gawk \
    gnupg \
    kmod \
    libdw-dev \
    libelf-dev \
    libncurses-dev \
    libssl-dev \
    make \
    openssl \
    python3 \
    rsync \
    sbsigntool \
    xz-utils \
    zstd

echo "== Verificando as dependências instaladas =="
for command_name in apt-get apt-cache curl gpg xz tar make gcc dpkg-deb \
    openssl sbsign sbverify modinfo sha256sum; do
    command -v "$command_name" >/dev/null 2>&1 || {
        echo "Dependência ausente após a instalação: $command_name" >&2
        exit 1
    }
done

echo "== Obtendo a configuração de referência do kernel Debian Trixie =="
apt-get install --download-only -y --no-install-recommends linux-image-amd64
DEBIAN_IMAGE_PACKAGE="$(
    find /var/cache/apt/archives -maxdepth 1 -type f \
        -name 'linux-image-[0-9]*+deb13-amd64_*.deb' -print |
        sort -V | tail -n 1
)"
if [[ -z "$DEBIAN_IMAGE_PACKAGE" ]]; then
    echo "Não foi encontrado o pacote de kernel amd64 de referência do Debian Trixie." >&2
    exit 1
fi

mkdir -p "$WORK_ROOT/debian-reference"
dpkg-deb -x "$DEBIAN_IMAGE_PACKAGE" "$WORK_ROOT/debian-reference"
DEBIAN_CONFIG="$(
    find "$WORK_ROOT/debian-reference/boot" -maxdepth 1 -type f \
        -name 'config-*' -print | sort -V | tail -n 1
)"
if [[ -z "$DEBIAN_CONFIG" ]]; then
    echo "O pacote Debian não contém um arquivo de configuração em /boot." >&2
    exit 1
fi

echo "Configuração de referência: $DEBIAN_CONFIG"
apt-cache policy linux-image-amd64

echo "== Baixando o código-fonte e a assinatura oficial do kernel.org =="
curl --fail --location --retry 5 --retry-all-errors \
    "$SOURCE_BASE/$SOURCE_ARCHIVE" -o "$WORK_ROOT/$SOURCE_ARCHIVE"
curl --fail --location --retry 5 --retry-all-errors \
    "$SOURCE_BASE/$SOURCE_SIGNATURE" -o "$WORK_ROOT/$SOURCE_SIGNATURE"

echo "== Obtendo a chave do mantenedor pelo Web Key Directory =="
gpg --batch --homedir "$GNUPGHOME" --locate-keys gregkh@kernel.org
GREG_FINGERPRINT="$(
    gpg --batch --homedir "$GNUPGHOME" --with-colons \
        --fingerprint gregkh@kernel.org |
        awk -F: '$1 == "fpr" { print toupper($10); exit }'
)"
if [[ "$GREG_FINGERPRINT" != "$EXPECTED_GREG_FINGERPRINT" ]]; then
    echo "Fingerprint inesperado para a chave de Greg Kroah-Hartman: $GREG_FINGERPRINT" >&2
    exit 1
fi

echo "== Verificando a assinatura PGP do tarball oficial =="
set -o pipefail
xz -cd "$WORK_ROOT/$SOURCE_ARCHIVE" |
    gpg --batch --homedir "$GNUPGHOME" --status-fd 1 \
        --verify "$WORK_ROOT/$SOURCE_SIGNATURE" - \
        >"$WORK_ROOT/kernel-source-signature.status" \
        2>"$WORK_ROOT/kernel-source-signature.log"

if ! awk -v expected="$EXPECTED_GREG_FINGERPRINT" \
    '$1 == "[GNUPG:]" && $2 == "VALIDSIG" { for (i = 3; i <= NF; i++) if (toupper($i) == expected) found = 1 } END { exit !found }' \
    "$WORK_ROOT/kernel-source-signature.status"; then
    echo "A assinatura do tarball não foi validada com a chave esperada." >&2
    cat "$WORK_ROOT/kernel-source-signature.log" >&2
    exit 1
fi
cat "$WORK_ROOT/kernel-source-signature.log"

SOURCE_SHA256="$(sha256sum "$WORK_ROOT/$SOURCE_ARCHIVE" | awk '{print $1}')"

echo "== Extraindo o código-fonte verificado =="
tar -xJf "$WORK_ROOT/$SOURCE_ARCHIVE" -C "$WORK_ROOT"
SOURCE_DIR="$WORK_ROOT/linux-${KERNEL_VERSION}"
if [[ ! -d "$SOURCE_DIR" ]]; then
    echo "Diretório do código-fonte não encontrado após extração." >&2
    exit 1
fi

echo "== Preparando a chave de assinatura MOK =="
install -m 600 "$KERNEL_MOK_SIGNING_PEM_FILE" "$SOURCE_DIR/certs/signing_key.pem"
awk '
    /-----BEGIN CERTIFICATE-----/ { in_certificate = 1 }
    in_certificate { print }
    /-----END CERTIFICATE-----/ && in_certificate { exit }
' "$SOURCE_DIR/certs/signing_key.pem" >"$WORK_ROOT/kernel-signing.crt"
test -s "$WORK_ROOT/kernel-signing.crt"

openssl pkey \
    -in "$SOURCE_DIR/certs/signing_key.pem" \
    -passin env:KBUILD_SIGN_PIN \
    -check -noout
openssl pkey \
    -in "$SOURCE_DIR/certs/signing_key.pem" \
    -passin env:KBUILD_SIGN_PIN \
    -pubout -out "$WORK_ROOT/public-from-private.pem"
openssl x509 \
    -in "$WORK_ROOT/kernel-signing.crt" \
    -pubkey -noout -out "$WORK_ROOT/public-from-certificate.pem"
if ! cmp -s "$WORK_ROOT/public-from-private.pem" "$WORK_ROOT/public-from-certificate.pem"; then
    echo "A chave privada não corresponde ao certificado MOK." >&2
    exit 1
fi

openssl pkey \
    -in "$SOURCE_DIR/certs/signing_key.pem" \
    -passin env:KBUILD_SIGN_PIN \
    -out "$WORK_ROOT/kernel-signing.key"
openssl x509 \
    -in "$WORK_ROOT/kernel-signing.crt" \
    -noout -subject
openssl x509 \
    -in "$WORK_ROOT/kernel-signing.crt" \
    -outform DER \
    -out "$ARTIFACT_DIR/brasil-linux-kernel-mok.der"

echo "== Configurando kernel vanilla a partir da configuração Debian =="
cd "$SOURCE_DIR"
cp "$DEBIAN_CONFIG" .config

scripts/config --enable EFI
scripts/config --enable EFI_STUB
scripts/config --enable MODULE_SIG
scripts/config --enable MODULE_SIG_ALL
scripts/config --enable SYSTEM_TRUSTED_KEYRING
scripts/config --enable MODULE_SIG_SHA256
scripts/config --set-str MODULE_SIG_KEY "certs/signing_key.pem"
scripts/config --set-str SYSTEM_TRUSTED_KEYS ""
scripts/config --set-str SYSTEM_REVOCATION_KEYS ""
scripts/config --set-str SYSTEM_BLACKLIST_HASH_LIST ""
scripts/config --set-str LOCALVERSION "-brasil-vanilla"
scripts/config --disable LOCALVERSION_AUTO
scripts/config --disable DEBUG_INFO
scripts/config --disable DEBUG_INFO_DWARF_TOOLCHAIN_DEFAULT
scripts/config --disable DEBUG_INFO_DWARF4
scripts/config --disable DEBUG_INFO_DWARF5
scripts/config --disable DEBUG_INFO_REDUCED
scripts/config --disable DEBUG_INFO_BTF
scripts/config --disable DEBUG_INFO_BTF_MODULES

make olddefconfig

grep -qx 'CONFIG_EFI_STUB=y' .config
grep -qx 'CONFIG_MODULE_SIG=y' .config
grep -qx 'CONFIG_MODULE_SIG_ALL=y' .config
grep -qx 'CONFIG_SYSTEM_TRUSTED_KEYRING=y' .config
grep -qx 'CONFIG_MODULE_SIG_KEY="certs/signing_key.pem"' .config
grep -qx 'CONFIG_MODULE_SIG_SHA256=y' .config

KERNEL_RELEASE="$(make -s kernelrelease)"
if [[ "$KERNEL_RELEASE" != "${KERNEL_VERSION}-brasil-vanilla" ]]; then
    echo "KERNELRELEASE inesperado: $KERNEL_RELEASE" >&2
    exit 1
fi

echo "Kernel release: $KERNEL_RELEASE"
echo "== Compilando pacotes binários Debian =="
KDEB_CHANGELOG_DIST=trixie make -j"$BUILD_JOBS" bindeb-pkg \
    LOCALVERSION=-brasil-vanilla \
    KDEB_PKGVERSION="${KERNEL_VERSION}-1brasil1"

IMAGE_PACKAGE="$(
    find "$WORK_ROOT" -type f \
        -name "linux-image-${KERNEL_RELEASE}_*.deb" -print | head -n 1
)"
if [[ -z "$IMAGE_PACKAGE" ]]; then
    echo "O pacote linux-image esperado não foi gerado." >&2
    find "$WORK_ROOT" -type f -name '*.deb' -print >&2
    exit 1
fi

echo "== Assinando a imagem EFI do kernel =="
IMAGE_STAGE="$WORK_ROOT/image-package"
rm -rf "$IMAGE_STAGE"
mkdir -p "$IMAGE_STAGE"
dpkg-deb --raw-extract "$IMAGE_PACKAGE" "$IMAGE_STAGE"
KERNEL_IMAGE="$IMAGE_STAGE/boot/vmlinuz-${KERNEL_RELEASE}"
if [[ ! -f "$KERNEL_IMAGE" ]]; then
    echo "Imagem de kernel não encontrada em $KERNEL_IMAGE." >&2
    exit 1
fi

sbsign \
    --key "$WORK_ROOT/kernel-signing.key" \
    --cert "$WORK_ROOT/kernel-signing.crt" \
    --output "$WORK_ROOT/vmlinuz-${KERNEL_RELEASE}.signed" \
    "$KERNEL_IMAGE"
install -m "$(stat -c '%a' "$KERNEL_IMAGE")" \
    "$WORK_ROOT/vmlinuz-${KERNEL_RELEASE}.signed" "$KERNEL_IMAGE"
sbverify --cert "$WORK_ROOT/kernel-signing.crt" "$KERNEL_IMAGE"
sbverify --list "$KERNEL_IMAGE"

# Keep the Debian package's integrity manifest synchronized with the signed EFI image.
(
    cd "$IMAGE_STAGE"
    find . -type f ! -path './DEBIAN/*' -print0 |
        LC_ALL=C sort -z |
        xargs -0 -r md5sum |
        sed 's#  \\./#  #' >DEBIAN/md5sums
    md5sum --quiet --check DEBIAN/md5sums
)

echo "== Verificando assinatura de todos os módulos do pacote =="
MODULE_ROOT="$IMAGE_STAGE/lib/modules/${KERNEL_RELEASE}"
if [[ ! -d "$MODULE_ROOT" ]]; then
    echo "Diretório de módulos não encontrado: $MODULE_ROOT" >&2
    exit 1
fi

module_count=0
while IFS= read -r -d '' module_file; do
    signer="$(modinfo -F signer "$module_file" 2>/dev/null || true)"
    if [[ -z "$signer" ]]; then
        echo "Módulo sem assinatura detectado: $module_file" >&2
        exit 1
    fi
    module_count=$((module_count + 1))
done < <(
    find "$MODULE_ROOT" -type f \
        \( -name '*.ko' -o -name '*.ko.xz' -o -name '*.ko.zst' -o -name '*.ko.gz' \) \
        -print0
)

if [[ "$module_count" -eq 0 ]]; then
    echo "Nenhum módulo foi encontrado para verificar." >&2
    exit 1
fi
echo "Módulos verificados: $module_count"

echo "== Recriando o pacote linux-image com a imagem EFI assinada =="
REPACKED_IMAGE="$WORK_ROOT/linux-image-signed.deb"
dpkg-deb --root-owner-group -Zxz -z6 --build "$IMAGE_STAGE" "$REPACKED_IMAGE"
mv "$REPACKED_IMAGE" "$IMAGE_PACKAGE"
dpkg-deb --info "$IMAGE_PACKAGE" >/dev/null

echo "== Montando artefatos e proveniência =="
cp "$SOURCE_DIR/.config" "$ARTIFACT_DIR/kernel-config-${KERNEL_RELEASE}"
cp "$WORK_ROOT/kernel-source-signature.log" "$ARTIFACT_DIR/"
cp "$WORK_ROOT/kernel-source-signature.status" "$ARTIFACT_DIR/"

while IFS= read -r -d '' package_file; do
    cp "$package_file" "$ARTIFACT_DIR/"
done < <(
    find "$WORK_ROOT" -maxdepth 2 -type f -name '*.deb' -print0
)

cat >"$ARTIFACT_DIR/BUILD-MANIFEST.txt" <<EOF
Kernel: $KERNEL_VERSION
Kernel release: $KERNEL_RELEASE
Source: https://cdn.kernel.org/pub/linux/kernel/v6.x/$SOURCE_ARCHIVE
Source SHA-256: $SOURCE_SHA256
Source PGP signer fingerprint: $EXPECTED_GREG_FINGERPRINT
Signing certificate subject: $(openssl x509 -in "$WORK_ROOT/kernel-signing.crt" -noout -subject)
Signing certificate SHA-256:
$(openssl x509 -in "$WORK_ROOT/kernel-signing.crt" -noout -fingerprint -sha256)
Architecture: amd64
Build distribution: Debian Trixie
Base configuration: Debian Trixie linux-image-amd64 package
Module signing: CONFIG_MODULE_SIG_ALL=y, SHA-256
EFI image signing: sbsign, verified by sbverify
Modules verified: $module_count
Local version suffix: -brasil-vanilla
Debug information: disabled to reduce build resource requirements
EOF

cat >"$ARTIFACT_DIR/MOK-ENROLLMENT.txt" <<'EOF'
BRASIL Linux vanilla kernel signing certificate

This directory contains the PUBLIC MOK certificate only.
The private key is not included in the artifact.

Before attempting to boot this kernel on a Secure Boot system:
1. Copy brasil-linux-kernel-mok.der to the target computer.
2. Run: sudo mokutil --import brasil-linux-kernel-mok.der
3. Choose a one-time enrollment password when prompted.
4. Reboot and confirm "Enroll MOK" in MokManager.
5. Enter the one-time enrollment password and reboot.
6. Verify after boot with:
   sudo mokutil --test-key brasil-linux-kernel-mok.der

Install the linux-image package only after the certificate is enrolled.
Keep the previously installed distribution kernel as a fallback.

The package is a locally built Debian-format package, not a Debian-signed
APT repository package. Its EFI kernel image and in-tree modules are signed
with the MOK certificate. Verify SHA256SUMS before installation.
EOF

(
    cd "$ARTIFACT_DIR"
    sha256sum ./*.deb ./*.der ./*.txt ./*.status ./*.log ./kernel-config-* >SHA256SUMS
)

echo "== Resultado final =="
dpkg-deb -f "$ARTIFACT_DIR"/linux-image-"${KERNEL_RELEASE}"_*.deb Package Version Architecture
sha256sum "$ARTIFACT_DIR"/SHA256SUMS
find "$ARTIFACT_DIR" -maxdepth 1 -type f -printf '%f %s bytes\n' | sort
