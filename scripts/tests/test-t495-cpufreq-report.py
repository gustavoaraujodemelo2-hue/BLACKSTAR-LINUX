#!/usr/bin/env python3
"""Tests for the read-only ThinkPad CPUFreq diagnostics."""

from __future__ import annotations

import importlib.util
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parents[1] / "blackstar-t495-cpufreq-report.py"
SPEC = importlib.util.spec_from_file_location("blackstar_t495_cpufreq_report", SCRIPT)
assert SPEC and SPEC.loader
MODULE = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(MODULE)


class CpuFreqReportTests(unittest.TestCase):
    def setUp(self):
        self.tempdir = tempfile.TemporaryDirectory()
        self.root = Path(self.tempdir.name)

    def tearDown(self):
        self.tempdir.cleanup()

    def write(self, relative: str, value: str) -> Path:
        path = self.root / relative
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(value, encoding="ascii")
        return path

    def test_reports_each_policy_and_available_limits(self):
        policy0 = "devices/system/cpu/cpufreq/policy0/"
        self.write(policy0 + "affected_cpus", "0 1 2 3\n")
        self.write(policy0 + "scaling_driver", "acpi-cpufreq\n")
        self.write(policy0 + "scaling_governor", "schedutil\n")
        self.write(policy0 + "scaling_available_governors", "performance schedutil\n")
        self.write(policy0 + "cpuinfo_min_freq", "1400000\n")
        self.write(policy0 + "cpuinfo_max_freq", "2300000\n")
        self.write(policy0 + "scaling_min_freq", "1400000\n")
        self.write(policy0 + "scaling_max_freq", "2300000\n")
        self.write(policy0 + "scaling_cur_freq", "1800000\n")
        self.write("devices/system/cpu/cpufreq/boost", "1\n")

        report = MODULE.render_report(self.root)
        self.assertIn("CPUFreq policies: 1", report)
        self.assertIn("Scaling driver: acpi-cpufreq", report)
        self.assertIn("Active governor: schedutil", report)
        self.assertIn("Available governors: performance schedutil", report)
        self.assertIn("2300000 kHz (2300 MHz)", report)
        self.assertIn("1800000 kHz (1800 MHz)", report)
        self.assertIn("Frequency boost permission: enabled (hardware may still choose not to boost)", report)
        self.assertIn("not guaranteed to equal the instantaneous hardware clock", report)

    def test_sorts_multiple_policies_numerically(self):
        for name in ("policy10", "policy2", "policy0"):
            self.write(f"devices/system/cpu/cpufreq/{name}/scaling_governor", "schedutil\n")
        report = MODULE.render_report(self.root)
        self.assertLess(report.index("[policy0]"), report.index("[policy2]"))
        self.assertLess(report.index("[policy2]"), report.index("[policy10]"))
        self.assertIn("CPUFreq policies: 3", report)

    def test_reports_missing_global_controls_as_not_exposed(self):
        report = MODULE.render_report(self.root)
        self.assertIn("Frequency boost permission: not exposed", report)
        self.assertIn("AMD P-State status: not exposed", report)
        self.assertIn("ACPI platform profile: not exposed", report)
        self.assertIn("Available ACPI platform profiles: not exposed", report)
        self.assertIn("CPUFreq policies: none exposed", report)

    def test_reports_present_platform_interfaces(self):
        self.write("devices/system/cpu/amd_pstate/status", "active\n")
        self.write("firmware/acpi/platform_profile", "balanced\n")
        self.write("firmware/acpi/platform_profile_choices", "low-power balanced performance\n")
        report = MODULE.render_report(self.root)
        self.assertIn("AMD P-State status: active", report)
        self.assertIn("ACPI platform profile: balanced", report)
        self.assertIn("Available ACPI platform profiles: low-power balanced performance", report)

    def test_frequency_list_is_bounded(self):
        values = " ".join(str(1000000 + i * 1000) for i in range(20))
        self.write("devices/system/cpu/cpufreq/policy0/scaling_available_frequencies", values)
        report = MODULE.render_report(self.root)
        self.assertIn("(+8 valores)", report)
        self.assertLess(report.count("kHz"), 16)

    def test_invalid_frequency_is_preserved_without_failure(self):
        self.write("devices/system/cpu/cpufreq/policy0/scaling_max_freq", "not-a-number\n")
        report = MODULE.render_report(self.root)
        self.assertIn("Policy maximum: not-a-number", report)

    def test_diagnostic_does_not_modify_sysfs_fixture(self):
        path = self.write("devices/system/cpu/cpufreq/policy0/scaling_governor", "schedutil\n")
        before = path.read_bytes()
        MODULE.render_report(self.root)
        self.assertEqual(path.read_bytes(), before)


if __name__ == "__main__":
    unittest.main()
