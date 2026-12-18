# Source research — Moto G8 Power Lite

Research date: 2026-12-18

## Confirmed public source leads

### Motorola kernel source (strongest lead)

- Repository: https://github.com/MotorolaMobilityLLC/kernel-mtk
- Candidate branch: `Q-10-release-QOD`
- Branch commit observed during research: `0a2deb970a96b48bea8f985f2eea5c1775613612`
- Kernel version in that branch's `Makefile`: Linux 4.9.190
- Device defconfig present: `arch/arm64/configs/blackjack_64_defconfig`
- Debug defconfig present: `arch/arm64/configs/blackjack_64_debug_defconfig`
- Motorola's public build note: https://github.com/MotorolaMobilityLLC/readme/blob/master/MMI-QOD30.163-3.txt
- The Motorola build note invokes `blackjack_64_defconfig` and builds Image, DTBs, and modules from a `kernel-4.9` source directory.

This is an official Motorola source repository and a device-specific configuration is present. It is a credible kernel starting point, not proof that a resulting kernel image can safely boot every XT2055-2 firmware variant.

### Device tree lead (not approved for ROM integration yet)

- Repository: https://github.com/twrpdtgen/android_device_motorola_blackjack_64
- Observed branch: `blackjack_64-user-10-QODS30.163-7-32-e923e-release-keys`
- This is a generated TWRP/recovery-oriented device tree, not a verified LineageOS/AOSP ROM tree.
- A related fork, https://github.com/vps-generator/android_device_motorola_blackjack_64, has an `android-10` branch.
- Its BoardConfig includes recovery/TWRP settings and forces a prebuilt kernel. It also contains a 2099 security-patch workaround. Those settings must **not** be copied into a production ROM configuration without a full audit.

### Firmware identity references

Public firmware catalog pages identify XT2055-2 / BLACKJACK / RETBR with Android 10 builds in the QODS30.163-7 series and list MT6765 / `blackjack_64`. These are third-party catalog references, not a substitute for the phone's actual build fingerprint:
- https://www.stockrom.net/2021/12/xt2055-2-retbr-10q-qods30-163-7-25.html
- https://www.stockrom.net/2021/09/xt2055-2-retbr-10q-qods30-163-7-21.html

## Important distinction

The Motorola kernel branch and the device-specific defconfig are promising. They do not supply a complete ROM source manifest, device tree, vendor tree, proprietary blobs, modem firmware, or a tested recovery route. A kernel build artifact is not a flashable ROM.

## Current decision

- Use the Motorola QOD kernel source and device-specific defconfig for an isolated cloud build experiment.
- Keep the TWRP-generated device tree as a research reference only.
- Do not import proprietary firmware or vendor blobs into this public repository.
- Do not publish or flash any generated image until it is matched against the exact device firmware and verified partition/boot-image requirements.
