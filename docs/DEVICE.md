# Device research

## Target
- Marketing name: Motorola Moto G8 Power Lite
- Model reported by project owner: XT2055-2
- RAM reported by project owner: 4 GB
- Stock Android reported by project owner: Android 10
- Bootloader reported by project owner: locked

These are initial project inputs, not independently verified hardware or firmware findings.

## Required read-only inventory

With Android running and USB debugging enabled, install Android Platform Tools and run:

```sh
adb devices
adb shell getprop ro.product.model
adb shell getprop ro.product.device
adb shell getprop ro.product.board
adb shell getprop ro.hardware
adb shell getprop ro.soc.model
adb shell getprop ro.product.cpu.abi
adb shell getprop ro.build.fingerprint
adb shell getprop ro.build.display.id
adb shell getprop ro.build.version.release
adb shell getprop ro.build.version.security_patch
adb shell getprop ro.treble.enabled
adb shell getprop ro.vndk.version
adb shell getprop ro.boot.slot_suffix
adb shell getprop ro.boot.dynamic_partitions
```

Some properties may be empty or unavailable on this build. Preserve the exact output and note unavailable fields; do not infer values.

## Before any bootloader or partition operation

- Confirm exact regional firmware and current build fingerprint.
- Identify the device's partition scheme from authoritative sources.
- Verify whether an official bootloader unlock path exists for this exact model and region.
- Make and verify backups of personal data.
- Obtain a known-good stock recovery package and documented restoration method.
- Verify image provenance and checksums.

Do not flash anything based solely on a codename, a similar model number, or a generic GSI compatibility claim.
