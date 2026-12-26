#!/usr/bin/env bash
set -Eeuo pipefail
umask 077

DURATION="${1:-15}"
THREADS="${2:-$(nproc)}"
if [[ ! "$DURATION" =~ ^[0-9]+$ || "$DURATION" -lt 5 || "$DURATION" -gt 300 ]]; then
    echo "Duration must be 5..300 seconds." >&2
    exit 2
fi
if [[ ! "$THREADS" =~ ^[0-9]+$ || "$THREADS" -lt 1 || "$THREADS" -gt 256 ]]; then
    echo "Threads must be 1..256." >&2
    exit 2
fi
if ! command -v sysbench >/dev/null; then
    echo "Install sysbench first." >&2
    exit 1
fi

OUT="${BLACKSTAR_BENCHMARK_DIR:-$PWD/blackstar-benchmarks}"
mkdir -p "$OUT"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"
REPORT="$OUT/benchmark-$STAMP.txt"
set -o noclobber
if ! exec {REPORT_FD}>"$REPORT"; then
    set +o noclobber
    echo "Refusing existing or unsafe benchmark report: $REPORT" >&2
    exit 1
fi
set +o noclobber
exec > >(tee "/proc/$BASHPID/fd/$REPORT_FD") 2>&1

echo "BRASIL Linux benchmark report"
echo "UTC: $STAMP"
echo "Kernel: $(uname -r)"
echo "CPU threads: $THREADS"
echo "Duration per test: $DURATION seconds"
echo "sysbench: $(sysbench --version)"
echo "Local measurements only; compare baseline and tuned runs under identical conditions."

echo
echo "===== CPU ====="
sysbench cpu --threads="$THREADS" --time="$DURATION" run
echo
echo "===== MEMORY READ ====="
sysbench memory --memory-block-size=1M --memory-total-size=0 --memory-oper=read --threads="$THREADS" --time="$DURATION" run
echo
echo "===== MEMORY WRITE ====="
sysbench memory --memory-block-size=1M --memory-total-size=0 --memory-oper=write --threads="$THREADS" --time="$DURATION" run
echo
echo "Report: $(basename "$REPORT")"
