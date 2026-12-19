#!/usr/bin/env bash
set -Eeuo pipefail

VERSION="1.1"
STAMP="$(date +%Y%m%d-%H%M%S)"
REPORT="${1:-${HOME:-/tmp}/BLACKSTAR-hardware-test-${STAMP}.txt}"
REPORT_DIR="$(dirname "$REPORT")"
mkdir -p "$REPORT_DIR"
if ! touch "$REPORT" 2>/dev/null; then
    REPORT="/tmp/BLACKSTAR-hardware-test-${STAMP}.txt"
fi
exec > >(tee "$REPORT") 2>&1

PASS=0
WARN=0
FAIL=0

pass() {
    PASS=$((PASS + 1))
    printf '[PASS] %s\n' "$*"
}
warn() {
    WARN=$((WARN + 1))
    printf '[WARN] %s\n' "$*"
}
fail() {
    FAIL=$((FAIL + 1))
    printf '[FAIL] %s\n' "$*"
}
section() {
    printf '\n\n========== %s ==========\n' "$*"
}
has() {
    command -v "$1" >/dev/null 2>&1
}

printf 'BLACKSTAR-LINUX - AUTOMATIC HARDWARE TEST\n'
printf 'Suite version: %s\nDate UTC: %s\n' "$VERSION" "$(date -u --iso-8601=seconds)"
printf 'Report: %s\n' "$REPORT"
printf 'Privacy: MAC addresses, serial numbers and machine IDs are not collected.\n'

section "BOOT AND OPERATING SYSTEM"
if [[ -d /sys/firmware/efi ]]; then
    pass "Sistema iniciado em UEFI."
else
    warn "Inicialização Legacy/BIOS detectada (ou UEFI não exposto)."
fi
if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    printf 'Sistema: %s\nVersão: %s\n' "${PRETTY_NAME:-unknown}" "${VERSION_ID:-unknown}"
    [[ "${ID:-}" == debian ]] && pass "Sistema Debian detectado." || warn "Distribuição diferente de Debian."
else
    fail "Não foi possível identificar o sistema operacional."
fi
printf 'Kernel: %s\nArquitetura: %s\n' "$(uname -r)" "$(uname -m)"

section "CPU"
if has lscpu; then
    lscpu | grep -E '^(Architecture|Model name|CPU\(s\)|Thread\(s\) per core|Core\(s\) per socket|Socket\(s\)|CPU max MHz|Virtualization):' || true
    pass "CPU identificada pelo lscpu."
else
    fail "lscpu não está instalado."
fi

section "MEMORY"
if has free; then
    free -h
    pass "Memória RAM consultada."
else
    fail "Não foi possível consultar a memória."
fi

section "GRAPHICS / PCI"
GPU_INFO=""
if has lspci; then
    GPU_INFO="$(lspci -nnk 2>/dev/null | grep -A4 -Ei 'VGA compatible controller|3D controller|Display controller' || true)"
    if [[ -n "$GPU_INFO" ]]; then
        printf '%s\n' "$GPU_INFO"
        pass "Controlador gráfico detectado no barramento PCI."
        if grep -qi 'Kernel driver in use: amdgpu' <<<"$GPU_INFO"; then
            pass "Driver de kernel AMDGPU ativo."
        elif grep -qi 'Kernel driver in use:' <<<"$GPU_INFO"; then
            warn "GPU possui driver de kernel, mas não é AMDGPU."
        else
            warn "Nenhum driver de kernel foi associado à GPU."
        fi
    else
        warn "Nenhum controlador gráfico PCI foi identificado."
    fi
else
    warn "lspci não está instalado; inventário PCI ignorado."
fi

if has glxinfo; then
    if [[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ]]; then
        GLX_OUTPUT="$(timeout 20 glxinfo -B 2>&1 || true)"
        printf '%s\n' "$GLX_OUTPUT" | grep -E 'direct rendering|OpenGL vendor|OpenGL renderer|OpenGL core profile version' || true
        if grep -q 'OpenGL renderer' <<<"$GLX_OUTPUT"; then
            pass "OpenGL respondeu na sessão gráfica."
        else
            warn "OpenGL não respondeu; consulte a seção de diagnóstico."
        fi
    else
        warn "OpenGL não testado: não há sessão gráfica ativa."
    fi
else
    warn "glxinfo não está instalado."
fi

if has vulkaninfo; then
    VULKAN_OUTPUT="$(timeout 25 vulkaninfo --summary 2>&1 || true)"
    printf '%s\n' "$VULKAN_OUTPUT" | grep -E 'GPU id|deviceName|driverName|driverInfo|Vulkan Instance Version' | head -n 30 || true
    if grep -Eqi 'deviceName|GPU id' <<<"$VULKAN_OUTPUT"; then
        pass "Vulkan enumerou pelo menos um dispositivo."
    else
        warn "Vulkan não enumerou dispositivo; confira firmware/Mesa/RADV."
    fi
else
    warn "vulkaninfo não está instalado."
fi

section "AUDIO"
if has aplay; then
    AUDIO_OUTPUT="$(aplay -l 2>&1 || true)"
    printf '%s\n' "$AUDIO_OUTPUT"
    if grep -q '^card [0-9]' <<<"$AUDIO_OUTPUT"; then
        pass "Dispositivo(s) ALSA detectado(s)."
    else
        warn "Nenhuma placa ALSA detectada."
    fi
else
    warn "alsa-utils/aplay não está instalado."
fi
if has pactl; then
    if pactl info 2>&1 | grep -E 'Server Name|Server String'; then
        pass "Servidor de áudio PulseAudio/PipeWire acessível."
    else
        warn "Servidor de áudio não respondeu."
    fi
else
    warn "pactl não está disponível; teste de servidor de áudio ignorado."
fi

section "NETWORK"
if has nmcli; then
    nmcli -t -f DEVICE,TYPE,STATE device status 2>&1 || true
    if nmcli -t -f STATE general 2>/dev/null | grep -q connected; then
        pass "NetworkManager informa conexão ativa."
    else
        warn "NetworkManager não informa conexão ativa."
    fi
else
    warn "NetworkManager/nmcli não está disponível."
fi
if has ping; then
    if timeout 8 ping -4 -c 1 -W 3 1.1.1.1 >/dev/null 2>&1; then
        pass "Conectividade IPv4 externa confirmada."
    else
        warn "Sem resposta IPv4 externa (pode ser bloqueio de rede ou ausência de internet)."
    fi
else
    warn "ping não está instalado; teste externo ignorado."
fi
if getent ahostsv4 deb.debian.org >/dev/null 2>&1; then
    pass "Resolução DNS de deb.debian.org funcionando."
else
    warn "Falha na resolução DNS de deb.debian.org."
fi

section "USB"
if has lsusb; then
    USB_COUNT="$(lsusb 2>/dev/null | wc -l)"
    printf 'Dispositivos USB listados: %s\n' "$USB_COUNT"
    lsusb 2>/dev/null || true
    if [[ "$USB_COUNT" -gt 0 ]]; then
        pass "Barramento USB enumerou dispositivos."
    else
        warn "Nenhum dispositivo USB listado."
    fi
else
    warn "usbutils/lsusb não está instalado."
fi

section "STORAGE"
if has lsblk; then
    lsblk -o NAME,TYPE,SIZE,ROTA,TRAN,FSTYPE,MOUNTPOINTS
    ROOT_SOURCE="$(findmnt -n -o SOURCE / 2>/dev/null || true)"
    ROOT_AVAIL="$(df -hP / 2>/dev/null | awk 'NR==2 {print $4}')"
    printf 'Root source: %s\nEspaço disponível em /: %s\n' "${ROOT_SOURCE:-unknown}" "${ROOT_AVAIL:-unknown}"
    pass "Dispositivos e montagem consultados."
else
    fail "lsblk não está instalado."
fi

section "THERMALS AND POWER"
if has sensors; then
    SENSOR_OUTPUT="$(timeout 10 sensors 2>&1 || true)"
    printf '%s\n' "$SENSOR_OUTPUT"
    if grep -Eq '[0-9]+(\.[0-9]+)?°C|[0-9]+(\.[0-9]+)? degrees' <<<"$SENSOR_OUTPUT"; then
        pass "Leituras de temperatura disponíveis."
    else
        warn "Nenhuma leitura de temperatura encontrada; sensores podem não estar configurados."
    fi
else
    warn "lm-sensors/sensors não está instalado."
fi
if has powerprofilesctl; then
    printf 'Perfil de energia: '
    powerprofilesctl get 2>&1 || true
    pass "Power-profiles-daemon consultado."
else
    warn "power-profiles-daemon não está disponível."
fi
if has zramctl; then
    zramctl 2>&1 || true
fi
if has swapon; then
    swapon --show 2>&1 || true
fi

section "NVME TEMPERATURES"
NVME_SENSOR_FOUND=0
for hwmon in /sys/class/hwmon/hwmon*; do
    [[ -r "$hwmon/name" ]] || continue
    CHIP_NAME="$(<"$hwmon/name")"
    [[ "$CHIP_NAME" == nvme* ]] || continue
    for temp_file in "$hwmon"/temp*_input; do
        [[ -r "$temp_file" ]] || continue
        TEMP_RAW="$(<"$temp_file")"
        [[ "$TEMP_RAW" =~ ^[0-9]+$ ]] || continue
        TEMP_C="$(awk -v value="$TEMP_RAW" 'BEGIN {printf "%.1f", value / 1000}')"
        LABEL_FILE="${temp_file%_input}_label"
        SENSOR_LABEL="$(cat "$LABEL_FILE" 2>/dev/null || basename "$temp_file" _input)"
        printf '%s / %s: %s°C\n' "$CHIP_NAME" "$SENSOR_LABEL" "$TEMP_C"
        NVME_SENSOR_FOUND=1
        if awk -v value="$TEMP_C" 'BEGIN {exit !(value >= 80)}'; then
            warn "Temperatura NVMe muito alta (>= 80°C): $CHIP_NAME / $SENSOR_LABEL."
        elif awk -v value="$TEMP_C" 'BEGIN {exit !(value >= 70)}'; then
            warn "Temperatura NVMe elevada (>= 70°C): $CHIP_NAME / $SENSOR_LABEL."
        fi
    done
done
if ((NVME_SENSOR_FOUND > 0)); then
    pass "Sensores térmicos NVMe consultados."
else
    warn "Nenhum sensor térmico NVMe encontrado via hwmon; leitura específica indisponível."
fi
if has nvme; then
    for device in /dev/nvme[0-9]; do
        [[ -e "$device" ]] || continue
        printf 'Resumo SMART NVMe (%s; sem números de série):\n' "$device"
        timeout 10 nvme smart-log "$device" 2>&1 |
            grep -Ei 'critical_warning|temperature|available_spare|percentage_used|media_errors|num_err_log_entries' || true
    done
elif has smartctl; then
    for device in /dev/nvme[0-9]; do
        [[ -e "$device" ]] || continue
        printf 'Resumo SMART NVMe (%s; sem números de série):\n' "$device"
        timeout 10 smartctl -H -A "$device" 2>&1 |
            grep -Ei 'SMART overall-health|Critical Warning|Temperature:|Temperature Sensor|Available Spare|Percentage Used|Media and Data Integrity Errors|Error Information Log Entries' || true
    done
else
    printf 'nvme-cli/smartmontools não instalados; SMART detalhado ignorado.\n'
fi

section "SYSTEM HEALTH"
if has systemctl; then
    FAILED_UNITS="$(systemctl --failed --no-legend --plain 2>/dev/null | wc -l)"
    printf 'Unidades systemd em falha: %s\n' "$FAILED_UNITS"
    systemctl --failed --no-pager 2>&1 || true
    if [[ "$FAILED_UNITS" -eq 0 ]]; then
        pass "Nenhuma unidade systemd em estado failed."
    else
        warn "Há unidade(s) systemd em estado failed."
    fi
fi
if has journalctl; then
    JOURNAL_ERRORS="$(journalctl -b -p err -o short-iso --no-pager 2>/dev/null || true)"
    ERROR_COUNT="$(printf '%s\n' "$JOURNAL_ERRORS" | grep -c . || true)"
    printf 'Quantidade de entradas de erro no journal deste boot: %s\n' "$ERROR_COUNT"
    if [[ "$ERROR_COUNT" -eq 0 ]]; then
        pass "Journal sem erros de prioridade err neste boot."
    else
        warn "Journal contém erros; exibindo até 30 entradas com dados identificáveis mascarados."
        printf '%s\n' "$JOURNAL_ERRORS" | sed -E \
            -e 's/([[:xdigit:]]{2}:){5}[[:xdigit:]]{2}/[MAC-REDACTED]/gI' \
            -e 's/[[:xdigit:]]{8}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{4}-[[:xdigit:]]{12}/[UUID-REDACTED]/gI' \
            -e 's/[0-9]{1,3}(\.[0-9]{1,3}){3}/[IP-REDACTED]/g' \
            -e 's#/home/[^/[:space:]]+#/home/[USER]#g' |
            awk 'NR <= 30'
        if [[ "$ERROR_COUNT" -gt 30 ]]; then
            printf '... %s entradas adicionais omitidas.\n' "$((ERROR_COUNT - 30))"
        fi
    fi
else
    warn "journalctl não está disponível; diagnóstico do journal ignorado."
fi

section "SHORT CPU AND MEMORY BENCHMARK"
if has sysbench; then
    THREADS="$(getconf _NPROCESSORS_ONLN 2>/dev/null || printf '1')"
    [[ "$THREADS" =~ ^[0-9]+$ ]] || THREADS=1
    ((THREADS > 32)) && THREADS=32
    printf 'CPU threads usados: %s; duração por teste: 5 segundos.\n' "$THREADS"
    if timeout 15 sysbench cpu --threads="$THREADS" --time=5 run; then
        pass "Benchmark curto de CPU concluído."
    else
        warn "Benchmark curto de CPU não foi concluído."
    fi
    if timeout 15 sysbench memory --threads="$THREADS" --memory-block-size=1M --memory-total-size=512M run; then
        pass "Benchmark curto de memória concluído."
    else
        warn "Benchmark curto de memória não foi concluído."
    fi
else
    warn "sysbench não está instalado; benchmarks ignorados."
fi

section "SUMMARY"
printf 'PASS: %s\nWARN: %s\nFAIL: %s\n' "$PASS" "$WARN" "$FAIL"
printf 'Relatório salvo em: %s\n' "$REPORT"
printf '\nEste teste não valida sozinho estabilidade prolongada, qualidade do áudio, suspensão/retomada, desempenho em jogos ou integridade física dos componentes. Não executa testes destrutivos nem altera configurações.\n'
if ((FAIL > 0)); then
    exit 1
fi
exit 0
