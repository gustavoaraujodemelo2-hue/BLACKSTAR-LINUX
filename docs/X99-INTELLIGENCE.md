# X99 / Chinese-board intelligence for BLACKSTAR-LINUX

## Purpose

This document turns community firmware material, board-specific repositories and Linux kernel documentation into **read-only diagnostics and testable compatibility hypotheses**. It is not a BIOS-modification guide and does not endorse flashing third-party firmware.

The current reference system is a Machinist MR9A PRO V1.2, Intel Xeon E5-2640 v4, AMD Radeon RX 6600 and 16 GiB DDR4. The exact PCB marking, BIOS build, chipset PCI IDs, Super I/O revision and physical wiring must still be confirmed on the user's machine.

## Source assessment

### OPCzão X99

- Website: https://x99.opczao.com.br/
- Treat its BIOS editor and published options (ReBAR, Turbo Unlock, memory timings, undervolt and fan settings) as a source of **features to investigate**, not as proof that a generated image is safe for this exact board/CPU.
- The firmware UI may expose an option without Linux successfully using it. BLACKSTAR therefore checks runtime state where Linux can observe it.
- Do not upload private firmware dumps or serial-bearing reports to third-party services unless the user has reviewed the privacy and data-handling implications.

### Board-specific repositories

- https://github.com/juliopolycarpo/firmware_mr9a-pro-rev1.2
- https://github.com/0x8008/mr9a
- https://github.com/Koshak1013/HuananzhiX99_BIOS_mods/pull/146

These are community research leads, not vendor-certified firmware sources. Names such as “X99” are not reliable chipset identification. Use PCI vendor/device IDs and physical PCB markings; DMI strings may be incomplete or incorrect.

### Linux implementation references

- NCT6775 hwmon driver: https://docs.kernel.org/hwmon/nct6775.html
- PCI sysfs ABI: https://docs.kernel.org/PCI/sysfs-pci.html
- Linux ACPI: https://docs.kernel.org/firmware-guide/acpi/
- AMDGPU documentation: https://docs.kernel.org/gpu/amdgpu/index.html
- Kernel EDAC documentation: https://docs.kernel.org/driver-api/edac.html

## Feature-to-diagnostic mapping

| Community BIOS feature/topic | BLACKSTAR evidence | What it does not prove |
|---|---|---|
| ReBAR / Above 4G | PCI `lspci -vv` Resizable BAR capability, BAR regions, GPU BDF and negotiated PCIe link | That a game/workload benefits, or that every BAR is optimally sized |
| Secure Boot | UEFI boot presence and `mokutil --sb-state` when available | All firmware setup options or key enrollment details |
| Turbo Unlock | CPU family/model/stepping, microcode, cpufreq driver/governor, idle states and observed frequencies | That a V3 patch is compatible with Broadwell-EP V4 |
| Undervolt | Baseline CPU/thermal/error observations from separate tests | Voltage offsets; no generic offset is recommended |
| Memory timings | SMBIOS DIMM population/speed and EDAC counters when exposed | Actual trained timings or complete SPD data; firmware setup or specialized read-only tools are needed |
| Fan curves / Nuvoton | Existing hwmon chip, driver, temperature and fan attributes | Exact Super I/O silicon, board wiring, calibrated voltages or fan-control safety |
| ACPI fixes | ACPI table inventory and kernel ACPI warnings | That a firmware table override is safe or needed |
| PCIe / IOMMU | Link capability/status, PCI IDs and IOMMU group visibility | Physical signal integrity under load |

## Current implementation

The live ISO's **BLACKSTAR MR9A PRO Audit** (`blackstar-mr9a-audit`) reports:

- DMI board/BIOS identity and an explicit reminder to confirm PCB silkscreen;
- CPU family/model/stepping, microcode, cpufreq and idle-state visibility;
- chipset and PCI inventory;
- UEFI/Secure Boot runtime state when query tools are installed;
- GPU ReBAR capability and BAR region information from `lspci`;
- PCIe link capability/status for GPU and NVMe devices;
- ACPI table inventory, IOMMU groups and relevant kernel messages;
- hwmon/NCT-family driver exposure, memory SMBIOS and EDAC counters. Detailed `dmidecode` output requires running the audit as root; the KDE launcher runs unprivileged by default.

Run from the live system:

    blackstar-mr9a-audit
    # Optional output path:
    blackstar-mr9a-audit /path/to/report.txt

The audit is read-only. It does not load modules, run `sensors-detect`, access raw SPI, write MSRs, alter fan curves, change CPU policy, alter memory timings, toggle ReBAR, modify Secure Boot keys or flash firmware. It does not install packages at runtime.

## Interpretation rules

1. **Firmware menu != runtime feature.** ReBAR and Secure Boot are reported from the running OS where possible.
2. **Capability != active state.** A PCIe capability line alone is not proof that the GPU currently uses a large BAR; inspect the current BAR size and driver messages too.
3. **DMI != physical identity.** Verify the exact PCB silkscreen and revision.
4. **SMBIOS != SPD.** DIMM information from `dmidecode` may be incomplete or wrong on low-cost boards.
5. **hwmon label != chip identity.** An NCT-family name does not establish the exact Nuvoton part number or wiring.
6. **QEMU != physical validation.** CI validates syntax, packaging and VM boot only. It cannot validate fan headers, DIMM training, real PCIe topology, suspend/resume or thermals.
7. **No tuning without a baseline.** Any future tuning must be opt-in, one variable at a time, reversible and tested with repeated measurements.

## Hardware validation plan

- [ ] Capture the audit on the exact MR9A PRO V1.2.
- [ ] Photograph/record the PCB silkscreen and BIOS version (do not publish serials).
- [ ] Confirm chipset IDs and GPU/NVMe PCIe link width/speed.
- [ ] Confirm ReBAR current BAR mapping and driver logs.
- [ ] Confirm Secure Boot state with `mokutil` and firmware UI.
- [ ] Record CPU microcode, idle/load clocks and throttling.
- [ ] Record DIMM population and run independent memory stability tests.
- [ ] Validate fan RPM/response physically before considering any fan-control support.
- [ ] Validate suspend/resume, cold boot and extended stability.

No item is considered hardware-validated from CI or a VM report alone.