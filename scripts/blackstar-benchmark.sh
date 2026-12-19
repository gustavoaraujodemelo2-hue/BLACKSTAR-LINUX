#!/usr/bin/env bash
set -Eeuo pipefail
DURATION="${1:-15}"; THREADS="${2:-$(nproc)}"
[[ "$DURATION" =~ ^[0-9]+$ && "$DURATION" -ge 5 && "$DURATION" -le 300 ]] || { echo "Duration must be 5..300 seconds." >&2; exit 2; }
[[ "$THREADS" =~ ^[0-9]+$ && "$THREADS" -ge 1 && "$THREADS" -le 256 ]] || { echo "Threads must be 1..256." >&2; exit 2; }
command -v sysbench >/dev/null || { echo "Install sysbench first." >&2; exit 1; }
OUT="${BLACKSTAR_BENCHMARK_DIR:-$PWD/blackstar-benchmarks}"; mkdir -p "$OUT"
STAMP="$(date -u +%Y%m%dT%H%M%SZ)"; REPORT="$OUT/benchmark-$STAMP.txt"
exec > >(tee "$REPORT") 2>&1
echo "BLACKSTAR benchmark report"; echo "UTC: $STAMP"; echo "Kernel: $(uname -r)"
echo "CPU threads: $THREADS"; echo "Duration per test: $DURATION seconds"; echo "sysbench: $(sysbench --version)"
echo "Local measurements only; compare baseline and tuned runs under identical conditions."
echo; echo "===== CPU ====="
sysbench cpu --threads="$THREADS" --time="$DURATION" run
echo; echo "===== MEMORY READ ====="
sysbench memory --memory-block-size=1M --memory-total-size=0 --memory-oper=read --threads="$THREADS" --time="$DURATION" run
echo; echo "===== MEMORY WRITE ====="
sysbench memory --memory-block-size=1M --memory-total-size=0 --memory-oper=write --threads="$THREADS" --time="$DURATION" run
echo; echo "Report: $REPORT"
