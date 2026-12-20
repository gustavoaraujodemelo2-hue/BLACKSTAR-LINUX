#!/usr/bin/env python3
"""Fail-closed static validation for Debian APT sources and signature policy."""
from pathlib import Path
import re
import sys

INSECURE_SOURCE = re.compile(
    r"(?:^|[^A-Za-z0-9_-])(?:trusted|allow-insecure|allow-weak|allow-downgrade-to-insecure)"
    r"\s*=\s*(?:yes|true|1)(?:$|[^A-Za-z0-9_-])",
    re.IGNORECASE,
)
INSECURE_DEB822 = re.compile(
    r"(?im)^\s*(?:Trusted|Allow-Insecure|Allow-Weak|Allow-Downgrade-To-Insecure)"
    r"\s*:\s*(?:yes|true|1)\s*$"
)
INSECURE_APT_CONF = re.compile(
    r"(?im)^\s*(?:Acquire::AllowInsecureRepositories|"
    r"Acquire::AllowDowngradeToInsecureRepositories|Acquire::AllowWeakRepositories|"
    r"APT::Get::AllowUnauthenticated)\s+['\"]?(?:true|yes|1)['\"]?\s*;"
)

def active_text(path: Path) -> str:
    return "\n".join(line.split("#", 1)[0] for line in path.read_text(errors="replace").splitlines())

def main() -> int:
    if len(sys.argv) != 2:
        print(f"Usage: {Path(sys.argv[0]).name} SYSTEM_ROOT", file=sys.stderr)
        return 2
    root = Path(sys.argv[1])
    apt = root / "etc/apt"
    keyring_dir = root / "usr/share/keyrings"
    if not apt.is_dir():
        raise SystemExit(f"APT configuration directory missing: {apt}")
    # Debian's archive-keyring package may expose versioned keyring files
    # rather than the historical unversioned debian-archive-keyring.gpg.
    keyrings = sorted(
        path for path in keyring_dir.glob("debian-archive-*.gpg")
        if path.is_file() and path.stat().st_size > 0
    ) if keyring_dir.is_dir() else []
    if not keyrings:
        raise SystemExit(
            f"No non-empty Debian archive keyring found in: {keyring_dir}"
        )

    source_paths = []
    main_sources = apt / "sources.list"
    if main_sources.is_file():
        source_paths.append(main_sources)
    source_dir = apt / "sources.list.d"
    if source_dir.is_dir():
        source_paths.extend(sorted(p for p in source_dir.rglob("*") if p.is_file() and p.suffix in {".list", ".sources"}))
    if not source_paths:
        raise SystemExit("No APT source list files found.")

    active_sources = "\n".join(active_text(path) for path in source_paths)
    if "trixie-security" not in active_sources:
        raise SystemExit("Debian Trixie security suite is absent from active APT sources.")
    if INSECURE_SOURCE.search(active_sources) or INSECURE_DEB822.search(active_sources):
        raise SystemExit("APT source explicitly bypasses repository authentication.")

    config_paths = []
    main_conf = apt / "apt.conf"
    if main_conf.is_file():
        config_paths.append(main_conf)
    conf_dir = apt / "apt.conf.d"
    if conf_dir.is_dir():
        config_paths.extend(sorted(p for p in conf_dir.rglob("*") if p.is_file()))
    active_config = "\n".join(active_text(path) for path in config_paths)
    if INSECURE_APT_CONF.search(active_config):
        raise SystemExit("APT configuration enables unauthenticated or insecure repositories.")

    print("APT source policy passed: trixie-security present; Debian archive key material present; no explicit authentication bypass found.")
    return 0

if __name__ == "__main__":
    raise SystemExit(main())
