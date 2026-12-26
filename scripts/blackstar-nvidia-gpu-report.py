#!/usr/bin/env python3
"""Read-only NVIDIA GPU driver inventory from lspci -nnk output.

This module never installs packages, loads modules, changes configuration,
or guesses the NVIDIA kernel-module flavor from the module name.
"""

from __future__ import annotations

import re
import sys

DISPLAY_RE = re.compile(
    r"\b(?:VGA compatible controller|3D controller|Display controller)\b",
    re.IGNORECASE,
)
PCI_ID_RE = re.compile(r"\[([0-9a-f]{4}):([0-9a-f]{4})\]", re.IGNORECASE)
DRIVER_RE = re.compile(r"^\s*Kernel driver in use:\s*(\S+)\s*$", re.MULTILINE)
MODULES_RE = re.compile(r"^\s*Kernel modules:\s*(.+?)\s*$", re.MULTILINE)


DEVICE_HEADER_RE = re.compile(
    r"^(?:[0-9a-f]{4}:)?[0-9a-f]{2}:[0-9a-f]{2}\\.[0-7]\\s+",
    re.IGNORECASE,
)


def parse_device_blocks(pci_output: str) -> list[str]:
    """Split lspci output by PCI BDF headers, not by optional blank lines."""
    blocks: list[str] = []
    current: list[str] = []

    for line in pci_output.splitlines():
        if DEVICE_HEADER_RE.match(line):
            if current:
                blocks.append("\\n".join(current))
            current = [line]
        elif line.strip() == "--":
            # grep -A may insert this between matching context groups.
            continue
        elif current:
            current.append(line)

    if current:
        blocks.append("\\n".join(current))

    return blocks


def parse_nvidia_devices(pci_output: str) -> list[dict[str, str]]:
    """Return NVIDIA display controllers found in lspci -nnk text."""
    devices: list[dict[str, str]] = []

    for block in parse_device_blocks(pci_output):
        lines = block.splitlines()
        if not lines:
            continue

        header = lines[0].strip()
        if not DISPLAY_RE.search(header):
            continue

        pci_ids = PCI_ID_RE.findall(header)
        nvidia_id = next(
            (
                (vendor.lower(), device.lower())
                for vendor, device in pci_ids
                if vendor.lower() == "10de"
            ),
            None,
        )
        if nvidia_id is None:
            continue

        driver_match = DRIVER_RE.search(block)
        modules_match = MODULES_RE.search(block)
        driver = driver_match.group(1).lower() if driver_match else ""
        modules = modules_match.group(1).strip() if modules_match else ""

        if driver == "vfio-pci":
            result = "driver-passthrough"
        elif driver:
            result = "driver-active"
        else:
            result = "driver-unbound"

        devices.append(
            {
                "header": header,
                "pci_id": f"{nvidia_id[0]}:{nvidia_id[1]}",
                "driver": driver,
                "modules": modules,
                "result": result,
            }
        )

    return devices


def render_report(pci_output: str) -> str:
    """Render a conservative Portuguese report without changing the system."""
    devices = parse_nvidia_devices(pci_output)
    if not devices:
        return "Nenhuma GPU NVIDIA detectada no inventário PCI."

    output: list[str] = []
    for index, device in enumerate(devices, start=1):
        if len(devices) > 1:
            output.append(f"GPU NVIDIA {index}:")
        else:
            output.append("GPU NVIDIA:")
        output.append(f"  Modelo/dispositivo: {device['header']}")
        output.append(f"  ID PCI: {device['pci_id']}")

        if device["driver"] == "nouveau":
            output.append("  Driver ativo: nouveau (driver livre do kernel).")
            output.append("  RESULT: driver-active")
            output.append("  Orientação: Nouveau já está ativo; este relatório não sugere troca.")
        elif device["driver"] == "nvidia":
            output.append("  Driver ativo: nvidia.")
            output.append("  Flavor do módulo: não inferido apenas pelo nome do módulo.")
            output.append("  RESULT: driver-active")
            output.append(
                "  Orientação: confirme pacote, ramo e metadados do módulo antes de recomendar alterações."
            )
        elif device["result"] == "driver-passthrough":
            output.append("  Driver ativo: vfio-pci (dispositivo reservado para passthrough).")
            output.append("  RESULT: driver-passthrough")
            output.append("  Orientação: o dispositivo não está ligado a um driver gráfico do host.")
        elif device["driver"]:
            output.append(f"  Driver ativo: {device['driver']}.")
            output.append("  RESULT: driver-active")
            output.append(
                "  Orientação: driver detectado; compatibilidade NVIDIA não é inferida automaticamente."
            )
        else:
            output.append("  Driver ativo: nenhum.")
            if device["modules"]:
                output.append(f"  Módulos candidatos anunciados pelo PCI: {device['modules']}.")
            output.append("  RESULT: driver-unbound")
            output.append(
                "  Orientação: não instale um driver às cegas; confira o ID PCI, ramo compatível, "
                "kernel, Secure Boot e recuperação."
            )

        output.append("")

    return "\n".join(output).rstrip()


def main() -> int:
    report = render_report(sys.stdin.read())
    print(report)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
