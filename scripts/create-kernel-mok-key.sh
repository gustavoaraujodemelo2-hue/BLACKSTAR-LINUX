#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$EUID" -eq 0 ]]; then
    echo "Execute como usuário normal, não como root." >&2
    exit 1
fi

command -v openssl >/dev/null 2>&1 || {
    echo "Dependência ausente: openssl" >&2
    exit 1
}

default_dir="${XDG_DATA_HOME:-$HOME/.local/share}/brasil-linux/kernel-signing"
out_dir="${1:-$default_dir}"

if [[ -e "$out_dir" ]]; then
    echo "O destino já existe; não vou sobrescrever: $out_dir" >&2
    exit 1
fi

parent_dir="$(dirname "$out_dir")"
mkdir -p "$parent_dir"
tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/brasil-kernel-mok.XXXXXX")"
pass_file="$tmp_dir/passphrase"

cleanup() {
    rm -rf "$tmp_dir"
}
trap cleanup EXIT

read -r -s -p "Crie uma senha forte para proteger a chave privada: " passphrase
printf '\n'
read -r -s -p "Repita a senha: " passphrase_confirm
printf '\n'

if [[ -z "$passphrase" || "$passphrase" != "$passphrase_confirm" ]]; then
    echo "As senhas estão vazias ou não coincidem." >&2
    unset passphrase passphrase_confirm
    exit 1
fi

printf '%s' "$passphrase" >"$pass_file"
chmod 600 "$pass_file"
unset passphrase passphrase_confirm

echo "Gerando chave RSA de 3072 bits..."
openssl genpkey \
    -algorithm RSA \
    -pkeyopt rsa_keygen_bits:3072 \
    -aes-256-cbc \
    -pass file:"$pass_file" \
    -out "$tmp_dir/private-key.pem"

echo "Gerando certificado X.509 de assinatura..."
openssl req \
    -new \
    -x509 \
    -sha256 \
    -days 3650 \
    -key "$tmp_dir/private-key.pem" \
    -passin file:"$pass_file" \
    -subj "/CN=BRASIL Linux Kernel Secure Boot/" \
    -addext "keyUsage=critical,digitalSignature" \
    -addext "extendedKeyUsage=codeSigning" \
    -addext "basicConstraints=critical,CA:FALSE" \
    -out "$tmp_dir/certificate.pem"

openssl pkey \
    -in "$tmp_dir/private-key.pem" \
    -passin file:"$pass_file" \
    -pubout \
    -out "$tmp_dir/public-from-private.pem"

openssl x509 \
    -in "$tmp_dir/certificate.pem" \
    -pubkey \
    -noout \
    -out "$tmp_dir/public-from-certificate.pem"

if ! cmp -s "$tmp_dir/public-from-private.pem" "$tmp_dir/public-from-certificate.pem"; then
    echo "A chave privada e o certificado não correspondem." >&2
    exit 1
fi

cat "$tmp_dir/private-key.pem" "$tmp_dir/certificate.pem" >"$tmp_dir/kernel-signing.pem"
openssl x509 \
    -in "$tmp_dir/certificate.pem" \
    -outform DER \
    -out "$tmp_dir/kernel-signing.der"

mkdir -m 700 "$out_dir"
install -m 600 "$tmp_dir/kernel-signing.pem" "$out_dir/kernel-signing.pem"
install -m 644 "$tmp_dir/certificate.pem" "$out_dir/kernel-signing-certificate.pem"
install -m 644 "$tmp_dir/kernel-signing.der" "$out_dir/kernel-signing.der"

echo
echo "Chave criada em: $out_dir"
echo "Arquivo privado combinado: $out_dir/kernel-signing.pem"
echo "Certificado público DER:    $out_dir/kernel-signing.der"
echo
openssl x509 -in "$out_dir/kernel-signing-certificate.pem" -noout -subject -fingerprint -sha256
echo
echo "Cadastre estes dois GitHub Actions repository secrets:"
echo "  KERNEL_MOK_SIGNING_PEM  = conteúdo de kernel-signing.pem"
echo "  KERNEL_MOK_PASSPHRASE   = a senha que você acabou de criar"
echo
echo "Não envie esses arquivos ou a senha por chat, issue ou commit."
echo "O certificado DER é público; a chave PEM contém a chave privada."
echo "Guarde uma cópia de segurança criptografada dos arquivos fora do repositório."
