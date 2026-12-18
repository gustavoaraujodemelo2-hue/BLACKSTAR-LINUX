# BLACKJACK OS

A community custom-ROM research and development project targeting the Motorola Moto G8 Power Lite (XT2055-2).

> **Status: early research / device bring-up.** This repository does not currently contain a flashable ROM, verified device tree, kernel, vendor blobs, or installation package.

## Project goals

- Balance performance, battery life, Android version, and day-to-day stability.
- Establish a reproducible and documented build environment.
- Verify device compatibility before attempting any modification.
- Keep proprietary components out of this public repository unless redistribution is explicitly permitted.

## Target device

| Item | Current project target |
|---|---|
| Device | Motorola Moto G8 Power Lite |
| Model | XT2055-2 |
| RAM | 4 GB (reported target configuration) |
| Stock Android baseline | Android 10 (reported) |
| Bootloader | Locked (reported) |
| Codename / platform identifiers | **Not yet independently verified** |

See [device research](docs/DEVICE.md), [build notes](docs/BUILD.md), and [safety policy](docs/SAFETY.md).

## Current phase

1. Collect read-only device properties and exact stock build information.
2. Identify bootloader, partition, Treble, architecture, and recovery constraints.
3. Locate legally reusable device sources and matching firmware references.
4. Select a realistic Android base only after compatibility checks.
5. Build and test incrementally, with recovery and rollback documented.

## Important

Do not flash images, kernels, recoveries, GSIs, or firmware from this repository. Nothing here is an installation artifact. Unlocking the bootloader or flashing may erase data or permanently damage the device.

## Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md) before submitting research, source code, or device logs.
