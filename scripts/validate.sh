#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

bash -n scripts/build-iso.sh
python3 - <<'PY'
from pathlib import Path
required = [
    "README.md", "ROADMAP.md", "docs/ARCHITECTURE.md",
    "docs/BUILDING.md", "docs/SECURITY.md",
    "build/packages/base.list.chroot",
]
missing = [p for p in required if not Path(p).is_file()]
if missing:
    raise SystemExit("Arquivos obrigatórios ausentes: " + ", ".join(missing))
print("Validação estrutural básica aprovada.")
PY
