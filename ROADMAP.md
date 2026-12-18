# Roadmap

This roadmap is intentionally conservative. Milestones are not considered complete until evidence and reproducible steps are documented.

## Phase 0 — Project setup
- [x] Create public repository and initial documentation.
- [ ] Record exact stock build fingerprint and security patch level.
- [ ] Record read-only device properties.
- [ ] Establish a backup and recovery plan.

## Phase 1 — Device research
- [ ] Confirm model variant and regional firmware.
- [ ] Confirm SoC, ABI, partition layout, A/B status, and dynamic-partition status.
- [ ] Confirm Project Treble support and VNDK details.
- [ ] Identify bootloader unlock policy and official recovery options.
- [ ] Audit available kernel, device, and vendor sources and their licenses.

## Phase 2 — Platform selection
- [ ] Compare stock-based development with compatible AOSP/GSI bases.
- [ ] Evaluate Android version compatibility against vendor interface and kernel constraints.
- [ ] Document known hardware blockers and expected feature gaps.
- [ ] Select a base only when evidence supports it.

## Phase 3 — Build and bring-up
- [ ] Create device-specific configuration from verified sources.
- [ ] Set up a reproducible build environment.
- [ ] Produce a non-release test build.
- [ ] Validate boot, display, touch, storage, calls, mobile data, Wi-Fi, Bluetooth, GPS, cameras, audio, sensors, charging, and sleep.

## Phase 4 — Stability
- [ ] Measure battery drain and thermal behavior.
- [ ] Run sustained stability and reboot tests.
- [ ] Document bugs and regression tests.
- [ ] Publish release artifacts only after safety and licensing review.

## Release criteria

No public release should be called stable until core hardware functions, recovery procedures, known issues, source provenance, and installation instructions are documented and tested.
