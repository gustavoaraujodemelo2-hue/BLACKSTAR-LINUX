#!/usr/bin/env python3
"""Unit tests for the opt-in ThinkPad T495 AMDGPU DPM helper."""

from __future__ import annotations

import importlib.util
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import Mock, patch

ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "scripts/blackstar-t495-power.py"
SPEC = importlib.util.spec_from_file_location("blackstar_t495_power", SCRIPT)
assert SPEC and SPEC.loader
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


class T495DetectionTests(unittest.TestCase):
    def make_sysfs(self, root: Path, product: str = "20NKS35T00", vendor: str = "LENOVO") -> Path:
        dmi = root / "class/dmi/id"
        dmi.mkdir(parents=True)
        (dmi / "sys_vendor").write_text(vendor)
        (dmi / "product_name").write_text(product)
        return root

    def test_accepts_t495_type_20nk(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = self.make_sysfs(Path(tmp), "20NKS35T00")
            self.assertEqual(MODULE.detect_t495(root), ("LENOVO", "20NKS35T00"))

    def test_accepts_t495_type_20nj(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = self.make_sysfs(Path(tmp), "20NJS35T00")
            self.assertEqual(MODULE.detect_t495(root), ("LENOVO", "20NJS35T00"))

    def test_rejects_other_lenovo_model(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = self.make_sysfs(Path(tmp), "20L5S0AB00")
            with self.assertRaises(MODULE.SupportError):
                MODULE.detect_t495(root)

    def test_rejects_non_lenovo(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = self.make_sysfs(Path(tmp), "20NKS35T00", "ACME")
            with self.assertRaises(MODULE.SupportError):
                MODULE.detect_t495(root)

    def test_finds_only_matching_amdgpu_device(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            pci = root / "bus/pci/devices/0000:06:00.0"
            pci.mkdir(parents=True)
            (pci / "vendor").write_text("0x1002")
            (pci / "device").write_text("0x15d8")
            (pci / "power_dpm_force_performance_level").write_text("auto")
            driver = root / "bus/pci/drivers/amdgpu"
            driver.mkdir(parents=True)
            (pci / "driver").symlink_to(driver)
            self.assertEqual(MODULE.find_supported_gpu(root), pci / "power_dpm_force_performance_level")

    def test_rejects_matching_pci_id_without_amdgpu_binding(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            pci = root / "bus/pci/devices/0000:06:00.0"
            pci.mkdir(parents=True)
            (pci / "vendor").write_text("0x1002")
            (pci / "device").write_text("0x15d8")
            (pci / "power_dpm_force_performance_level").write_text("auto")
            with self.assertRaises(MODULE.SupportError):
                MODULE.find_supported_gpu(root)


class PPDActionTests(unittest.TestCase):
    def test_parses_enabled_action(self):
        output = "Action: amdgpu_panel_power\nEnabled: False\n\nAction: amdgpu_dpm\nEnabled: True\n"
        self.assertTrue(MODULE.parse_action_enabled(output))

    def test_parses_disabled_action(self):
        output = "Action: amdgpu_dpm\nEnabled: False\n"
        self.assertFalse(MODULE.parse_action_enabled(output))

    def test_rejects_missing_action(self):
        with self.assertRaises(MODULE.SupportError):
            MODULE.parse_action_enabled("Action: amdgpu_panel_power\nEnabled: False\n")

    def test_configure_uses_ppd_cli_and_verifies_state(self):
        outputs = [
            subprocess.CompletedProcess(["powerprofilesctl", "configure-action"], 0, "", ""),
            subprocess.CompletedProcess(["powerprofilesctl", "list-actions"], 0, "Action: amdgpu_dpm\nEnabled: True\n", ""),
        ]
        runner = Mock(side_effect=outputs)
        with patch.object(MODULE.shutil, "which", return_value="/usr/bin/powerprofilesctl"):
            self.assertTrue(MODULE.configure_action(True, runner=runner))
        self.assertEqual(runner.call_count, 2)
        self.assertEqual(runner.call_args_list[0].args[0][1:], ["configure-action", "amdgpu_dpm", "--enable"])
        self.assertTrue(runner.call_args_list[0].kwargs["check"] is False)

    def test_command_failure_does_not_claim_success(self):
        runner = Mock(return_value=subprocess.CompletedProcess(["powerprofilesctl"], 1, "", "denied"))
        with patch.object(MODULE.shutil, "which", return_value="/usr/bin/powerprofilesctl"):
            with self.assertRaisesRegex(MODULE.SupportError, "denied"):
                MODULE.run_powerprofilesctl(["configure-action", "amdgpu_dpm", "--enable"], runner=runner)


if __name__ == "__main__":
    unittest.main()
