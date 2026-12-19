#!/usr/bin/env bash
set -Eeuo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

bash -n scripts/build-base-iso.sh
python3 - <<'PY'
from pathlib import Path

required = [
    "README.md", "ROADMAP.md", "docs/ARCHITECTURE.md",
    "docs/BUILDING.md", "docs/SECURITY.md", "docs/CHECKLISTS.md",
    "build/packages/base-live.list.chroot",
    "build/packages/desktop.list.chroot",
    ".github/workflows/iso-base.yml",
]
missing = [path for path in required if not Path(path).is_file()]
if missing:
    raise SystemExit("Arquivos obrigatórios ausentes: " + ", ".join(missing))

desktop_packages = {
    line.strip()
    for line in Path("build/packages/desktop.list.chroot").read_text().splitlines()
    if line.strip() and not line.lstrip().startswith("#")
}
expected = {"task-kde-desktop", "sddm", "plasma-workspace", "plasma-desktop"}
missing_packages = expected - desktop_packages
if missing_packages:
    raise SystemExit(
        "Pacotes KDE obrigatórios ausentes: " + ", ".join(sorted(missing_packages))
    )

print("Validação estrutural e manifesto KDE aprovados.")
PY
