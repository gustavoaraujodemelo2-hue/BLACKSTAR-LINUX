# Power management policy

## Goals

BRASIL uses the Linux kernel, systemd, UPower, Power Profiles Daemon (PPD), and KDE PowerDevil as the supported power-management stack. The distribution must expose controls only when the active kernel/firmware/daemon stack can actually implement them.

The Universal edition prioritizes predictable behavior on a broad range of amd64 laptops and desktops. A feature confirmed on one ThinkPad is not automatically enabled for every AMD or Intel system.

## Ownership and user interface

- **PowerDevil** provides KDE's desktop integration and profile selector.
- **power-profiles-daemon** owns the standard balanced, power-saver, and, when supported by a real backend, performance profiles.
- **Linux CPUFreq / platform drivers** implement CPU and platform controls.
- **AMDGPU** exposes GPU-specific controls through kernel interfaces; PPD may orchestrate selected supported actions.

Do not create duplicate profile managers, write directly to sysfs from a desktop widget, or invent a performance profile when PPD reports only placeholder drivers. CPUFreq governors such as schedutil and performance are not interchangeable with PPD profiles and must not be presented as if they were standard PPD profiles.

When PPD reports PlatformDriver: placeholder, KDE may correctly report that a platform power profile is unavailable. This does not mean generic CPU frequency scaling is broken. The UI must not claim that the placeholder backend controls CPU EPP, platform thermals, or vendor performance modes.

## AMDGPU actions

PPD 0.30 exposes optional actions including:

- amdgpu_dpm: when enabled, asks AMDGPU to use a lower performance level for the PPD power-saver profile. It returns to automatic DPM behavior when the profile returns to balanced.
- amdgpu_panel_power: uses the AMD panel power-savings interface on supported eDP displays; it can reduce color accuracy and is disabled by default upstream.
- trickle_charge: device/platform-specific charging behavior, available only when supported.

The upstream PPD 0.30 documentation explicitly describes amdgpu_dpm as not enabled by default and provides powerprofilesctl configure-action to opt in. BRASIL preserves that conservative default in the Universal image. Do not enable the action globally just because an AMDGPU device exists: integrated and discrete GPUs, desktop and laptop use cases, firmware, workloads, and gaming expectations differ. Enabling the action can intentionally constrain GPU performance in power-saver mode.

Do not enable amdgpu_panel_power by default. Its interface was not found in the tested T495, and the upstream documentation warns about the image-quality trade-off. Do not add a kernel parameter to force or disable panel power savings without hardware-specific evidence.

Use PPD's supported action API/CLI rather than writing to power_dpm_force_performance_level or other sysfs nodes directly. Do not run a second GPU power daemon that competes with PPD.

## Confirmed ThinkPad T495 result

The user tested a Lenovo ThinkPad T495 with Ryzen 7 PRO 3700U and Radeon Vega 10, using PPD 0.30:

1. amdgpu_dpm was explicitly enabled using powerprofilesctl configure-action amdgpu_dpm --enable.
2. With the PPD profile power-saver, /sys/class/drm/card0/device/power_dpm_force_performance_level changed from auto to low.
3. Returning to balanced restored the value to auto; powerprofilesctl get reported balanced.

This is a successful manual test report for that T495 installation. It verifies that PPD's AMDGPU action is applied and reverted on that machine. It does not measure battery runtime, energy consumption, temperatures, sustained performance, gaming behavior, or compatibility with other AMD GPUs. The test does not make amdgpu_dpm a safe universal default.

On this same T495, the CPU uses acpi-cpufreq with schedutil and exposes the performance governor. The ACPI platform_profile interface is absent and PPD reports placeholder for its platform driver. The AMDGPU action therefore provides a real GPU power-saving behavior; it does not fix or replace the missing CPU/platform profile backend.


A later read-only hardware investigation on the same T495 found the CPU hw_pstate flag but no cppc flag, no _CPC object in the exported DSDT/SSDT ASL sources, no amd_pstate/status sysfs interface, and no ACPI platform_profile interface. The CPU is Family 17h, Model 18h; the upstream AMD P-State driver explicitly excludes Family 17h models below 30h. This is not evidence that CPUFreq is broken. Keep acpi-cpufreq + schedutil; do not remove the AMD P-State model guard or force amd_pstate=active.

The read-only diagnostic scripts/blackstar-t495-cpufreq-report.py reports CPUFreq policy limits, governors, boost permission, firmware limits and optional platform attributes. It distinguishes an absent sysfs attribute from a disabled control and warns that scaling_cur_freq is not necessarily the instantaneous hardware clock. It makes no changes and does not require root. Use its output before considering any CPU power-policy change.

## Universal defaults

- Keep PPD and PowerDevil as the single supported desktop profile stack.
- Preserve the kernel's normal CPU frequency driver/governor selection; do not force amd_pstate, EPP, CPUFreq governors, or boot parameters.
- Preserve upstream PPD defaults for optional actions. In particular, leave amdgpu_dpm and amdgpu_panel_power disabled unless a separately reviewed, hardware-qualified policy explicitly opts in.
- Do not add TLP or TLP-PD alongside PPD.
- Do not change the live or installed system's power settings as part of ISO build scripts.
- Never advertise battery-life or performance gains without controlled measurements.

## Future hardware-aware UI requirements

The staged design and security gates for a possible KDE CPUFreq diagnostics KCM are documented in [KDE CPU performance controls proposal](KDE-CPU-PERFORMANCE-CONTROLS.md). It is a proposal only; no governor selector or privileged helper is approved for implementation.


Any future BRASIL settings page or KDE integration must:

1. Read the live PPD D-Bus properties and supported action list; do not infer support from a marketing model name.
2. Distinguish standard PPD profiles from per-device actions and CPUFreq governors.
3. Display unavailable controls as unavailable rather than exposing nonfunctional switches.
4. Explain trade-offs before enabling an action that can reduce image quality, clock ceilings, or performance.
5. Use supported D-Bus/PPD authorization paths; never grant broad passwordless root access or write sysfs from an unprivileged widget.
6. Preserve the existing profile on errors and provide a documented, tested rollback.
7. Avoid a competing service and avoid modifying the PPD systemd unit unless upstream documents require it.
8. Be optional and tested across AMD integrated graphics, AMD discrete graphics, Intel graphics, laptops, desktops, AC power, battery power, suspend/resume, and gaming workloads before becoming a Universal default.

A separate control for CPUFreq governors is not approved yet. It requires a supported privileged interface and an explicit design for coordination with PowerDevil/PPD; a shell script or direct sysfs write is not an acceptable substitute.

## Validation and acceptance

- Static CI may validate packaging manifests, documentation, shell syntax, and test logic, but cannot prove hardware behavior.
- Physical tests must record GPU model, driver, kernel, PPD version, profile before/after, relevant read-only sysfs values, AC/battery state, and any visible regression.
- For amdgpu_dpm, verify both directions: power-saver selects low, and returning to balanced restores auto.
- Test sustained graphics load and game performance before recommending the action for a broader hardware class.
- Test panel power savings separately, including color accuracy and user preference, only on systems exposing the corresponding interface.

## References

- Debian PPD 0.30 README: https://sources.debian.org/src/power-profiles-daemon/0.30-1.1/README.md
- Debian PPD 0.30 changelog: https://sources.debian.org/src/power-profiles-daemon/0.30-1.1/NEWS
- Debian powerprofilesctl manual: https://manpages.debian.org/trixie/power-profiles-daemon/powerprofilesctl.1.en.html
- PPD profile actions design: https://power-profiles-daemon-3v1n0-b70231ec1c573ac1bbe38f86440a681ab59.pages.freedesktop.org/power-profiles-daemon-Profile-Actions.html
- Linux AMDGPU power management: https://docs.kernel.org/gpu/amdgpu/thermal.html
