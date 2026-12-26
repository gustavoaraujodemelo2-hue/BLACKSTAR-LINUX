# KDE CPU performance controls — technical proposal

**Status:** proposal only; no implementation approved.
**Target:** optional BLACKSTAR integration for KDE Plasma 6 on Debian 13.
**Scope:** documentation. This proposal does not change packages, services, kernel parameters, CPUFreq settings, PPD configuration, or ISO contents.

## 1. Problem statement

On the tested Lenovo ThinkPad T495 (Ryzen 7 PRO 3700U, BIOS 1.36, Debian 13, kernel 6.12.122), CPUFreq uses `acpi-cpufreq` and `schedutil`. The kernel reports only `performance schedutil` as available governors. The ACPI `platform_profile` interface is absent, and Power Profiles Daemon (PPD) reports a placeholder platform driver. KDE therefore reports that a platform power profile is unavailable.

This is not evidence that CPU frequency scaling is broken. The kernel's `schedutil` governor already adjusts performance in response to scheduler utilization. The available `performance` governor requests the highest frequency allowed by the CPUFreq policy limits; it is not a universal "fast mode" with guaranteed workload gains or acceptable battery impact.

## 2. Integration boundary

- Keep KDE PowerDevil as the owner of desktop power behavior and its existing settings page.
- Keep PPD as the provider of standard power profiles when a real backend exists.
- Do not replace, fork, or shadow PowerDevil or PPD.
- Do not add TLP/TLP-PD alongside PPD.
- Do not label CPUFreq governors as PPD profiles, platform profiles, AMD P-State modes, or vendor thermal modes.
- Do not create a second battery/power settings center.

If a separate BLACKSTAR page is eventually justified, it should be a narrowly scoped **CPU performance diagnostics** KCM in System Settings, not another general power manager. The first deliverable should be read-only and may be omitted entirely if it cannot provide meaningful information beyond existing KDE tools.

## 3. Proposed staged scope

### Stage A — read-only diagnostics (only stage eligible for initial implementation)

Show, per CPUFreq policy:

- CPU set associated with the policy (`related_cpus`);
- active scaling driver (`scaling_driver`);
- active governor (`scaling_governor`);
- supported governors (`scaling_available_governors`);
- current min/max policy limits where the corresponding attributes exist;
- whether PPD is present, its active profile, and whether its platform driver is a placeholder, using supported D-Bus properties.

The UI must:
- distinguish "not supported", "not exposed", "permission denied", and "temporarily unavailable";
- avoid presenting `scaling_cur_freq` as a guaranteed instantaneous hardware clock; kernel documentation notes it may represent the last requested P-state rather than the exact physical frequency;
- refresh on demand or at a conservative interval, not poll aggressively;
- expose no write controls and require no elevated privileges.

### Stage B — optional governor selection (not approved for implementation yet)

Only consider this after Stage A has been reviewed and a separate security design is approved.

- Offer only governor names actually listed in `scaling_available_governors` for the relevant policy.
- Do not assume every policy has the same available governors.
- Do not set a governor automatically when AC/battery state or a PPD profile changes.
- Do not persist a governor across boots or suspend/resume in the first version.
- Show a clear warning before selecting `performance`: it requests the highest frequency allowed by policy limits and may increase energy use, heat, fan activity, or reduce battery runtime. Do not promise a performance gain.
- Provide a visible way to return to the previously observed governor, but only if that governor remains available.
- If any policy update fails, report partial failure and attempt a safe rollback of policies already changed. Never claim success unless all intended policies were verified after the operation.
- Detect and explain when another system component changes the governor after the user's selection; do not fight or repeatedly overwrite that component.

## 4. Privilege and security model

The QML/Kirigami UI must run as the logged-in user. Never run System Settings, the KCM, or a shell process as root.

If Stage B is ever approved, evaluate KDE KAuth with a narrowly scoped helper and explicit authorization action. The helper must:
- accept only a fixed policy identifier and a governor string from the live allowlist;
- resolve policy paths beneath the known CPUFreq sysfs root and reject path traversal, symlinks escaping the root, arbitrary file paths, shell commands, and arbitrary values;
- re-read the allowlist and current state immediately before writing;
- write only the governor attribute, not frequency limits, EPP, boost, thermal, or platform settings;
- return structured per-policy results and the observed final state;
- have no broad passwordless root rule;
- fail closed when authorization, validation, or verification fails.

KAuth is a design candidate, not a decision that the helper is already safe or necessary. Review the current KDE/Frameworks APIs and Debian packaging before implementation. If an equally supported upstream interface becomes available, prefer it over custom privileged code.

## 5. Compatibility and fallback

- No CPUFreq interface: show an explanatory unavailable state and keep the KCM useful or hide the write section.
- Governor list contains only `schedutil`: show the current policy without a selector.
- PPD placeholder: explain that standard platform profiles are unavailable on this hardware; do not fabricate them.
- PPD has a real backend: leave profile selection to PowerDevil/PPD; the proposed KCM must not duplicate those controls.
- Multiple CPUFreq policies: display and validate each policy independently; never assume policy0 represents every CPU.
- Hotplug, resume, driver reload, or sysfs disappearance: re-enumerate policies and cancel stale operations safely.
- Other architectures and vendors: do not infer capability from model names or CPU brand strings.

## 6. T495-specific initial presentation

Based on the user's reported outputs, a read-only page would show:

- Driver: `acpi-cpufreq`
- Active governor: `schedutil`
- Available governors: `performance`, `schedutil`
- PPD profiles: `power-saver` and `balanced`, both using the placeholder platform driver
- AMDGPU DPM action: separately managed by PPD; the user verified `power-saver` changes DPM from `auto` to `low`, and returning to `balanced` restores `auto`.

The AMDGPU action must not be represented as a CPU governor or as proof that a CPU platform profile exists. The universal image must preserve upstream PPD action defaults; the user's manually enabled `amdgpu_dpm` setting is local to that installation.

For the first version, recommend no governor change: leave `schedutil` active. A selector for `performance` is not required to solve a demonstrated fault and could increase power use without a proven benefit.

## 7. Testing and acceptance gates

No implementation should be merged until all applicable gates pass:

1. Unit tests for parsing CPUFreq policy attributes, malformed/missing files, per-policy governor lists, and disappearing policies.
2. Security tests for allowlist enforcement, path validation, authorization denial, and rollback (Stage B only).
3. Integration tests in a disposable Debian 13 + Plasma 6 environment, including PPD absent, placeholder, and real backend cases.
4. Hardware matrix covering at least AMD and Intel laptops, AMD and Intel desktops, more than one CPUFreq policy, AC/battery transitions, suspend/resume, and concurrent changes by other services.
5. Physical performance/energy measurements before making any recommendation about `performance`; compare repeatable workloads under controlled conditions.
6. Verify that standard PowerDevil features (brightness, suspend, battery actions) remain unaffected.
7. Confirm the package is optional, has no effect on live-build defaults, and can be removed without leaving privileged helpers or policies behind.

Static CI can test code and packaging, but cannot certify hardware behavior or battery-life gains. Hardware results must identify the machine, BIOS/firmware, kernel, driver, PPD version, AC/battery state, and exact test procedure.

## 8. Implementation decision

**Current decision: do not implement Stage B and do not add a governor selector to the ISO.** First review whether Stage A offers sufficient user value and whether the project can maintain a KDE KCM across Plasma/Frameworks updates. If not, document the existing kernel/PPD behavior and keep using upstream tools.

No ISO rebuild is required for this proposal. Any future code or package change must be isolated in its own branch/PR and pass the compatibility and security gates above.

## References

- KDE KCM development: https://develop.kde.org/docs/features/configuration/kcm/
- KDE PowerDevil responsibilities and troubleshooting: https://github.com/KDE/powerdevil
- KDE KAuth privilege escalation and helpers: https://develop.kde.org/docs/features/kauth/
- Linux CPUFreq policy and governor interfaces: https://docs.kernel.org/admin-guide/pm/cpufreq.html
- Linux AMD P-State documentation: https://docs.kernel.org/admin-guide/pm/amd-pstate.html
- Debian PowerDevil 6.3.6-1 QML advanced power settings: https://sources.debian.org/src/powerdevil/4%3A6.3.6-1/kcm/ui/GlobalConfig.qml
