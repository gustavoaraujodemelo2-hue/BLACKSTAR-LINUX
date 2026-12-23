#!/usr/bin/env bash
set -Eeuo pipefail

if [[ "$#" -lt 2 || "$#" -gt 3 ]]; then
    echo "Uso: $0 <diretório-isolinux-padrão> <diretório-config-bootloaders> [timeout-em-décimos]" >&2
    exit 2
fi

SOURCE_DIR="$1"
DEST_DIR="$2"
TIMEOUT_TENTHS="${3:-50}"

if [[ ! -d "$SOURCE_DIR" || ! -f "$SOURCE_DIR/isolinux.cfg" ]]; then
    echo "Arquivos padrão do ISOLINUX não encontrados: $SOURCE_DIR" >&2
    exit 1
fi

if [[ ! "$TIMEOUT_TENTHS" =~ ^[1-9][0-9]*$ || "${#TIMEOUT_TENTHS}" -gt 3 ]] || ((10#$TIMEOUT_TENTHS > 600)); then
    echo "Timeout inválido: use um inteiro entre 1 e 600 décimos de segundo." >&2
    exit 2
fi

mkdir -p "$DEST_DIR"
cp -a "$SOURCE_DIR/." "$DEST_DIR/"

CONFIG="$DEST_DIR/isolinux.cfg"
TEMP_CONFIG="$(mktemp "${CONFIG}.XXXXXX")"
trap 'rm -f "$TEMP_CONFIG"' EXIT

if ! awk -v timeout="$TIMEOUT_TENTHS" '
    BEGIN {
        count = 0
    }
    /^[[:space:]]*timeout[[:space:]]+[0-9]+([[:space:]]*(#.*)?)?$/ {
        count++
        if (count > 1) {
            print "Mais de uma diretiva timeout em isolinux.cfg; recusando alteração ambígua." > "/dev/stderr"
            exit 2
        }
        print "timeout " timeout
        next
    }
    {
        print
    }
    END {
        if (count == 0) {
            print "timeout " timeout
        }
    }
' "$CONFIG" >"$TEMP_CONFIG"; then
    echo "Não foi possível configurar o timeout do ISOLINUX." >&2
    exit 1
fi

chmod --reference="$CONFIG" "$TEMP_CONFIG"
mv -f "$TEMP_CONFIG" "$CONFIG"

TIMEOUT_COUNT="$(grep -Eic '^[[:space:]]*timeout[[:space:]]+[0-9]+([[:space:]]*(#.*)?)?$' "$CONFIG" || true)"
if [[ "$TIMEOUT_COUNT" != "1" ]] || ! grep -Eiq "^[[:space:]]*timeout[[:space:]]+$TIMEOUT_TENTHS([[:space:]]*(#.*)?)?$" "$CONFIG"; then
    echo "A verificação final do timeout ISOLINUX falhou." >&2
    exit 1
fi

echo "Timeout ISOLINUX diagnóstico configurado para $TIMEOUT_TENTHS décimos de segundo."
