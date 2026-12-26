# Lenovo ThinkPad T495 — BRASIL platform compatibility

## Scope and status

This document expands the T495 work beyond Dolby audio. It defines the expected Linux support surface, the hardware inventory required to select the correct drivers, and the acceptance tests for a future optional ThinkPad profile.

**Current status: partial physical validation reported.** The user confirmed that a pre-rebranding BLACKSTAR-LINUX build booted on a physical ThinkPad T495; a Calamares installation and first boot of that earlier installed system were also confirmed. These reports do not validate the newly rebranded BRASIL ISO. A later report additionally confirms ISO boot on the T495, but its exact artifact, commit, checksum and firmware mode were not recorded. This does not complete the device compatibility matrix. The T495-specific Dolby work remains separate from the Machinist MR9A PRO/X99 profile.

Known from the supplied information:
- Lenovo ThinkPad T495.
- AMD Ryzen 7 PRO 3700U, visible in the installed-system screenshot shared on 23/12/2026.
- Windows driver inventory identifies Realtek ALC257 (10EC:0257), subsystem 17AA:5125.
- The Dolby device tuning file matches that codec/subsystem. See [T495 Dolby DAX3 research](THINKPAD-T495-DOLBY-AUDIO.md).

The T495 platform was sold with configuration choices. In particular, wireless, fingerprint reader, camera and storage options must be discovered from the actual machine; do not select a driver or claim support from the model name alone.

## Component compatibility and validation matrix

The table describes the expected Linux driver path, not a pass result for BRASIL.

| Component | Expected Linux path / candidates | Required validation | Current status |
|---|---|---|---|
| AMD Ryzen 7 PRO CPU | Mainline amd64 kernel; AMD CPU topology and microcode; amd-pstate only when supported and selected by firmware/kernel | Exact SKU, microcode, frequency scaling, idle residency, sustained load and thermal behavior | Ryzen 7 PRO 3700U identificada; microcode, carga sustentada e comportamento térmico não documentados |
| Integrated Radeon graphics | amdgpu, linux-firmware AMD blobs, Mesa; RADV for Vulkan | Kernel logs, firmware load, OpenGL/Vulkan, video decode, external displays, brightness and suspend/resume | Radeon Vega 10 e sessão Plasma observadas; OpenGL/Vulkan, decode, telas externas, brilho e suspensão não documentados |
| Internal panel | AMDGPU display stack and kernel backlight interface | Native resolution, refresh rate, brightness keys, backlight range and resume | Not tested |
| Wi-Fi | Intel 9260 commonly uses iwlwifi; Realtek 8822BE uses rtw88; exact PCI ID decides | PCI ID, firmware, association, roaming, throughput, power-save stability and reconnect after resume | Conexão Wi-Fi observada na captura do sistema instalado; ID do adaptador, roaming e retomada não documentados |
| Bluetooth | btusb plus matching firmware; often shares the WLAN module | Adapter identity, pairing, audio/HID and resume/reconnect | Variant unknown |
| Wired Ethernet | Realtek RTL8111-family commonly uses r8169; confirm PCI ID | Link negotiation, DHCP, sustained transfer, suspend/resume | Conectividade cabeada básica informada pelo usuário; throughput e retomada não documentados |
| Audio codec / speakers | snd_hda_intel with Realtek ALC257; PipeWire/WirePlumber | Internal speakers, headphone jack, mic, jack detection, mute keys, channel routing and no distortion | Reprodução básica de áudio informada no hardware; codec ALSA/PipeWire, microfone, jack e controles não documentados |
| Dolby DAX3 tuning | Pinned DAX3-to-EasyEffects converter, diagnostic-only first; never run EasyEffects and a separate PipeWire filter-chain together | Review `music` dry-run, gain-rail warnings, headroom, clipping, CPU, latency, xruns, sink targeting and bypass; compare with Windows | Known upstream T495 report found audible distortion; no local conversion or BRASIL hardware test yet |
| Keyboard / Fn keys | ThinkPad ACPI and standard input/HID stack, subject to firmware | Every Fn hotkey, OSD, keyboard layout, mute/brightness/volume and special keys | Not tested |
| TrackPoint | libinput / kernel input stack; model-specific quirks only if evidence requires them | Pointer movement, buttons, middle-button scrolling and acceleration | Not tested |
| Touchpad | Kernel I2C-HID or PS/2/HID path according to actual device; libinput | Gestures, palm rejection, click zones, suspend/resume | Exact bus/device unknown |
| Webcam and microphones | UVC/V4L2 for USB camera; audio capture via ALSA/PipeWire | Camera enumeration, privacy shutter/indicator, image, microphone capture and conferencing | Not tested |
| Fingerprint reader | Synaptics Prometheus (`06cb:00bd`) with the supported libfprint path | USB ID, enrollment, scan verification, optional login/unlock policy and reliability | Cadastro `right-index-finger` concluído e verificação `verify-match` reportados pelo usuário; login/desbloqueio via PAM ainda não testados |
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
bash scripts/blackstar-t495-audit.sh "$HOME/BRASIL-T495-audit.txt"
```

The script records model/BIOS identity (excluding serials), CPU/microcode, PCI and USB device IDs with driver bindings, wireless/Bluetooth inventory, ALSA codec/subsystem IDs, ThinkPad ACPI/input visibility, battery/backlight, thermal zones, firmware-directory presence and selected kernel warnings. It does not change settings, load drivers, install packages, run benchmarks, connect to a network, or upload the report. Some sections are omitted or marked unavailable when optional diagnostic tools are not installed. Review the output before sharing it; metadata can still reveal system details.

For fuller optional inventory, the following Debian tools may be installed temporarily if missing: `rfkill`, `iw`, `bluez`, `libinput-tools`, `mokutil`, and `linux-cpupower` (package availability may vary by Debian release). These are diagnostic aids, not a requirement to add all of them to the universal ISO.


Collect a fresh report from the T495 running the target BRASIL live system. Do not publish serial numbers, UUIDs, MAC addresses, WWAN identifiers, user names, or other unique identifiers.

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

## KDE power profiles unavailable — observation 24/12/2026

A screenshot of the installed T495 system shows the KDE battery/energy panel with **Power profile: Not available**. The panel also displayed 75% battery health; that battery-health reading is separate from the power-profile backend and is not evidence of a CPU-frequency problem.

### What has been verified in the project

- The Calamares build manifests for both ISO #216 and candidate #240 include `power-profiles-daemon` in `build/packages/base-live.list.chroot`.
- The package is not listed in `base.list.chroot` or `desktop.list.chroot`, and those manifests do not list TLP. The manifests prove its inclusion in the generated live images; the subsequent user-provided report below separately confirms that it is installed and active in the currently running installed T495 system.
- Debian's Plasma `powerdevil` package recommends `power-profiles-daemon` to provide the D-Bus power-profile interface. PowerDevil and the profile backend are separate pieces.

### User-provided read-only output from the installed T495

The user supplied the following diagnostic results from the installed T495 system. The output is a manual report, not a directly collected CI artifact:

```text
power-profiles-daemon 0.30-1.1 ii
powerdevil 4:6.3.6-1 ii
tlp un
power-profiles-daemon.service: active
tlp.service: inactive

powerprofilesctl:
  balanced:
    PlatformDriver: placeholder
  power-saver:
    PlatformDriver: placeholder

/sys/devices/system/cpu/cpufreq/policy[0-7]/scaling_driver: acpi-cpufreq
/sys/devices/system/cpu/cpufreq/policy[0-7]/scaling_governor: schedutil
```

No readable `platform_profile_choices`, `platform_profile`, platform-profile class, or `/sys/devices/system/cpu/amd_pstate/status` entry appeared in the supplied output. The user-provided `dpkg-query` result indicates that `power-profiles-daemon` and `powerdevil` are installed; `power-profiles-daemon.service` is active; and TLP is not installed/active. Therefore, this is not explained by a missing daemon, an inactive daemon, or a TLP conflict.

The observed `acpi-cpufreq` driver with `schedutil` governor confirms that generic CPU frequency scaling is active. It does not provide the AMD CPPC EPP backend required by power-profiles-daemon for its AMD CPU profiles. Both profiles are currently backed only by the daemon's `placeholder` driver, matching the KDE "Power profile: Not available" observation.

### Second user-provided read-only collection

The user subsequently supplied these results:

```text
CPPC não exposto
BOOT_IMAGE=/boot/vmlinuz-6.12.122+deb13-amd64 root=UUID=<redacted> ro quiet splash resume=UUID=<redacted>
=== LOGS AMD / ACPI ===
(no matching lines printed)
```

The user-provided `grep -qw cppc /proc/cpuinfo` did not find the `cppc` CPU flag (`X86_FEATURE_CPPC`). This does **not** prove that CPPC is entirely unavailable: the kernel documentation explicitly describes a shared-memory CPPC implementation that uses the `cppc_acpi` helpers even when `X86_FEATURE_CPPC` is not set. The CPU feature flag and the ACPI `_CPC` object are distinct indicators. The missing `amd_pstate/status` path and active `acpi-cpufreq` driver establish that AMD P-State is not active in this boot, but the precise initialization reason (including whether `_CPC` is exposed) remains unverified because the filtered kernel log returned no matching lines.

The supplied `/proc/cmdline` shows kernel image `6.12.122+deb13-amd64` and no `amd_pstate=active` parameter. The UUIDs are intentionally not reproduced in this document. The filtered kernel journal emitted no matching lines for the requested terms. This only establishes that the filtered command produced no matching lines; it does not prove that there are no relevant ACPI/CPPC messages elsewhere in the journal or that the kernel encountered no initialization issue.

Together with the first collection, the currently confirmed state is:
- `power-profiles-daemon` and `powerdevil` installed; daemon active.
- TLP not installed and inactive.
- `balanced` and `power-saver` both report `PlatformDriver: placeholder`.
- No `platform_profile` or `amd_pstate/status` sysfs path was present in the first supplied collection.
- CPUFreq uses `acpi-cpufreq` with `schedutil` on all eight policies.
- The CPPC flag was not found in `/proc/cpuinfo`.
- The kernel-log grep produced no matching lines.

This makes it highly likely that this T495 firmware/kernel combination does not currently expose a hardware backend usable by power-profiles-daemon. The precise root cause (missing ACPI `_CPC`, firmware exposure, kernel support, or another initialization condition) remains unproven. Do not claim that _CPC is absent without direct ACPI/kernel evidence.

No further command-line or kernel changes are justified at this point. Keep the existing `acpi-cpufreq` + `schedutil` configuration rather than forcing `amd_pstate=active`. The existing dynamic CPU frequency scaling works; only the selectable PPD hardware profiles are unavailable. Do not alter or attempt to rewrite the user's boot command line.

### Firmware version reported by the user

The user confirmed that the ThinkPad T495 reports UEFI BIOS version **1.36**. Lenovo's current support listing for T495 types 20NJ/20NK identifies BIOS 1.36 as the current published release, dated 18 June 2026. Lenovo's release notes identify the package as UEFI BIOS 1.36 / ECP 1.36 and describe updates to Windows UEFI CA 2023 and Microsoft KEK2K CA 2023 certificates. The listed notes do not mention AMD CPPC, `amd-pstate`, ACPI `_CPC`, or Linux power-profile support.

The user's confirmation establishes the BIOS version shown on the machine; it does not independently establish the embedded-controller version. No further BIOS update is indicated by the current Lenovo listing, and BIOS settings should not be changed as part of this investigation.

References:
- [Lenovo Brazil — ThinkPad T495 BIOS downloads](https://pcsupport.lenovo.com/br/pt/products/laptops-and-netbooks/thinkpad-t-series-laptops/thinkpad-t495-type-20nj-20nk/downloads/driver-list/component?id=5AC6A815-321D-440E-8833-B07A93E0428C&name=BIOS%2FUEFI)
- [Lenovo — BIOS 1.36 release details](https://think.lenovo.com.cn/support/driver/driverdetail.aspx?DEditid=160290)

### Newer kernel assessment

A newer kernel is a reasonable controlled experiment, but current evidence does not make it a likely guaranteed fix for this particular CPU/platform combination.

- The installed system reports Linux `6.12.122+deb13-amd64`.
- Debian bug [#1153882](https://bugs.debian.org/cgi-bin/bugreport.cgi?bug=1153882) documents an AMD P-State initialization regression in Debian kernels `6.12.111-1` and `6.12.116-1`, including fallback to `acpi-cpufreq` after an `auto_sel` write failure. Debian marks it fixed in `6.12.117-1`. Since the observed T495 kernel is `6.12.122`, that specific regression is already past the fixed version; it must not be assumed to explain this T495 result.
- Debian Trixie stable currently publishes `linux-image-amd64 6.12.122-1`, matching the reported upstream kernel version `6.12.122` on the T495. Debian package search currently lists `linux-image-amd64 7.3.8-1~bpo13+1` in Trixie Backports; this is the current package candidate to evaluate, not a recommendation to replace the installed kernel.
- Linux 6.12's AMD P-State documentation describes support for only some Zen 2/Zen 3 processors and requires a valid ACPI `_CPC` object. AMD identifies the Ryzen 7 PRO 3700U as Picasso, 12 nm. Therefore, upstream documentation does not establish AMD P-State support for this CPU. A newer kernel can contain fixes and more platform quirks, but cannot safely be assumed to enable `amd-pstate` for this Picasso processor.
- Lenovo's `thinkpad_acpi` history explicitly disabled unusable platform-profile reporting on AMD Lenovo platforms when the required MMC capability was unavailable. Later ThinkPad profile work for newer models is not evidence that the older T495 firmware exposes a working profile interface.
- The newer kernel is therefore worth evaluating only as a reversible, isolated test. Do not replace the working `6.12.122` kernel or upgrade the daily installed T495 system solely to chase the KDE selector.

References:
- [Debian bug #1153882 — regression fixed in 6.12.117](https://bugs.debian.org/cgi-bin/bugreport.cgi?bug=1153882)
- [Debian Trixie stable kernel package](https://packages.debian.org/trixie/amd64/linux-image-amd64)
- [Debian Trixie Backports kernel package](https://packages.debian.org/trixie-backports/amd64/linux-image-amd64)
- [Linux 6.12 AMD P-State support requirements](https://www.kernel.org/doc/html/v6.12/admin-guide/pm/amd-pstate.html)
- [AMD Ryzen 7 PRO 3700U specifications](https://www.amd.com/pt/support/downloads/drivers.html/processors/ryzen-pro/ryzen-pro-3000-series/amd-ryzen-7-pro-3700u.html)
- [Lenovo AMD ThinkPad platform-profile limitation in thinkpad_acpi](https://kernel.googlesource.com/pub/scm/linux/kernel/git/mcgrof/linux/%2B/refs/tags/platform-drivers-x86-v5.17-2)

### Hardware/backend hypothesis

The Debian Trixie `power-profiles-daemon` 0.30 README says its AMD CPU power-saving backend requires CPPC support, a laptop/workstation platform, and `amd_pstate` in `active` mode when no usable `platform_profile` provider is available. If those conditions are not met, the daemon may select a placeholder driver rather than a hardware-backed profile.

The kernel 6.12 AMD P-State documentation says initialization requires the ACPI `_CPC` entry and describes support as applying to some Zen 2/Zen 3 processors. AMD identifies the Ryzen 7 PRO 3700U as Picasso. The published documentation does not establish that this exact T495 CPU/firmware combination exposes the required `_CPC` interface or a usable `platform_profile` provider. Therefore, do not assume that adding `amd_pstate=active` will work or is safe for this machine.

A public Arch Linux forum report describes the same T495 + Ryzen 7 PRO 3700U combination and the same “Power profile: Not available” message, even with `power-profiles-daemon` installed and running; its `powerprofilesctl` output showed placeholder drivers. This is useful corroboration, not proof of the state of the user's previously installed BLACKSTAR-LINUX system or a confirmed fix.

References:
- [Debian Trixie power-profiles-daemon 0.30 README](https://sources.debian.org/src/power-profiles-daemon/0.30-1.1/README.md)
- [Linux 6.12 AMD P-State documentation](https://www.kernel.org/doc/html/v6.12/admin-guide/pm/amd-pstate.html)
- [AMD Ryzen 7 PRO 3700U specifications](https://www.amd.com/pt/support/downloads/drivers.html/processors/ryzen-pro/ryzen-pro-3000-series/amd-ryzen-7-pro-3700u.html)
- [ThinkPad T495 power-profile report](https://bbs.archlinux.org/viewtopic.php?id=300320)

### Read-only diagnosis required before changes

Run the following on the installed T495 system and share the output after reviewing it for private details. These commands only inspect installed packages, services, sysfs and the current boot's kernel log; they do not change power settings:

```bash
echo "=== Pacotes ==="
dpkg-query -W -f='${Package} ${Version} ${db:Status-Abbrev}\n' power-profiles-daemon powerdevil tlp 2>/dev/null || true

echo "=== Serviços ==="
systemctl is-active power-profiles-daemon.service 2>&1 || true
systemctl is-active tlp.service 2>&1 || true

echo "=== Perfis e backend ==="
powerprofilesctl 2>&1 || true

echo "=== Interfaces do kernel ==="
for f in \
  /sys/firmware/acpi/platform_profile_choices \
  /sys/firmware/acpi/platform_profile \
  /sys/class/platform-profile/*/choices \
  /sys/class/platform-profile/*/profile \
  /sys/devices/system/cpu/amd_pstate/status \
  /sys/devices/system/cpu/cpufreq/policy*/scaling_driver \
  /sys/devices/system/cpu/cpufreq/policy*/scaling_governor; do
  if [ -r "$f" ]; then
    printf '%s: ' "$f"
    cat "$f"
  fi
done

echo "=== Mensagens do kernel relacionadas ==="
sudo journalctl -b -k --no-pager |
  grep -Ei 'amd[-_]pstate|CPPC|_CPC|platform.?profile|acpi-cpufreq' |
  tail -n 60
```

### Policy

Until the read-only report is reviewed:
- Do not add `amd_pstate=active` to GRUB or change the boot line.
- Do not force a CPUFreq governor or write directly to sysfs.
- Do not install TLP as a workaround; avoid running competing power-management policies.
- Do not change BIOS/UEFI settings, kernel, or battery charge thresholds.
- Keep the existing automatic suspend, lid, brightness and battery behavior intact.

If the machine exposes no supported platform profile and the CPU/firmware does not provide the AMD P-State prerequisites, the correct result may be to keep KDE's profile selector unavailable on this model while retaining normal PowerDevil battery, brightness and suspend functions. Do not simulate profile choices that have no hardware-backed effect.

## TLP-PD alternative — isolated evaluation only

The Debian Trixie Backports alternative is documented in [T495 TLP-PD test plan](T495-TLP-PD-TEST-PLAN.md). It may provide KDE-selectable profiles through TLP's D-Bus compatibility daemon while using CPUFreq controls available to `acpi-cpufreq`; it does not enable AMD P-State or CPPC. Do not install it on the user's daily system or include it in the universal ISO without a successful physical test on a separate installation.

### Updated CPUFreq and package-index report — 25/12/2026

The user supplied another read-only collection from the installed T495. All eight CPUFreq policies (`policy0` through `policy7`) reported `acpi-cpufreq`, current governor `schedutil`, and available governors `performance schedutil`. Therefore, no `powersave`, `ondemand`, or `conservative` governor was available in that boot. Do not copy generic TLP examples that select `powersave`, and do not force `performance` without a measured reason. This result does not change the earlier conclusion that AMD P-State is not active.

The same user report showed APT candidates only from `trixie/main`: TLP `1.8.0-1` (not installed), `power-profiles-daemon` `0.30-1.1` (installed), and no local candidate for `tlp-pd`. Debian publishes TLP and TLP-PD `1.10.2-2~bpo13+1` in Trixie Backports, but that suite is not visible in the supplied local APT policy output. The output alone does not prove whether Backports is absent from sources or its package index is stale.

**Revised decision:** keep `acpi-cpufreq + schedutil` and the existing PPD on the daily installation. Do not add Backports or install TLP/TLP-PD just to make the KDE selector available. TLP-PD can expose the KDE D-Bus profile interface, but with only two CPUFreq governors it cannot provide three distinct CPU governor states, and it does not enable CPPC, AMD P-State or AMD EPP. Consider it only in a separate test installation if evaluating TLP's broader battery/device policies is independently worthwhile. Detailed evidence and the conditional test procedure are in [T495 TLP-PD test plan](T495-TLP-PD-TEST-PLAN.md).

## Physical T495 inventory supplied by the user — 26/12/2026

The user ran audit helper version 1.1 on the installed Debian 13 Trixie system. This is a user-supplied report, not an independently collected CI artifact. The report is useful for identifying device IDs and loaded drivers; enumeration/binding alone does not prove that every feature passed an interactive test.

### Platform and security

- DMI product/board identifier: `20NKS35T00`.
- BIOS reported: `R12ET66W (1.36)`, release date shown by DMI as `05/05/2026`.
- Boot mode: UEFI.
- Secure Boot: enabled.
- TPM: `tpm0` exposed.
- OS: Debian GNU/Linux 13 (Trixie), x86_64.
- Kernel: `6.12.122+deb13-amd64`.
- CPU: AMD Ryzen 7 PRO 3700U with Radeon Vega Mobile Graphics, 4 cores / 8 threads.

Preserve UEFI, Secure Boot and TPM. Do not disable security features as a driver workaround. The microcode revision was not captured by audit helper 1.1 because its combined grep stopped after the first matching `model name` line; helper 1.3 separates the model and microcode queries.

### PCI and USB devices identified

| Component | Detected device | Driver / current evidence | Status |
|---|---|---|---|
| Integrated GPU | AMD Picasso/Raven 2, `1002:15d8` | `amdgpu` bound | Driver binding confirmed; user previously reported video playback. Display outputs and suspend/resume still need testing. |
| Wi-Fi | Intel Wireless-AC 9260, `8086:2526`, subsystem `8086:0014` | `iwlwifi` bound | Driver binding confirmed; earlier connected Wi-Fi was reported. Roaming and reconnect after resume still need testing. |
| Bluetooth | Intel AC 9260 Bluetooth adapter, USB `8087:0025` | USB device enumerated | Enumeration confirmed; pairing and reconnect not yet validated in this report. |
| Ethernet | Realtek RTL8111/8168, `10ec:8168`, Lenovo subsystem `17aa:5125` (two PCI functions/devices listed) | `r8169` bound to both entries | Driver binding confirmed; user previously reported basic wired Ethernet. Keep the standard in-kernel driver. |
| USB controllers | AMD Raven USB 3.1 `1022:15e0` / `1022:15e1` | `xhci_hcd` bound | Controller binding confirmed; user previously reported basic USB/flash-drive operation. USB-C, PD and DP Alt Mode need separate tests. |
| Internal audio codec | Realtek ALC257, `10ec:0257`, subsystem `17aa:5125` | `snd_hda_intel`; PipeWire 1.4.2 with PulseAudio compatibility | Exact codec/subsystem confirmed; user previously reported basic audio. Microphone, headphone jack and mute keys remain to be validated. |
| AMD audio coprocessor | AMD ACP3x, `1022:15e2` | `snd_pci_acp3x` bound | Binding confirmed; do not add alternate SOF/ACP modules without a reproducible issue. |
| HDMI/DP audio | AMD Raven HDMI/DP audio, `1002:15de` | `snd_hda_intel` bound | Controller present; external display audio still needs testing. |
| Webcam | IMC Networks camera, USB `13d3:5415` | USB enumeration only | Device detected; `uvcvideo` binding and actual camera capture were not captured. |
| Fingerprint reader | Synaptics Prometheus MIS, USB `06cb:00bd` | USB enumeration only | Device detected; enrollment/verification and required firmware state are not yet confirmed. |
| NVMe | SanDisk/WD PCIe NVMe, `15b7:5006` | `nvme` bound | Controller binding confirmed; no storage errors were reported by the filtered kernel-warning section. |

The libfprint Synaptics driver supports the Prometheus MIS family including USB ID `06cb:00bd`; the driver originated in libfprint 1.90.0 and Debian Trixie ships `libfprint-2-2` 1.94.9-1 with `fprintd` 1.94.5-2. This is a credible upstream-supported path for this exact sensor, not proof of successful operation on this laptop. Historical reports for T495/T490 systems note that the Prometheus reader may require the Synaptics Prometheus and Prometheus Configuration firmware from LVFS before enrollment works. Do not enable LVFS testing remotes, flash fingerprint firmware, replace libfprint, or change PAM based only on USB enumeration. First check the installed Debian packages and stable fwupd/LVFS device metadata; only then plan an optional enrollment/verification test with password fallback intact. Do not require fingerprint authentication as part of the default installation.

### Firmware audit correction

Audit helper 1.1 checked for an `/iwlwifi` directory under `/lib/firmware`. This was an incorrect assumption for Debian Trixie amd64: Debian packages the Intel firmware files directly under `/usr/lib/firmware`, for example `iwlwifi-9260-th-b0-jf-b0-46.ucode`, rather than requiring an `/iwlwifi` directory. The helper's message `/lib/firmware/iwlwifi: absent` is therefore a **false negative**, not evidence of missing firmware.

The same report shows the PCI device bound to `iwlwifi`, a Bluetooth USB device present, and no matching kernel firmware warning in the filtered warning excerpt. In addition, the BRASIL live package manifest already includes `firmware-iwlwifi`. Do not install a different firmware source or copy vendor firmware manually based on this audit 1.1 message. Helper 1.4 checks the package state and the flat Debian Trixie `iwlwifi-9260*.ucode` filenames in `/usr/lib/firmware`.

The `amdgpu`, `rtw88` and `rtl_bt` directory checks found those directories present. Since the actual WLAN adapter is Intel, Realtek WLAN firmware is not a requirement for this particular unit, although it remains useful in the universal ISO for other hardware variants.

### Input devices and platform controls

- `thinkpad_acpi` platform driver directory and device are present.
- ThinkPad `hotkey_mask` and `hotkey_all_mask` sysfs attributes are readable.
- AMDGPU backlight interface `amdgpu_bl0` is present, with maximum brightness value 255.
- The audit helper 1.1 did not have `libinput` installed and did not collect `/proc/bus/input/devices`; touchpad and TrackPoint identity/driver therefore remain unverified in this report.
- The camera and fingerprint reader are visible on USB, but audit v1.1 did not establish their functional driver paths. Audit v1.3 now lists `/sys/class/video4linux` capture nodes and their bound drivers where exposed.

Helper 1.3 added kernel input-device names/handlers (without physical paths), USB topology/driver bindings, camera/V4L2 nodes and drivers, DRM connector status/modes, and package-state collection so the audit could close these gaps without installing diagnostic utilities.

### Battery, thermal and power interpretation

- AC adapter reported online; battery was charging.
- The battery reported `capacity: 99`, which is its **state of charge**, not battery health. Energy now/full were reported, but design capacity/cycle count were not collected, so this report cannot calculate wear.
- The sampled battery power was about 3.92 W while charging. It is a point-in-time reading, not an idle-power measurement.
- CPU Tctl/edge readings were about 61–62 °C and both fan tachometers reported 2700 RPM at the time of collection. Workload, ambient temperature and thermal steady state were not recorded; these numbers alone do not establish overheating or a cooling fault.
- The `amdgpu` sensor reported a GPU temperature of 0.0 °C, which should not be treated as a valid thermal measurement.
- One sensor reported `pwm1: 128%`; do not interpret this as a verified fan percentage or attempt to control it. Firmware fan control remains untouched.
- `powerprofilesctl get` returned `balanced`. This reports the selected profile label only; it does not contradict the earlier full `powerprofilesctl` report where both profiles used the `placeholder` backend. The helper 1.3 captures the complete profile/backend listing and CPUFreq interfaces.

The filtered kernel-warning section printed no matching lines. This is useful but limited: it is not a complete journal review and does not prove the absence of every kernel or device issue.

### Follow-up audit v1.3 — user-provided report, 26/12/2026

The report's Bluetooth controller listing included the machine hostname. Helper v1.4 now detects the local hostname and passes it to the existing redactor before writing the report. The report above remains a user-supplied v1.3 capture; this privacy-only change does not invalidate the hardware findings or require another inventory run.


The user ran the updated read-only audit helper version 1.3. This report closes several earlier inventory gaps. These remain observations from the user's machine, not automated physical validation by CI.

#### Inputs and webcam

- Kernel input inventory now lists `SynPS/2 Synaptics TouchPad` with `mouse1 event8`.
- It lists `TPPS/2 Elan TrackPoint` with `mouse2 event9`.
- `ThinkPad Extra Buttons` is present as `Vendor=17aa Product=5054`, with keyboard/rfkill handlers; `thinkpad_acpi` remains exposed.
- USB topology binds the Intel Bluetooth interface to `btusb`.
- The IMC Networks camera (`13d3:5415`) is bound to `uvcvideo`; `/sys/class/video4linux/video0` and `video1` are present.
- V4L2 capture was not tested because `v4l2-ctl` is not installed. Do not add it solely to the universal ISO; use an available camera application for a functional test if one is already installed.

The touchpad/TrackPoint and webcam driver paths are now detected, but interactive behavior still needs testing: gestures, palm rejection, TrackPoint scrolling, camera capture, privacy indicator and camera wake after suspend.

#### Intel Wi-Fi firmware and CPU microcode

- CPU microcode revision exposed by `/proc/cpuinfo`: `0x8108109`.
- Package state: `amd64-microcode 3.20250311.1` and `intel-microcode 3.20260925.1~deb13u1` are installed. The Ryzen platform uses the AMD microcode package; the Intel microcode package remains harmless in a universal installation but is not used by this AMD CPU.
- `firmware-iwlwifi 20250410-2` is installed.
- The actual Intel Wireless-AC 9260 firmware images are present under `/usr/lib/firmware`: `iwlwifi-9260-th-b0-jf-b0-38.ucode` and `iwlwifi-9260-th-b0-jf-b0-46.ucode`.
- The PCI WLAN interface remains bound to `iwlwifi`, Bluetooth is enumerated and bound to `btusb`, and the filtered kernel-warning query returned no matching lines.

This resolves the previous audit v1.1 firmware false-negative. Do not copy firmware manually or add an alternate source.

#### Fingerprint reader and fwupd

The Synaptics Prometheus MIS reader (`06cb:00bd`) is still enumerated on USB as a vendor-specific device and has no kernel USB class driver in `lsusb -t`. This is not by itself a failure: the Prometheus/libfprint and fwupd paths communicate with the USB device from userspace.

The report confirms the following Debian packages are already installed:
- `fprintd 1.94.5-2`
- `libfprint-2-2 1:1.94.9-1`
- `libpam-fprintd 1.94.5-2`
- `fwupd 2.0.20-1~deb13u1`

The upstream T495 hardware notes list USB ID `06cb:00bd` as a working Prometheus fingerprint reader and state that fwupd can provide Synaptics Prometheus firmware. This is a lead for the next read-only check, not proof that this individual unit has suitable firmware or successful biometric operation.

Before enrollment, use only these read-only fwupd queries:
`fwupdmgr get-devices` and `fwupdmgr get-updates`.
Do not run `refresh`, `update`, `install`, `local-install`, `switch-branch`, or enable a testing remote as part of this diagnosis. Inspect the listed device/firmware versions and available releases first. The Debian fwupdmgr manual identifies `get-devices` and `get-updates` as queries, while `refresh` downloads remote metadata and `update/install` deploy firmware.

Next read-only commands for the user (no `sudo` required):

```bash
echo "=== fwupd: dispositivos detectados ==="
fwupdmgr get-devices

echo "=== fwupd: atualizações disponíveis no metadata já configurado ==="
fwupdmgr get-updates
```

These queries only display device and available-release information. If the command shows no device or no update, that is a result to investigate—not a reason to enable an LVFS testing remote automatically. Review and redact serial numbers before sharing the output. Do not execute any deployment or metadata-changing command during this check.

Only after reviewing the installed Prometheus firmware and available signed LVFS release should an optional update be considered. If a firmware update is ever warranted, document the exact current/target versions, release notes, power/AC conditions and rollback limitations first. Do not change PAM or make fingerprint authentication mandatory. Password login must remain available.

#### Battery capacity and thermals

The new power-supply readings provide enough data to estimate battery wear:

- Reported charge `capacity`: 99% (state of charge, not health).
- `energy_full`: 37.86 Wh.
- `energy_full_design`: 50.50 Wh.
- `cycle_count`: 174.
- Estimated full-charge capacity relative to design: `37.86 / 50.50 ≈ 75.0%`; estimated capacity loss is approximately 25%.

This is an ACPI-reported estimate and may vary with calibration/firmware. The earlier screenshot's approximate 75% battery health is consistent with this estimate. Do not attempt to correct it by changing charge thresholds or installing a battery-control daemon. Retain the current charging behavior.

At this particular sample, CPU Tctl/GPU edge were approximately 76–77 °C and both fan tachometers about 3200 RPM, with AC connected and battery charging. No workload or ambient temperature was recorded. This single sample does not prove overheating or a fan fault. The GPU sensor's `0.0 °C` and `pwm1: 128%` are not valid values to use for thermal tuning. Do not write fan or PWM controls.

#### Display and power backend

- Internal panel connector `eDP-1` was connected at `1366x768`.
- `DP-1`, `DP-2` and `HDMI-A-1` were disconnected during this sample; external display capability is not tested by a disconnected connector.
- Backlight `amdgpu_bl0` remains present, maximum 255.
- PPD continues to show `placeholder` for `balanced` and `power-saver`; selected profile is `balanced`.
- CPUFreq remains `acpi-cpufreq` + `schedutil`, with only `performance` and `schedutil` offered by all eight policies; `amd_pstate/status` remains unavailable.

Therefore the earlier power-profile conclusion is unchanged. Do not install TLP-PD or force a governor to address the KDE label.

References:
- [ArchWiki — Lenovo ThinkPad T495 (device-specific notes)](https://wiki.archlinux.org/title/Lenovo_ThinkPad_T495)
- [Debian Trixie — fwupdmgr manual](https://manpages.debian.org/trixie/fwupd/fwupdmgr.1.en.html)
- [Debian Trixie — fprintd package](https://packages.debian.org/trixie/fprintd)
- [fwupd — Synaptics Prometheus plugin protocol notes](https://chromium.googlesource.com/chromiumos/third_party/fwupd/+/refs/heads/factory-guybrush-14600.B/plugins/synaptics-prometheus/)

### fwupd inventory supplied by the user — 26/12/2026

The user supplied the output of `fwupdmgr get-devices` and `fwupdmgr get-updates` from the installed T495. This output contains device serial numbers; they are deliberately not reproduced here.

#### Synaptics Prometheus fingerprint firmware

- The Prometheus fingerprint device is recognized by fwupd, with current firmware version `10.01.4028721`.
- Its Prometheus (IOTA Config) companion is recognized with current version `0028` and minimum version `0028`.
- Both devices are marked updateable and support signed payloads in the device inventory.
- The subsequent `fwupdmgr get-updates` result lists both Prometheus components under devices with the latest firmware available and reports no pending update.

This is a strong positive result: the configured fwupd metadata considers both the reader firmware and IOTA configuration current. Do not enable a testing remote, manually flash firmware or downgrade either component. No fingerprint firmware update is recommended now.

The firmware result alone did not prove that libfprint could enroll or verify a finger on this installation. Debian Trixie already has `fprintd 1.94.5-2`, `libfprint-2-2 1:1.94.9-1` and `libpam-fprintd 1.94.5-2`; the user subsequently completed the functional enrollment and verification test documented below.

Optional user-controlled functional test, only if fingerprint login is desired:

```bash
echo "=== Impressões já cadastradas para a conta atual ==="
fprintd-list "$USER"

echo "=== Cadastro do indicador direito (armazena um modelo biométrico local) ==="
fprintd-enroll -f right-index-finger

echo "=== Verificação do indicador cadastrado ==="
fprintd-verify -f right-index-finger
```

Enrollment stores a biometric template locally (by default under `/var/lib/fprint/`). It is not a read-only diagnostic. Run it only when the user chooses to test fingerprint authentication, under the normal user account with a working desktop authorization agent; do not run it with `sudo` for the root account. Keep password login as fallback and do not alter PAM or make fingerprint a requirement. The Debian `fprintd` manual documents `fprintd-enroll`, `fprintd-list` and `fprintd-verify` and confirms enrollment/verification use the current account when no username is supplied.

#### User-reported functional result

The user ran the following tests on the installed T495 system:

- `fprintd-list` detected the Synaptics device and initially showed no enrolled fingers for the current account.
- `fprintd-enroll -f right-index-finger` completed successfully with `enroll-completed`. One scan retry was requested during capture; subsequent stages passed and enrollment finished normally.
- `fprintd-verify -f right-index-finger` returned `verify-match (done)` for the enrolled right index finger.

This confirms sensor access, local enrollment and fingerprint matching through the installed `fprintd`/libfprint stack.

#### User-provided PAM inspection — 25/12/2026

The user supplied read-only inspection results from the installed T495:

- `/usr/share/pam-configs/fprintd` exists but declares `Default: no`.
- `/etc/pam.d/common-auth` contains the `pam_unix.so` password path and does not contain `pam_fprintd.so`.
- `/etc/pam.d/sddm` includes `common-auth`.
- The KDE package provides separate PAM service definitions under `/usr/lib/pam.d/kde` and `/usr/lib/pam.d/kde-fingerprint`.
- The `kde` service includes `common-auth`; the `kde-fingerprint` service invokes `pam_fprintd.so` independently.
- Installed versions reported by the user include `libkscreenlocker6 6.3.5-1`, `plasma-workspace 4:6.3.6-2`, `sddm 0.21.0+git20250502.4fe234b-2`, `fprintd 1.94.5-2`, and `libpam-fprintd 1.94.5-2`.

The Debian Trixie KScreenLocker 6.3.5 source confirms that the greeter creates an interactive password authenticator using the `kde` PAM service and separate non-interactive fingerprint and smartcard authenticators using `kde-fingerprint` and `kde-smartcard`. The package's greeter build defaults the password service to `kde` and fingerprint service to `kde-fingerprint`. Its fallback greeter displays the fingerprint prompt when the fingerprint authenticator is available. This design permits fingerprint unlock while preserving the separate password path; it does not require enabling the global `fprintd` profile in `common-auth`.

**Decision:** do not run `pam-auth-update --enable fprintd`, do not edit PAM files, and do not change SDDM or `sudo` authentication. The KDE lock-screen path is already supplied by the installed package and its dedicated PAM service. The user subsequently performed the physical KDE lock-screen test and confirmed that fingerprint unlock **worked**. This validates the fingerprint unlock path on the installed T495/Plasma session. The user also confirmed the separate password fallback during this test? No: password fallback was recommended as a test step, but no explicit result was reported; retain it as required behavior and do not claim that fallback was physically re-tested.

SDDM login and `sudo` fingerprint authentication are not enabled or validated and are outside this test. SDDM login and `sudo` fingerprint authentication are not enabled or validated and are outside this test. Keep password authentication available at all times.

References:
- [Debian Trixie — KScreenLocker 6.3.5 greeter build defaults](https://sources.debian.org/src/kscreenlocker/6.3.5-1/greeter/CMakeLists.txt/)
- [Debian Trixie — KScreenLocker 6.3.5 greeter authenticator initialization](https://sources.debian.org/src/kscreenlocker/6.3.5-1/greeter/greeterapp.cpp/)
- [Debian Trixie — KScreenLocker fallback greeter](https://sources.debian.org/src/kscreenlocker/6.3.5-1/greeter/fallbacktheme/Greeter.qml)
- [Debian Trixie — KScreenLocker PAM service files](https://sources.debian.org/src/kscreenlocker/6.3.5-1/debian/pam.d/)

#### Other fwupd devices

- The Lenovo `System Firmware` ESRT device reports version `0.1.54`, status `Success`; fwupd lists it among devices with the latest firmware available. This ESRT entry is not the same version field as the DMI BIOS version `1.36`.
- The UEFI `dbx` revocation database reports version `20260707` and is listed as current in the configured fwupd metadata.
- The AMD Ryzen 7 PRO 3700U microcode/device inventory reports `0x08108109`, matching the v1.3 audit's `/proc/cpuinfo` value `0x8108109`.
- fwupd reports no available update for the WDC/SanDisk PC SN730 NVMe SSD.
- The TPM appears as an internal Nuvoton device with firmware `7.2.2.0`. The `get-updates` output did not list a TPM update, so do not infer that a TPM firmware update is available or needed.

Overall, the fwupd result does not justify a firmware operation. Keep BIOS 1.36, Secure Boot and TPM unchanged. Firmware state is already considered current by the configured fwupd metadata for Prometheus, IOTA Config, System Firmware and UEFI dbx.

References:
- [Debian Trixie — fprintd manual](https://manpages.debian.org/trixie/fprintd/fprintd.1.en.html)
- [Debian Trixie — fprintd package](https://packages.debian.org/trixie/fprintd)
- [ArchWiki — Lenovo ThinkPad T495 fingerprint sensor](https://wiki.archlinux.org/title/Lenovo_ThinkPad_T495)
- [fwupd — Synaptics Prometheus plugin protocol](https://chromium.googlesource.com/chromiumos/third_party/fwupd/+/refs/heads/factory-guybrush-14600.B/plugins/synaptics-prometheus/)

### Resulting compatibility priorities

The inventory provides good evidence that the core Linux drivers are binding to the T495 hardware without custom vendor drivers: `amdgpu`, `iwlwifi`, `r8169`, `snd_hda_intel`, `snd_pci_acp3x`, `xhci_hcd`, `nvme` and `thinkpad_acpi`. Continue using the Debian kernel and firmware packages already selected; do not add model-specific kernel parameters, out-of-tree drivers or competing power managers without a reproducible hardware failure.

Physical input/display controls confirmed by the user on the installed T495:
- Touchpad: pointer movement, click, two-finger scrolling and gestures — passed.
- TrackPoint: pointer movement, buttons and middle-button scrolling — passed.
- Fn hotkeys: volume, mute and display-brightness controls — passed.
- Display brightness adjustment and on-screen indicator (OSD) — passed.

These are user-reported physical tests; no automated hardware test is implied.

Remaining high-value physical tests, in priority order:
1. Verify external display connectors (HDMI and USB-C DisplayPort), where available.
2. Verify Wi-Fi roaming and Bluetooth pairing/reconnect after suspend/resume.
3. Verify webcam capture and microphone/headphone routing.
4. Test USB-C power delivery and DisplayPort, HDMI and microSD reader if physically available.
5. Fingerprint enrollment and scan verification have passed; display-manager/KDE unlock and PAM login integration remain optional, untested, and must retain password fallback.
6. Record suspend/resume results on AC and battery, including all network/audio/input devices after wake.
7. Repeat battery and thermal measurements under recorded idle and sustained-load conditions before changing any power policy.

No package, kernel, firmware, BIOS, GRUB, Secure Boot, TPM, fan policy or battery threshold was changed as part of this inventory. No new ISO is required for these documentation and audit-helper improvements.

## BRASIL design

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
- [ ] Boot BRASIL live media on the physical T495 in UEFI mode.
- [ ] Confirm storage detection, live networking and package repository access.
- [ ] Install to a disposable target or spare drive before any production installation.
- [ ] Validate SDDM and Plasma Wayland; test X11 only if required by a demonstrated compatibility issue.
- [ ] Confirm firmware packages are available from the configured Debian repositories and load without errors.

### Phase 3 — devices and desktop
- [x] Validate Wi-Fi, Bluetooth and wired Ethernet — user-reported physical tests passed.
- [x] Validate touchpad gestures/scroll/click, TrackPoint movement/buttons/middle-button scroll, tested Fn hotkeys (volume/mute/brightness), brightness adjustment and OSD — user-reported physical tests passed.
- [x] Validate camera, microphone and headphone jack — user-reported physical tests passed. Speaker and mute-control coverage remains unspecified.
- [x] Validate internal panel brightness and OSD — user-reported physical test passed.
- [x] Validate HDMI and USB-C basic operation — user-reported physical tests passed. Resolution/refresh-rate, hotplug and USB-C DisplayPort Alt Mode remain unspecified.
- [x] Validate USB ports, microSD read/write and fingerprint enrollment/verification — user-reported physical tests passed. WWAN remains untested.

### Phase 4 — power, thermals and reliability
- [ ] Measure idle and light-load power on AC and battery using repeatable conditions.
- [ ] Verify CPU frequency scaling and thermal throttling under sustained load.
- [x] Validate suspend/resume on battery and AC power — user-reported physical tests passed. Exact cycle count and long-duration reliability were not specified.
- [x] Verify basic operation after resume — Wi-Fi and Bluetooth were explicitly confirmed by the user; the status of every other device after each cycle was not specified.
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


## Atualização dos testes físicos reportados pelo usuário

Os testes abaixo foram reportados pelo usuário após as seções anteriores deste documento. Eles atualizam os estados de validação que antes apareciam como "Not tested", "não documentado" ou "unknown". São testes físicos manuais no ThinkPad T495 com a instalação anterior, ainda denominada BLACKSTAR-LINUX; não representam testes automatizados nem validação em todos os modelos T495.

| Componente / função | Resultado físico reportado |
|---|---|
| Touchpad | Movimento, clique, rolagem com dois dedos e gestos — aprovado |
| TrackPoint | Movimento, botões e rolagem pelo botão central — aprovado |
| Teclas Fn | Volume, mudo e brilho — aprovado |
| Brilho interno e OSD | Ajuste de brilho e indicador visual — aprovado |
| Webcam | Funcionando — aprovado |
| Microfone | Captura de áudio funcionando — aprovado |
| Wi-Fi | Funcionando — aprovado |
| Bluetooth | Funcionando — aprovado |
| Suspensão e retomada | Funcionando; Wi-Fi e Bluetooth permanecem funcionais após a retomada — aprovado |
| HDMI | Funcionando — aprovado |
| USB-C | Funcionando — aprovado |
| Leitor microSD | Funcionando — aprovado |
| Conector de fone de ouvido | Funcionando — aprovado |
| Áudio pela saída HDMI | Funcionando — aprovado |
| Leitor de impressão digital | Cadastro e verificação aprovados; desbloqueio da sessão KDE confirmado anteriormente |

### Limites do que foi validado

- A confirmação de HDMI e USB-C não especifica resolução, taxa de atualização, Power Delivery, dock ou DisplayPort Alt Mode. O áudio pela saída HDMI foi confirmado separadamente pelo usuário.
- O usuário confirmou leitura e escrita no microSD. O modelo/capacidade do cartão e testes prolongados de integridade não foram especificados.
- O usuário confirmou suspensão e retomada tanto na bateria quanto conectado à energia. Wi-Fi e Bluetooth foram explicitamente confirmados após a retomada. Quantidade de ciclos e confiabilidade prolongada não foram especificadas.
- A webcam e o microfone foram confirmados separadamente; não inferir validação de obturador/LED de privacidade ou de todas as rotas PipeWire. O conector de fone de ouvido também foi confirmado, sem avaliação detalhada de qualidade.
- Os resultados são específicos do equipamento testado e foram reportados pelo usuário. Não generalizar automaticamente para todas as variantes do ThinkPad T495.

### Atualização da prioridade de validação

Os itens acima deixam de ser pendências para este equipamento e configuração. Permanecem como validações opcionais ou ainda não confirmadas: qualidade/resolução e hotplug de monitores externos, USB-C Power Delivery/docks, testes prolongados de integridade do microSD, rotas de áudio adicionais, comportamento térmico sob carga sustentada e autonomia da bateria.

Nenhuma alteração de pacote, kernel, firmware, BIOS, GRUB, Secure Boot, TPM, política de energia ou conteúdo da ISO foi necessária para registrar estes resultados. Esta atualização é documental; não exige gerar uma nova ISO.


## Validação da ação AMDGPU do Power Profiles Daemon — 25/12/2026

O usuário realizou um teste manual no ThinkPad T495 instalado com a versão anterior, denominada BLACKSTAR-LINUX, usando o Power Profiles Daemon 0.30. A ação oficial `amdgpu_dpm` foi habilitada com `powerprofilesctl configure-action amdgpu_dpm --enable`. A ação passou a aparecer como `Enabled: True` em `powerprofilesctl list-actions`.

O usuário então alternou os perfis e observou os seguintes valores em `/sys/class/drm/card0/device/power_dpm_force_performance_level`:

| Etapa | Perfil PPD | Valor DPM observado |
|---|---|---|
| Antes do teste | balanced | `auto` |
| Após selecionar `power-saver` | power-saver | `low` |
| Após restaurar `balanced` | balanced | `auto` |

O comando final `powerprofilesctl get` confirmou `balanced`. Isso valida, neste equipamento e nesta instalação, que a ação `amdgpu_dpm` do PPD altera o controle DPM da GPU AMDGPU de `auto` para `low` no perfil de economia e restaura `auto` ao retornar ao perfil equilibrado.

### Limites e decisão

- É um teste manual reportado pelo usuário, não um teste automatizado ou resultado de CI.
- A validação confirma a aplicação do controle DPM; não mede economia real de energia, temperatura, desempenho, estabilidade sob carga ou autonomia.
- Os perfis do PPD continuam mostrando `PlatformDriver: placeholder`. A ação AMDGPU funciona independentemente de existir um backend de perfil de plataforma para a CPU.
- O sistema expõe `acpi-cpufreq` com `schedutil` e `performance`; isso não foi alterado por este teste.
- A ação `amdgpu_panel_power` permanece desabilitada. A interface `panel_power_savings` não foi encontrada na inspeção fornecida; não habilitar nem anunciar economia de painel como suportada.
- Não foram alteradas frequências manualmente, parâmetros de kernel, BIOS, firmware, GRUB, Secure Boot, TPM ou serviços. O perfil foi restaurado para `balanced`.

**Decisão para a distribuição:** manter a ação oficial `amdgpu_dpm` como candidata à habilitação condicional pelo Power Profiles Daemon em hardware AMDGPU compatível. Antes de adotá-la como padrão universal, validar a detecção de hardware e comportamento em outras GPUs AMD, bem como confirmar a compatibilidade com a versão do PPD empacotada no Debian alvo. Não criar um serviço concorrente nem escrever diretamente em sysfs quando o PPD já oferece a integração.


## Controle padrão de energia da Radeon — ThinkPad T495

O relatório físico fornecido pelo usuário em 25/12/2026 validou, neste T495
(Ryzen 7 PRO 3700U, Radeon Vega 10, PCI `1002:15d8`), a ação oficial
`amdgpu_dpm` do Power Profiles Daemon 0.30:

| Perfil PPD | `power_dpm_force_performance_level` observado |
|---|---|
| Equilibrado | `auto` |
| Economia de energia | `low` |
| Equilibrado novamente | `auto` |

Essa ação controla a GPU AMDGPU, não o CPUFreq. Os perfis da CPU continuam
com `PlatformDriver: placeholder` e o driver de frequência permanece
`acpi-cpufreq` + `schedutil`. Não anunciar isso como correção do seletor
de perfis da CPU nem como uma medição comprovada de autonomia.

O pacote Debian `brasil-t495-power` é incluído na ISO e permanece instalado
no sistema instalado a partir dela. A sessão live é detectada por
`/run/live/medium` e não recebe a alteração: assim, a primeira ativação
acontece no sistema já instalado. No primeiro boot de um ThinkPad T495
compatível, um serviço systemd confirma fabricante, família 20NJ/20NK, GPU
PCI `1002:15d8`, driver `amdgpu` e existência do controle DPM. Só então usa
o comando oficial `powerprofilesctl configure-action amdgpu_dpm --enable`.
O serviço grava um marcador de aplicação única; desativação manual posterior
não é sobrescrita. Em outros computadores, o serviço termina sem mudanças.

Com a ação habilitada, o padrão é:
- **Equilibrado:** Radeon DPM `auto` (gerenciamento dinâmico normal).
- **Economia de energia:** Radeon DPM `low` (estado reduzido, conforme o teste
  físico já reportado).

A instalação inclui também o utilitário gráfico **BRASIL — Economia de energia
da Radeon (ThinkPad T495)**. Ele:

- só oferece a alteração quando identifica Lenovo tipo 20NJ/20NK, a Radeon
  Picasso/Raven 2 `1002:15d8`, o driver `amdgpu` e o controle DPM no sysfs;
- consulta se a ação `amdgpu_dpm` está disponível e se já está ativada;
- permite habilitar ou desabilitar a ação pela API oficial
  `powerprofilesctl configure-action`, com confirmação gráfica;
- oferece reversão manual; a configuração escolhida depois da primeira
  aplicação não é substituída automaticamente;
- não usa `sudo`, não escreve diretamente no sysfs, não troca o perfil atual,
  não altera governadores, BIOS, kernel, GRUB, firmware ou serviços;
- mantém a escolha gravada pelo próprio Power Profiles Daemon em
  `/var/lib/power-profiles-daemon/state.ini`, permitindo reverter a opção
  pela mesma interface.

No T495 compatível, a ação passa a ser **ativa por padrão** uma única vez.
O usuário continua no controle: pode desativá-la pelo utilitário gráfico,
e essa decisão será respeitada nos boots seguintes. Em outros modelos não
há ativação nem alteração de perfil.

O utilitário também pode ser consultado sem interface por
`/usr/libexec/brasil-t495-power --status`. A auditoria T495 passa a registrar
o estado da ação e o valor DPM atual apenas como leitura. O pacote inclui
dependências explícitas do Debian, o serviço systemd e a entrada KDE; seus
scripts de instalação/remoção registram e retiram o serviço pelo mecanismo
`deb-systemd-helper`.

Referências oficiais:
- Debian Trixie — [Power Profiles Daemon 0.30 README](https://sources.debian.org/src/power-profiles-daemon/0.30-1.1/README.md).
- Debian Trixie — [fonte do powerprofilesctl](https://sources.debian.org/src/power-profiles-daemon/0.30-1.1/src/powerprofilesctl).
- Debian Trixie — [persistência e aplicação das ações no daemon](https://sources.debian.org/src/power-profiles-daemon/0.30-1.1/src/power-profiles-daemon.c).
- Linux kernel — [controle DPM da AMDGPU](https://www.kernel.org/doc/html/latest/gpu/amdgpu/thermal.html#power-dpm-force-performance-level).

A funcionalidade deve ser validada novamente na nova ISO e, depois, no T495
físico. A medição de economia real, temperatura e desempenho sustentado
permanece pendente.
