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


class T495DefaultPolicyTests(unittest.TestCase):
    def make_supported_sysfs(self, root: Path) -> Path:
        dmi = root / "class/dmi/id"
        dmi.mkdir(parents=True)
        (dmi / "sys_vendor").write_text("LENOVO")
        (dmi / "product_name").write_text("20NKS35T00")
        pci = root / "bus/pci/devices/0000:06:00.0"
        pci.mkdir(parents=True)
        (pci / "vendor").write_text("0x1002")
        (pci / "device").write_text("0x15d8")
        (pci / "power_dpm_force_performance_level").write_text("auto")
        driver = root / "bus/pci/drivers/amdgpu"
        driver.mkdir(parents=True)
        (pci / "driver").symlink_to(driver)
        return root

    def test_first_boot_enables_action_only_for_matching_t495(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            sysfs = self.make_supported_sysfs(root / "sys")
            state_dir = root / "var/lib/brasil-linux"
            outputs = [
                subprocess.CompletedProcess(["powerprofilesctl"], 0, "Action: amdgpu_dpm\nEnabled: False\n", ""),
                subprocess.CompletedProcess(["powerprofilesctl"], 0, "", ""),
                subprocess.CompletedProcess(["powerprofilesctl"], 0, "Action: amdgpu_dpm\nEnabled: True\n", ""),
            ]
            runner = Mock(side_effect=outputs)
            with patch.object(MODULE.shutil, "which", return_value="/usr/bin/powerprofilesctl"):
                result = MODULE.enable_default_if_eligible(sysfs, state_dir, runner=runner)
            self.assertEqual(result, "enabled:20NKS35T00")
            self.assertTrue((state_dir / "t495-amdgpu-dpm-default-applied").is_file())
            self.assertEqual(
                runner.call_args_list[1].args[0][1:],
                ["configure-action", "amdgpu_dpm", "--enable"],
            )

    def test_live_session_does_not_apply_or_create_persistent_marker(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            sysfs = self.make_supported_sysfs(root / "sys")
            state_dir = root / "state"
            live_marker = root / "run/live/medium"
            live_marker.parent.mkdir(parents=True)
            live_marker.touch()
            runner = Mock()
            result = MODULE.enable_default_if_eligible(
                sysfs,
                state_dir,
                runner=runner,
                live_marker=live_marker,
            )
            self.assertEqual(result, "live-session")
            self.assertFalse(state_dir.exists())
            runner.assert_not_called()

    def test_unsupported_model_is_unchanged(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            sysfs = root / "sys"
            dmi = sysfs / "class/dmi/id"
            dmi.mkdir(parents=True)
            (dmi / "sys_vendor").write_text("LENOVO")
            (dmi / "product_name").write_text("20L5S0AB00")
            runner = Mock()
            result = MODULE.enable_default_if_eligible(sysfs, root / "state", runner=runner)
            self.assertEqual(result, "unsupported")
            runner.assert_not_called()

    def test_existing_marker_preserves_later_user_preference(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            sysfs = self.make_supported_sysfs(root / "sys")
            state_dir = root / "state"
            state_dir.mkdir()
            (state_dir / "t495-amdgpu-dpm-default-applied").touch()
            runner = Mock()
            result = MODULE.enable_default_if_eligible(sysfs, state_dir, runner=runner)
            self.assertEqual(result, "already-applied")
            runner.assert_not_called()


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
