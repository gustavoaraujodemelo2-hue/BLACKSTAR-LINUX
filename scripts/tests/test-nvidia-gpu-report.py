#!/usr/bin/env python3
"""Unit tests for the read-only NVIDIA PCI report."""

from __future__ import annotations

import importlib.util
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
MODULE_PATH = ROOT / "scripts" / "blackstar-nvidia-gpu-report.py"
SPEC = importlib.util.spec_from_file_location("blackstar_nvidia_gpu_report", MODULE_PATH)
assert SPEC is not None and SPEC.loader is not None
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


class NvidiaGpuReportTests(unittest.TestCase):
    def test_nouveau_is_reported_without_suggesting_a_switch(self) -> None:
        output = """
0000:01:00.0 VGA compatible controller [0300]: NVIDIA Corporation TU104 [GeForce RTX 2080] [10de:1e87] (rev a1)
        Kernel driver in use: nouveau
        Kernel modules: nouveau, nvidia
"""
        report = MODULE.render_report(output)
        self.assertIn("ID PCI: 10de:1e87", report)
        self.assertIn("nouveau (driver livre do kernel)", report)
        self.assertIn("RESULT: driver-active", report)
        self.assertIn("não sugere troca", report)

    def test_nvidia_module_flavor_is_never_guessed(self) -> None:
        output = """
0000:01:00.0 VGA compatible controller [0300]: NVIDIA Corporation AD102 [GeForce RTX 4090] [10de:2684] (rev a1)
        Kernel driver in use: nvidia
        Kernel modules: nvidia
"""
        report = MODULE.render_report(output)
        self.assertIn("Driver ativo: nvidia", report)
        self.assertIn("Flavor do módulo: não inferido", report)
        self.assertNotIn("módulo proprietário ativo", report)
        self.assertNotIn("módulo aberto ativo", report)

    def test_unbound_nvidia_device_is_reported_without_install_command(self) -> None:
        output = """
0000:02:00.0 3D controller [0302]: NVIDIA Corporation TU106 [GeForce RTX 2060] [10de:1f08] (rev a1)
        Kernel modules: nouveau, nvidia
"""
        report = MODULE.render_report(output)
        self.assertIn("RESULT: driver-unbound", report)
        self.assertIn("Driver ativo: nenhum", report)
        self.assertIn("não instale um driver às cegas", report)
        self.assertNotIn("apt install", report)

    def test_vfio_is_not_reported_as_a_graphics_driver(self) -> None:
        output = """
0000:03:00.0 VGA compatible controller [0300]: NVIDIA Corporation GA102 [GeForce RTX 3080] [10de:2206] (rev a1)
        Kernel driver in use: vfio-pci
        Kernel modules: nouveau, nvidia
"""
        report = MODULE.render_report(output)
        self.assertIn("RESULT: driver-passthrough", report)
        self.assertIn("vfio-pci", report)

    def test_non_nvidia_devices_are_ignored(self) -> None:
        output = """
0000:00:02.0 VGA compatible controller [0300]: Intel Corporation UHD Graphics [8086:9bc8]
        Kernel driver in use: i915

0000:03:00.0 VGA compatible controller [0300]: Advanced Micro Devices, Inc. [AMD/ATI] Navi 23 [1002:73ff]
        Kernel driver in use: amdgpu
"""
        self.assertEqual(
            MODULE.render_report(output),
            "Nenhuma GPU NVIDIA detectada no inventário PCI.",
        )

    def test_hybrid_system_reports_each_nvidia_controller(self) -> None:
        output = """
0000:00:02.0 VGA compatible controller [0300]: Intel Corporation UHD Graphics [8086:9bc8]
        Kernel driver in use: i915

0000:01:00.0 VGA compatible controller [0300]: NVIDIA Corporation TU104 [10de:1e87]
        Kernel driver in use: nouveau

0000:02:00.0 3D controller [0302]: NVIDIA Corporation GA104 [10de:2484]
        Kernel driver in use: nvidia
"""
        report = MODULE.render_report(output)
        self.assertIn("GPU NVIDIA 1:", report)
        self.assertIn("GPU NVIDIA 2:", report)
        self.assertEqual(report.count("RESULT: driver-active"), 2)

    def test_adjacent_lspci_devices_without_blank_lines(self) -> None:
        output = """0000:00:00.0 Host bridge [0600]: Intel Corporation Device [8086:1234]
0000:00:02.0 VGA compatible controller [0300]: Intel Corporation UHD Graphics [8086:9bc8]
        Kernel driver in use: i915
        Kernel modules: i915
0000:01:00.0 VGA compatible controller [0300]: NVIDIA Corporation TU104 [10de:1e87] (rev a1)
        Subsystem: NVIDIA Corporation Device [10de:12ab]
        Kernel driver in use: nouveau
        Kernel modules: nouveau, nvidia
0000:02:00.0 3D controller [0302]: NVIDIA Corporation GA104 [10de:2484] (rev a1)
        Kernel driver in use: nvidia
        Kernel modules: nvidia
0000:03:00.0 Ethernet controller [0200]: Intel Corporation Device [8086:abcd]
        Kernel driver in use: e1000e
"""
        devices = MODULE.parse_nvidia_devices(output)
        self.assertEqual([device["pci_id"] for device in devices], ["10de:1e87", "10de:2484"])
        self.assertEqual([device["driver"] for device in devices], ["nouveau", "nvidia"])
        report = MODULE.render_report(output)
        self.assertIn("GPU NVIDIA 1:", report)
        self.assertIn("GPU NVIDIA 2:", report)
        self.assertIn("Flavor do módulo: não inferido", report)

    def test_grep_context_separator_does_not_break_device_parsing(self) -> None:
        output = """0000:01:00.0 VGA compatible controller [0300]: NVIDIA Corporation TU104 [10de:1e87]
        Kernel driver in use: nouveau
--
0000:02:00.0 3D controller [0302]: NVIDIA Corporation GA104 [10de:2484]
        Kernel driver in use: nvidia
"""
        devices = MODULE.parse_nvidia_devices(output)
        self.assertEqual(len(devices), 2)
        self.assertEqual(devices[1]["driver"], "nvidia")

    def test_pci_addresses_without_domain_are_supported(self) -> None:
        output = """01:00.0 VGA compatible controller [0300]: NVIDIA Corporation TU104 [10de:1e87]
        Kernel driver in use: nouveau
02:00.0 3D controller [0302]: NVIDIA Corporation GA104 [10de:2484]
        Kernel driver in use: nvidia
"""
        devices = MODULE.parse_nvidia_devices(output)
        self.assertEqual(len(devices), 2)
        self.assertEqual(devices[0]["pci_id"], "10de:1e87")
        self.assertEqual(devices[1]["pci_id"], "10de:2484")

    def test_malformed_and_empty_output_are_safe(self) -> None:
        self.assertEqual(
            MODULE.render_report(""),
            "Nenhuma GPU NVIDIA detectada no inventário PCI.",
        )
        self.assertEqual(
            MODULE.render_report("NVIDIA GPU present, PCI ID unknown"),
            "Nenhuma GPU NVIDIA detectada no inventário PCI.",
        )


if __name__ == "__main__":
    unittest.main()
