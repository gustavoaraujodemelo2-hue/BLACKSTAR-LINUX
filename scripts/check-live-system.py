#!/usr/bin/env python3
"""Read-only validation of network and block-storage components in an extracted live rootfs."""
from __future__ import annotations

import argparse
import tempfile
from pathlib import Path


REQUIRED_PACKAGES = {
    "live-boot",
    "live-config",
    "systemd-sysv",
    "network-manager",
    "udev",
    "util-linux",
}
REQUIRED_FILES = (
    "usr/sbin/NetworkManager",
    "usr/bin/lsblk",
    "usr/bin/findmnt",
    "usr/sbin/blkid",
    "usr/bin/udevadm",
    "usr/lib/systemd/systemd-udevd",
)
REQUIRED_UNITS = (
    "NetworkManager.service",
    "systemd-udevd.service",
    "systemd-udev-trigger.service",
)


def installed_packages(status_file: Path) -> set[str]:
    if not status_file.is_file():
        raise ValueError(f"dpkg status ausente: {status_file}")
    installed: set[str] = set()
    for paragraph in status_file.read_text(errors="replace").split("\n\n"):
        fields: dict[str, str] = {}
        for line in paragraph.splitlines():
            if line and not line[0].isspace() and ": " in line:
                key, value = line.split(": ", 1)
                fields[key] = value
        if fields.get("Status") == "install ok installed" and fields.get("Package"):
            installed.add(fields["Package"])
    return installed


def find_unit(root: Path, unit: str) -> Path | None:
    for base in ("usr/lib/systemd/system", "lib/systemd/system"):
        candidate = root / base / unit
        if candidate.exists():
            return candidate
    return None


def validate_root(root: Path) -> list[str]:
    problems: list[str] = []
    try:
        installed = installed_packages(root / "var/lib/dpkg/status")
    except (OSError, ValueError) as exc:
        return [str(exc)]

    missing_packages = sorted(REQUIRED_PACKAGES - installed)
    if missing_packages:
        problems.append("Pacotes ausentes/não instalados: " + ", ".join(missing_packages))

    for relative in REQUIRED_FILES:
        if not (root / relative).exists():
            problems.append(f"Executável/arquivo essencial ausente: /{relative}")

    for unit in REQUIRED_UNITS:
        if find_unit(root, unit) is None:
            problems.append(f"Unit systemd ausente: {unit}")

    # A live image must not ship a stale fstab that pins removable disks by
    # unstable kernel names. Empty/comment-only fstab is valid for live media.
    fstab = root / "etc/fstab"
    if fstab.exists():
        for number, line in enumerate(fstab.read_text(errors="replace").splitlines(), 1):
            stripped = line.strip()
            if not stripped or stripped.startswith("#"):
                continue
            fields = stripped.split()
            if len(fields) >= 2 and fields[0].startswith("/dev/sd") and fields[1] not in {"/", "/boot", "/boot/efi"}:
                problems.append(
                    f"etc/fstab:{number}: entrada de disco por nome instável {fields[0]!r}; "
                    "use UUID/LABEL ou remova a montagem fixa da imagem live"
                )

    return problems


def self_test() -> None:
    with tempfile.TemporaryDirectory() as temp:
        root = Path(temp)
        (root / "var/lib/dpkg").mkdir(parents=True)
        (root / "etc").mkdir()
        (root / "etc/fstab").write_text("# live image: no fixed disks\n")
        (root / "var/lib/dpkg/status").write_text(
            "".join(f"Package: {pkg}\nStatus: install ok installed\nVersion: 1\n\n" for pkg in sorted(REQUIRED_PACKAGES))
        )
        for relative in REQUIRED_FILES:
            path = root / relative
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("# fixture\n")
        for unit in REQUIRED_UNITS:
            path = root / "usr/lib/systemd/system" / unit
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("[Unit]\n")
        assert validate_root(root) == [], validate_root(root)

        (root / "usr/sbin/NetworkManager").unlink()
        (root / "usr/lib/systemd/system/systemd-udevd.service").unlink()
        (root / "etc/fstab").write_text("/dev/sdb1 /data ext4 defaults 0 2\n")
        failures = validate_root(root)
        assert any("NetworkManager" in item for item in failures), failures
        assert any("systemd-udevd.service" in item for item in failures), failures
        assert any("nome instável" in item for item in failures), failures
    print("Self-test de rede/armazenamento: PASS (cenário válido e três falhas negativas).")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--root", type=Path, help="raiz do filesystem live extraído")
    parser.add_argument("--self-test", action="store_true", help="executa fixtures sintéticas")
    args = parser.parse_args()
    if args.self_test:
        self_test()
        return 0
    if args.root is None:
        parser.error("informe --root ou --self-test")
    problems = validate_root(args.root)
    if problems:
        for problem in problems:
            print(f"FAIL: {problem}")
        return 1
    print("PASS: pacotes, executáveis e units de rede/armazenamento presentes; fstab sem fixação instável.")
    print("Limite: verificação estática do rootfs; não testa DHCP, conectividade, detecção física de discos ou montagem real.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
