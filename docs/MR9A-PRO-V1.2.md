# Machinist MR9A PRO V1.2 compatibility profile

## Scope and safety

This profile targets the **MACHINIST E5-MR9A PRO V1.2** as identified by the physical PCB marking and, when available, SMBIOS/DMI. The board's chipset must be read from the actual PCI inventory; the commercial "X99" label is not sufficient evidence that every revision uses an Intel X99 PCH.

The first implementation is diagnostic-only. It does not flash or modify firmware, change CMOS, write MSRs, load kernel modules, change fan curves, alter CPU power policy, or add kernel boot parameters. A DMI match is a hint, not proof of PCB identity. Confirm the silkscreen revision before using any firmware-specific material.

## Run the audit

From the live desktop, open **BLACKSTAR MR9A PRO Audit**, or run:

    blackstar-mr9a-audit

A report is written to the user's home directory. A custom destination is accepted; if it cannot be created safely (including when it already exists), the audit warns and uses a new private directory under `/tmp`:

    blackstar-mr9a-audit /path/to/mr9a-audit.txt

The report includes:
- DMI board and BIOS identity, with an explicit warning when revision 1.2 is not confirmed;
- CPU model, cpufreq driver/governor, exposed idle states, per-core frequency snapshots, thermal-throttle counters and current kernel command line;
- PCI chipset, graphics and NVMe controller inventory;
- AMDGPU module/firmware provenance: loaded-module sysfs metadata, `modinfo` version/source/vermagic/signer fields, filtered current-boot firmware and GPU initialization messages, and installed Debian firmware package state. This is read-only provenance, not firmware integrity validation; no module reload, firmware update, package installation or GPU reset is performed.
- AMDGPU runtime telemetry when exposed: DPM state/performance level, GPU busy percentage, SCLK/MCLK/PCIe DPM tables, current/max PCIe link speed and width, VRAM/GTT usage, hwmon temperature/fan/power readings, and current-boot GPU reset/ring-timeout/firmware logs. These are snapshots, not sustained-load measurements; missing attributes are not proof of a fault. No clocks, DPM, voltage, fan curve or power limit is changed.
- GPU PCI driver binding, AMDGPU VRAM/GTT sysfs counters when exposed, OpenGL renderer/direct-rendering summary and Vulkan device/driver summary when the tools are available;
- VA-API codec profile classification by advertised entrypoint: reports H.264, HEVC, VP9 and AV1 decode profiles (`VAEntrypointVLD`) separately from encode profiles (`VAEntrypointEnc*`), with MPEG-2, VC-1 and JPEG also identified when exposed. This is an advertised driver capability list, not a successful encode/decode test; codec profiles can vary by GPU generation, firmware and userspace driver.
- FFmpeg/GStreamer media-pipeline inventory: FFmpeg hardware acceleration methods, hardware-related codec decoder/encoder registrations and relevant build flags; plus GStreamer hardware-video elements advertised by the installed plugin registry. This distinguishes application-stack visibility from VA-API driver profiles. Inventory only: no media is opened or processed, and element presence does not prove a working hardware pipeline.
- DRM/KMS display inventory: DRM card nodes and bound drivers, connector connection/enabled state, kernel-advertised display modes, EDID byte count and limited non-serial monitor identity fields when `edid-decode` is available; plus session type and presence of Wayland/X11 display variables. EDID serial identifiers are omitted. This does not prove physical display usability or compositor acceleration, and it changes no display settings.
- GPU compute/video runtime inventory: DRM render-node permissions, VA-API driver/profile enumeration with `vainfo`, OpenCL platform/device summary with `clinfo`, ROCm/HSA agent summary with `rocminfo`, optional ROCm SMI identity/driver output, and selected installed Debian userspace package states. Commands are bounded by timeouts and output limits. This is capability discovery only: no compute kernel, video encode/decode, benchmark or package installation is performed; tool presence does not prove hardware acceleration.
- PCI Resizable BAR capability and current BAR region sizes reported by `lspci`, separately from GPU driver/runtime availability;
- hwmon chip names, device paths and bound drivers, including NCT-family hints, exposed temperatures and fan RPM readings;
- ACPI table availability, IOMMU group count and matching kernel journal messages;
- kernel-supported sleep states, selected `mem_sleep` mode, hibernation modes, ACPI platform profile and choices, CPU frequency-policy limits and energy preferences, per-device wakeup policy, power-supply state and filtered suspend/resume kernel messages. This is a read-only capability/history inventory; the audit never initiates suspend or changes power policy;
- USB devices and hub topology via `lsusb`, negotiated bus speeds, PCI USB host-controller IDs and bound drivers, xHCI sysfs bindings, exposed MSI/MSI-X vector counts, USB-labelled interrupt counters, per-IRQ CPU affinity and irqbalance service state. USB serial numbers are not requested. IRQ counters are snapshots and do not establish throughput or optimal balancing;
- PCIe topology tree, upstream bridge link capability/status, endpoint link capability/status and sysfs ancestry for graphics and NVMe devices;
- SMBIOS Type 16 physical-array capacity and Type 17 DIMM slot, bank, size, type, rank, width and firmware-reported speed/voltage fields; serial numbers are intentionally omitted. EDAC controller/channel/DIMM attributes and error counters are collected recursively when the kernel exposes them, along with NUMA memory-node topology. `dmidecode` reads SMBIOS tables; it does **not** read raw SPD EEPROM data or prove trained memory timings. Detailed SMBIOS output requires root. To include it, use `sudo blackstar-mr9a-audit /tmp/mr9a-audit.txt`, then transfer ownership with `sudo chown "$USER":"$(id -gn)" /tmp/mr9a-audit.txt` so your normal account can read it. The report is created with mode `0600`;
- NVMe controller model/firmware and selected SMART health counters; `nvme-cli` and `smartmontools` are included in the live ISO. The audit does not run destructive tests or change drive settings.
- PCI audio-controller IDs and bound drivers; ALSA card/PCM/module inventory, sound-class device bindings, playback/capture enumeration when `alsa-utils` is available, PulseAudio-compatible server/endpoints via `pactl`, PipeWire/WirePlumber node status via `wpctl`, and filtered audio-related kernel messages. Enumeration only: no playback/recording test, mixer/profile/sample-rate change, codec write, mute/unmute, or audio-server reconfiguration.
- PCI Ethernet/Wi-Fi controller IDs and bound drivers; interface operational state and packet/error counters; per-interface driver, firmware and bus information plus negotiated speed/duplex when `ethtool` is available; NetworkManager device state without connection names; wireless hardware/software block state; and filtered network/firmware kernel messages. The report intentionally omits IP/MAC addresses, routes, DNS configuration, SSIDs and nearby networks. It performs no scan, connection, DHCP renewal, radio toggle or network reconfiguration.
- PCIe Advanced Error Reporting (AER) device/root-port correctable, non-fatal and fatal counters when exposed under `/sys/bus/pci/devices`; plus filtered current-boot kernel messages for AER, DPC, link recovery and common PCIe error classes. Counters may be cumulative and absent when kernel support is unavailable; correctable events alone are not proof of a hardware fault. No counter reset, link retraining, ASPM or PCIe configuration change is performed.
- Filesystem capacity and inode usage for `/`, `/boot` and `/boot/efi` when present; filesystem type and read-only/read-write mount state via `findmnt`; and filtered filesystem-related kernel errors for EXT4, BTRFS, XFS, F2FS and read-only remount events. These are point-in-time/history signals, not a filesystem integrity check. No `fsck`, repair, mount change or write operation is performed.
- PCI SATA/AHCI/RAID controller IDs and bound drivers; block-device type/transport/model/capacity without serial numbers; SCSI host driver names; negotiated and permitted SATA link speeds where sysfs exposes them; selected ATA SMART health attributes through read-only `smartctl` queries when available; and filtered ATA/AHCI/libata/SCSI kernel errors. No SMART self-tests, benchmarks, writes, TRIM, filesystem checks, RAID changes or controller resets are performed.

The FFmpeg/GStreamer inventory reflects the installed application build and plugin registry, not successful media processing; missing entries can result from optional packages or build configuration. The compute/video runtime section reports only tools, devices, profiles and agents exposed by the current live session; missing tools or profiles can reflect absent optional packages, permissions, firmware or driver support. ROCm, OpenCL and VA-API support are distinct and must not be inferred from Vulkan availability. The AMDGPU telemetry section is driver/sysfs dependent and reports only attributes exposed by the active kernel and GPU; temperatures, power and clock tables may be unavailable on some devices. The PCIe AER section reports only sysfs counters and kernel messages exposed by the running kernel; unavailable counters do not establish that the hardware lacks AER capability. Correlate severity, device and recurrence before diagnosing a fault. The filesystem section checks only standard system mountpoints that exist; it does not recursively inspect user data or determine filesystem consistency. Capacity/inode values are snapshots, and old kernel messages can persist after a problem is resolved. The storage section reports only devices and link attributes exposed by the kernel; SATA link data may be absent on some controllers, and SMART attributes are queried only when `smartctl` is installed and the device supports pass-through. The audit does not infer a failing disk from a single counter without trend/context. The network section reports only devices, link state and counters exposed in the current boot; absent speed/duplex data may mean the interface is disconnected, virtual, or unsupported by `ethtool`. It does not prove internet reachability or throughput. The audio section reports only devices and runtime state exposed in the current boot; absence of an endpoint may reflect missing firmware, an unloaded driver, unavailable user session, or unsupported hardware rather than a confirmed hardware fault.

The audit is read-only. It does not run `sensors-detect`, force `nct6775`/ `it87`, or write to Super I/O registers. An hwmon name such as `nct6779` is not enough to identify the exact Nuvoton silicon revision. Sensor voltage values on inexpensive boards can be mis-scaled or unconnected; they must not be used as calibrated electrical measurements without independent verification. Fan RPM and temperature inputs are only reported when the kernel exposes them; the report does not verify physical fan response or sensor calibration.

## NCT5532D / NCT6775-family notes

The Nuvoton NCT5532D belongs to a family for which Linux hwmon support may be exposed through the `nct6775` driver (the hwmon chip name can differ from the physical silicon marking). Support depends on kernel version, device ID and board wiring. The audit only reports what the running kernel already exposes.

Do not force module parameters or enable Super I/O access solely because the board is marketed as MR9A PRO. If the chip is not exposed, collect the audit and kernel version first. Any future module-loading support must be a separate opt-in action with a model/device-ID allowlist and a recovery path.

## Tuning policy

No generic X99 tweak bundle is enabled. In particular, the profile does not apply:
- `intel_idle.max_cstate=0`, `idle=poll`, or forced C-state limits;
- `pcie_aspm=off`, `intel_pstate=disable`, or `nmi_watchdog=0`;
- forced `performance` governor or disabling `irqbalance`;
- IOMMU changes, ReBAR firmware changes, undervolting, overclocking or memory timing changes.

These changes can increase idle power/temperature, reduce PCIe power savings, affect virtualization/security, or destabilize the machine. Any future tuning proposal must identify the observed fault, record a baseline, change one variable at a time, include a reversible configuration and compare repeated measurements.

## Hardware-specific validation still required

CI can validate shell syntax, formatting, package inclusion and ISO contents. QEMU cannot validate this motherboard's Super I/O, fan headers, DIMM training, physical PCIe topology, ACPI implementation, suspend/resume, or actual thermal behavior.

On the physical MR9A PRO V1.2, review the report and then separately test:
1. cold boot and warm reboot;
2. memory stability using a bootable memory test and a separate in-OS test;
3. CPU idle/load frequency, temperature and throttling (the audit's frequency values are snapshots, not a sustained benchmark);
4. fan RPM and physical fan stop/restart behavior;
5. RX 6600 PCIe link, AMDGPU driver binding, VRAM counters, OpenGL and Vulkan runtime; compare the reported PCIe BAR sizes with the ReBAR capability output;
6. NVMe link, SMART and composite temperature (SMART details appear only if `nvme-cli` or `smartmontools` is installed);
7. suspend/resume and extended stability.

Do not mark the board profile hardware-validated until these tests have recorded results on the exact board, BIOS, CPU, DIMM population and GPU configuration.

## Upstream research references

- [MR9A PRO V1.2 firmware analysis](https://github.com/juliopolycarpo/firmware_mr9a-pro-rev1.2)
- [MR9A community repository](https://github.com/0x8008/mr9a)
- [Linux hwmon NCT6775 driver documentation](https://docs.kernel.org/hwmon/nct6775.html)
- [Nuvoton NCT5532D datasheet mirror](https://datasheet.lcsc.com/lcsc/2204151000_Nuvoton-Tech-NCT5532D_C249430.pdf)

Upstream firmware projects are research references, not approved firmware images for BLACKSTAR. No external BIOS binary is bundled or flashed by this project.


## Community X99 research integration

The broader source assessment and feature-to-diagnostic mapping are maintained in [X99 / Chinese-board intelligence](X99-INTELLIGENCE.md). It maps OPCzão topics such as ReBAR, Turbo Unlock, memory timings, undervolt and fan curves to observable Linux evidence, while distinguishing firmware menu availability from runtime operation. The audit remains read-only and does not apply firmware changes.
