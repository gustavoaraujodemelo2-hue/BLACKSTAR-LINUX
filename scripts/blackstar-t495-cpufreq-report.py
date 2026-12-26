#!/usr/bin/env python3
"""Read-only CPUFreq and platform power diagnostics for Linux laptops."""

from __future__ import annotations

import argparse
from pathlib import Path
from typing import Iterable


POLICY_ATTRIBUTES = (
    ("affected_cpus", "CPUs affected"),
    ("related_cpus", "CPUs related"),
    ("scaling_driver", "Scaling driver"),
    ("scaling_governor", "Active governor"),
    ("scaling_available_governors", "Available governors"),
    ("cpuinfo_min_freq", "Hardware minimum"),
    ("cpuinfo_max_freq", "Hardware maximum"),
    ("scaling_min_freq", "Policy minimum"),
    ("scaling_max_freq", "Policy maximum"),
    ("scaling_cur_freq", "Reported current frequency"),
    ("bios_limit", "Firmware frequency limit"),
    ("cpuinfo_transition_latency", "Transition latency"),
    ("energy_performance_preference", "Energy/performance preference"),
    ("energy_performance_available_preferences", "Available energy/performance preferences"),
)


def read_attribute(path: Path) -> str | None:
    """Read one sysfs attribute without raising for absent or inaccessible data."""
    try:
        value = path.read_text(encoding="ascii").strip()
    except (OSError, UnicodeError):
        return None
    return value or None


def format_frequency(value: str) -> str:
    """Format a CPUFreq value (kernel ABI unit: kHz) without guessing malformed data."""
    try:
        frequency_khz = int(value, 10)
    except ValueError:
        return value
    if frequency_khz < 0:
        return value
    return f"{frequency_khz} kHz ({frequency_khz / 1000:g} MHz)"


def format_attribute(name: str, value: str) -> str:
    if name in {
        "cpuinfo_min_freq",
        "cpuinfo_max_freq",
        "scaling_min_freq",
        "scaling_max_freq",
        "scaling_cur_freq",
        "bios_limit",
    }:
        return format_frequency(value)
    if name == "cpuinfo_transition_latency":
        try:
            return f"{int(value, 10)} ns"
        except ValueError:
            return value
    if name == "scaling_available_frequencies":
        frequencies = value.split()
        shown = [format_frequency(item) for item in frequencies[:12]]
        if len(frequencies) > 12:
            shown.append(f"… (+{len(frequencies) - 12} valores)")
        return ", ".join(shown)
    return value


def sort_policies(paths: Iterable[Path]) -> list[Path]:
    def key(path: Path) -> tuple[int, str]:
        suffix = path.name.removeprefix("policy")
        return (int(suffix), path.name) if suffix.isdecimal() else (2**31, path.name)

    return sorted(paths, key=key)


def render_report(sysfs_root: Path = Path("/sys")) -> str:
    """Return a concise report based solely on read-only sysfs attributes."""
    lines = [
        "CPU PERFORMANCE AND CPUFREQ (read-only)",
        "Frequency attributes use kHz as provided by the kernel.",
        "Reported current frequency is not guaranteed to equal the instantaneous hardware clock.",
    ]

    global_attributes = (
        (
            "devices/system/cpu/cpufreq/boost",
            "Frequency boost permission",
            lambda value: {
                "1": "enabled (hardware may still choose not to boost)",
                "0": "disabled",
            }.get(value, value),
        ),
        (
            "devices/system/cpu/amd_pstate/status",
            "AMD P-State status",
            lambda value: value,
        ),
        (
            "firmware/acpi/platform_profile",
            "ACPI platform profile",
            lambda value: value,
        ),
        (
            "firmware/acpi/platform_profile_choices",
            "Available ACPI platform profiles",
            lambda value: value,
        ),
    )
    for relative_path, label, formatter in global_attributes:
        value = read_attribute(sysfs_root / relative_path)
        lines.append(f"{label}: {formatter(value) if value is not None else 'not exposed'}")

    cpufreq_root = sysfs_root / "devices/system/cpu/cpufreq"
    policies = sort_policies(path for path in cpufreq_root.glob("policy*") if path.is_dir())
    if not policies:
        lines.append("CPUFreq policies: none exposed")
        return "\n".join(lines) + "\n"

    lines.append(f"CPUFreq policies: {len(policies)}")
    for policy in policies:
        lines.append(f"[{policy.name}]")
        present = 0
        for attribute, label in POLICY_ATTRIBUTES:
            value = read_attribute(policy / attribute)
            if value is None:
                continue
            lines.append(f"  {label}: {format_attribute(attribute, value)}")
            present += 1

        available_frequencies = read_attribute(policy / "scaling_available_frequencies")
        if available_frequencies:
            lines.append(
                "  Available frequencies: "
                + format_attribute("scaling_available_frequencies", available_frequencies)
            )
            present += 1
        if present == 0:
            lines.append("  No readable CPUFreq attributes")

    return "\n".join(lines) + "\n"


def main() -> int:
    parser = argparse.ArgumentParser(
        description="Exibe informações CPUFreq/ACPI do sistema sem alterar configurações."
    )
    parser.add_argument(
        "--sysfs-root",
        type=Path,
        default=Path("/sys"),
        help=argparse.SUPPRESS,
    )
    args = parser.parse_args()
    print(render_report(args.sysfs_root), end="")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
