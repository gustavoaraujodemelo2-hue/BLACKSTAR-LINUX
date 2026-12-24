# Lenovo ThinkPad T495 — BLACKSTAR platform compatibility

## Scope and status

This document expands the T495 work beyond Dolby audio. It defines the expected Linux support surface, the hardware inventory required to select the correct drivers, and the acceptance tests for a future optional ThinkPad profile.

**Current status: partial physical validation reported.** The user confirmed that BLACKSTAR booted on a physical ThinkPad T495; a Calamares installation and first boot of the installed system were also confirmed. A later report additionally confirms ISO boot on the T495, but its exact artifact, commit, checksum and firmware mode were not recorded. This does not complete the device compatibility matrix. The T495-specific Dolby work remains separate from the Machinist MR9A PRO/X99 profile.

Known from the supplied information:
- Lenovo ThinkPad T495.
- AMD Ryzen 7 PRO 3700U, visible in the installed-system screenshot shared on 23/12/2026.
- Windows driver inventory identifies Realtek ALC257 (10EC:0257), subsystem 17AA:5125.
- The Dolby device tuning file matches that codec/subsystem. See [T495 Dolby DAX3 research](THINKPAD-T495-DOLBY-AUDIO.md).

The T495 platform was sold with configuration choices. In particular, wireless, fingerprint reader, camera and storage options must be discovered from the actual machine; do not select a driver or claim support from the model name alone.

## Component compatibility and validation matrix

The table describes the expected Linux driver path, not a pass result for BLACKSTAR.

| Component | Expected Linux path / candidates | Required validation | Current status |
|---|---|---|---|
| AMD Ryzen 7 PRO CPU | Mainline amd64 kernel; AMD CPU topology and microcode; amd-pstate only when supported and selected by firmware/kernel | Exact SKU, microcode, frequency scaling, idle residency, sustained load and thermal behavior | Ryzen 7 PRO 3700U identificada; microcode, carga sustentada e comportamento térmico não documentados |
| Integrated Radeon graphics | amdgpu, linux-firmware AMD blobs, Mesa; RADV for Vulkan | Kernel logs, firmware load, OpenGL/Vulkan, video decode, external displays, brightness and suspend/resume | Radeon Vega 10 e sessão Plasma observadas; OpenGL/Vulkan, decode, telas externas, brilho e suspensão não documentados |
| Internal panel | AMDGPU display stack and kernel backlight interface | Native resolution, refresh rate, brightness keys, backlight range and resume | Not tested |
| Wi-Fi | Intel 9260 commonly uses iwlwifi; Realtek 8822BE uses rtw88; exact PCI ID decides | PCI ID, firmware, association, roaming, throughput, power-save stability and reconnect after resume | Conexão Wi-Fi observada na captura do sistema instalado; ID do adaptador, roaming e retomada não documentados |
| Bluetooth | btusb plus matching firmware; often shares the WLAN module | Adapter identity, pairing, audio/HID and resume/reconnect | Variant unknown |
| Wired Ethernet | Realtek RTL8111-family commonly uses r8169; confirm PCI ID | Link negotiation, DHCP, sustained transfer, suspend/resume | Conectividade cabeada básica informada pelo usuário; throughput e retomada não documentados |
| Audio codec / speakers | snd_hda_intel with Realtek ALC257; PipeWire/WirePlumber | Internal speakers, headphone jack, mic, jack detection, mute keys, channel routing and no distortion | Reprodução básica de áudio informada no hardware; codec ALSA/PipeWire, microfone, jack e controles não documentados |
| Dolby DAX3 tuning | Pinned DAX3-to-EasyEffects converter, diagnostic-only first; never run EasyEffects and a separate PipeWire filter-chain together | Review `music` dry-run, gain-rail warnings, headroom, clipping, CPU, latency, xruns, sink targeting and bypass; compare with Windows | Known upstream T495 report found audible distortion; no local conversion or BLACKSTAR hardware test yet |
| Keyboard / Fn keys | ThinkPad ACPI and standard input/HID stack, subject to firmware | Every Fn hotkey, OSD, keyboard layout, mute/brightness/volume and special keys | Not tested |
| TrackPoint | libinput / kernel input stack; model-specific quirks only if evidence requires them | Pointer movement, buttons, middle-button scrolling and acceleration | Not tested |
| Touchpad | Kernel I2C-HID or PS/2/HID path according to actual device; libinput | Gestures, palm rejection, click zones, suspend/resume | Exact bus/device unknown |
| Webcam and microphones | UVC/V4L2 for USB camera; audio capture via ALSA/PipeWire | Camera enumeration, privacy shutter/indicator, image, microphone capture and conferencing | Not tested |
| Fingerprint reader | USB device plus a supported libfprint driver, if sensor is supported | USB ID, libfprint enrollment, unlock policy and reliability | Optional sensor/ID unknown |
| SD card reader | Driver selected from PCI/USB ID; some configurations use Realtek readers | Card insertion/removal, read/write and suspend/resume | Device ID unknown |
| USB-A / USB-C | xHCI and USB class drivers; USB-C/PD and DisplayPort Alt Mode depend on platform firmware and kernel | All ports, hotplug, charging negotiation, docks, DP display and data transfer | Teste básico de USB/pendrive informado; portas individuais, USB-C/PD e DP não documentados |
| HDMI / DisplayPort | AMDGPU display engine; USB-C DP Alt Mode where supported | Resolution, audio, hotplug, multi-display and resume | Not tested |
| Battery / charging | ACPI battery and platform firmware interfaces | Capacity, charge/discharge rate, thresholds if exposed, USB-C charging and reporting accuracy | Not tested |
| Suspend / resume | ACPI, AMD platform support and device drivers | Repeated suspend/resume on AC and battery; verify Wi-Fi, audio, USB, display and input after wake | Not tested |
| Thermal / fan behavior | Firmware/ACPI/hwmon interfaces; retain firmware control unless a supported interface is proven | Sensor inventory, fan behavior, throttling and sustained load | Not tested |
| TPM 2.0 / Secure Boot | Kernel TPM and UEFI Secure Boot chain | TPM visibility, measured state where relevant, signed boot path and update recovery | Not tested |
| WWAN / smart card / optional devices | Only if physically present; driver selected from actual IDs | Enumerate and test each installed optional module | Presence unknown |

## Hardware inventory required before profile selection

The repository includes a read-only helper at `scripts/blackstar-t495-audit.sh`. From the repository root, run:

```bash
bash scripts/blackstar-t495-audit.sh
```

Or choose an explicit report path:

```bash
bash scripts/blackstar-t495-audit.sh "$HOME/BLACKSTAR-T495-audit.txt"
```

The script records model/BIOS identity (excluding serials), CPU/microcode, PCI and USB device IDs with driver bindings, wireless/Bluetooth inventory, ALSA codec/subsystem IDs, ThinkPad ACPI/input visibility, battery/backlight, thermal zones, firmware-directory presence and selected kernel warnings. It does not change settings, load drivers, install packages, run benchmarks, connect to a network, or upload the report. Some sections are omitted or marked unavailable when optional diagnostic tools are not installed. Review the output before sharing it; metadata can still reveal system details.

For fuller optional inventory, the following Debian tools may be installed temporarily if missing: `rfkill`, `iw`, `bluez`, `libinput-tools`, `mokutil`, and `linux-cpupower` (package availability may vary by Debian release). These are diagnostic aids, not a requirement to add all of them to the universal ISO.


Collect a fresh report from the T495 running the target BLACKSTAR live system. Do not publish serial numbers, UUIDs, MAC addresses, WWAN identifiers, user names, or other unique identifiers.

Suggested read-only commands:

```bash
uname -a
cat /etc/os-release
lscpu
lspci -nnk
lsusb
rfkill list
ip -brief link
iw dev
bluetoothctl list
cat /proc/asound/cards
grep -H -E '^(Codec:|Subsystem Id:)' /proc/asound/card*/codec#* 2>/dev/null
inxi -Fxxxz
upower -e
upower -d
ls /sys/class/power_supply
ls /sys/class/backlight
ls /sys/class/hwmon
lsmod
journalctl -b -k --no-pager
```

For audio, confirm the live codec and subsystem independently: ALC257 / 10EC:0257 and 17AA:5125. A supplied XML filename or manually selected XML is not proof that the running machine matches it.

For optional devices, use PCI/USB IDs and driver binding (lspci -nnk, lsusb, rfkill) rather than guessing from marketing specifications. Redact sensitive identifiers before sharing reports.

## BLACKSTAR design

Keep one distribution image and separate hardware profiles:

1. **Universal:** conservative amd64 defaults; no ThinkPad-only power, audio or input tweaks.
2. **ThinkPad T495 (opt-in):** apply only settings selected after matching the actual hardware IDs and validating their behavior.
3. **Machinist MR9A PRO/X99:** remain an independent platform profile. Do not share Intel/X99 kernel parameters with the AMD laptop.

The T495 profile must be additive and reversible:
- Detect model and relevant device IDs before offering the profile.
- Show a dry-run of proposed package/configuration changes.
- Avoid replacing the kernel or forcing CPU governors, C-states, ASPM, PCIe settings, or fan controls without measured evidence.
- Do not disable Secure Boot, TPM, firmware security, or APT signature verification.
- Do not run multiple power managers that compete for the same controls. Evaluate power-profiles-daemon and TLP against the actual Debian 13 package set and hardware; choose one policy only after testing.
- Do not install vendor Windows drivers or copy proprietary Lenovo/Dolby assets into the ISO.
- Keep Dolby processing opt-in and limited to the internal-speaker sink; preserve a one-step bypass and rollback.
- Do not enable EasyEffects and a separate PipeWire filter-chain for the same audio path at the same time.

## Test plan and acceptance criteria

### Phase 1 — identify the exact machine
- [ ] Capture sanitized lscpu, lspci -nnk, lsusb, inxi -Fxxxz, firmware and kernel reports.
- [ ] Confirm exact Ryzen 7 PRO SKU and microcode.
- [ ] Identify WLAN/Bluetooth vendor and device IDs.
- [ ] Identify Ethernet, audio codec/subsystem, touchpad bus, fingerprint reader and card reader.
- [ ] Record BIOS version and UEFI/Secure Boot state without changing them.

### Phase 2 — base operating system
- [ ] Boot BLACKSTAR live media on the physical T495 in UEFI mode.
- [ ] Confirm storage detection, live networking and package repository access.
- [ ] Install to a disposable target or spare drive before any production installation.
- [ ] Validate SDDM and Plasma Wayland; test X11 only if required by a demonstrated compatibility issue.
- [ ] Confirm firmware packages are available from the configured Debian repositories and load without errors.

### Phase 3 — devices and desktop
- [ ] Validate Wi-Fi, Bluetooth and Ethernet separately.
- [ ] Validate keyboard, every Fn key, TrackPoint, touchpad and OSD.
- [ ] Validate camera, microphone, headphone jack, speakers and mute controls.
- [ ] Validate internal panel brightness, HDMI and USB-C display output.
- [ ] Validate USB ports, SD reader and optional fingerprint/WWAN devices where present.

### Phase 4 — power, thermals and reliability
- [ ] Measure idle and light-load power on AC and battery using repeatable conditions.
- [ ] Verify CPU frequency scaling and thermal throttling under sustained load.
- [ ] Run repeated suspend/resume cycles on AC and battery.
- [ ] After resume, verify Wi-Fi, Bluetooth, audio, display/backlight, USB and input devices.
- [ ] Test charging through the supplied adapter and USB-C where supported.
- [ ] Confirm no recurring kernel errors, device resets, audio xruns or unexplained wakeups.

### Phase 5 — audio/Dolby
- [ ] Complete the separate conversion and review procedure in [T495 Dolby DAX3 research](THINKPAD-T495-DOLBY-AUDIO.md).
- [ ] Test clean audio with processing bypassed before enabling any profile.
- [ ] Compare converted profiles against the Windows baseline with matched material, route and volume.
- [ ] Verify clipping/headroom, artifacts, CPU, latency, xruns, headphones, HDMI/USB audio and suspend/resume.
- [ ] Keep the feature disabled by default until the physical test is accepted.

## Release gate

Do not mark T495 compatibility as complete, ship a T495-specific profile as enabled by default, or advertise full support until the physical tests above have evidence attached to the project. CI, QEMU, a successful generic ISO build, and the separate Xeon/RX 6600 hardware report are not substitutes for a real T495 test.

The first deliverable is a sanitized T495 inventory report. The second is a reproducible live-boot and device-validation report. Only then should the team decide which optional packages or configuration changes belong in the ThinkPad profile.
