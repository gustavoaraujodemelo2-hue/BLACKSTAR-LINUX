# ThinkPad T495 — Dolby DAX3 audio compatibility

> **Platform scope:** this is the audio-specific companion to [the full T495 platform compatibility plan](THINKPAD-T495-COMPATIBILITY.md). That document covers CPU, graphics, networking, input devices, power management, ports, firmware and physical validation. This file covers only Dolby/DAX3 audio.


## Status

Research and integration design only. This document does not claim that Dolby processing is implemented, that the original Windows APO is reproduced bit-for-bit, or that audio has been validated on physical T495 hardware.

Target hardware identified from the user's Windows driver inventory:

- Model: Lenovo ThinkPad T495, Ryzen 7 PRO configuration (exact CPU SKU still to be confirmed by Linux hardware report).
- HDA codec: Realtek ALC257 (10EC:0257).
- HDA subsystem: 17AA:5125.
- Matching tuning file: HDAUDIO_DEV_0257_SUBSYS_17AA5125_PCI_SUBSYS_512517AA.xml.
- Driver package directory: dax3_ext_rtk_lenovo_jp.inf_amd64_9c3768a03dcc0680.
- Dolby UI reported version 3.30201.210, tuning version 50, dated 2019-02-13.
- Windows UI showed Music selected and a 10-band graphic EQ. The tuning XML, rather than UI screenshots, is the source of truth for device correction and profile parameters.

The XML and related vendor files are user-provided proprietary driver configuration. Keep them outside the public repository and outside distributable ISO images. Generate local presets on the user's machine or from a separately supplied local file. Do not commit vendor XML, extracted binary assets, impulse responses, or generated presets until redistribution rights and project licenses have been reviewed.

## Repository audit

### Primary conversion candidate: speaker-tuning-to-easyeffects

Repository: https://github.com/antoinecellerier/speaker-tuning-to-easyeffects

The current README describes conversion of OEM Dolby Atmos, Surface and Sonitude tuning data into EasyEffects 8.x output presets. It also provides a PipeWire filter-chain route. The documented workflow can locate a mounted Windows installation or accept a tuning XML/driver package explicitly. It requires Python 3, NumPy and SciPy; optional Rich packages improve CLI output.

Relevant documented behavior:

- Converts OEM speaker correction and dynamics data into EasyEffects presets.
- Provides a standalone PipeWire filter-chain option.
- Includes doctor/uninstall paths and documents plugin validation.
- Its PipeWire route requires the LV2 LSP and Calf plugins for the relevant stages.
- EasyEffects preset compatibility is version-sensitive; the project README specifies EasyEffects 8.x and warns that older preset formats are not compatible.

License: MIT (as reported by the upstream LICENSE file). Preserve copyright and license notices if code is reused. Prefer invoking or vendoring only after pinning a reviewed upstream commit and documenting provenance.

Decision: first candidate for a controlled conversion experiment. Do not yet assume that the T495 XML is fully supported; run the converter against the exact 17AA5125 XML and retain its diagnostics/output for review.

### ThinkPad-specific reference: thinkpad-linux-audio

Repository: https://github.com/mister2d/thinkpad-linux-audio

The README describes a reproducible pipeline that extracts Lenovo DAX3 tuning and creates EasyEffects presets. The published pre-generated assets are for ThinkPad Z16 Gen 1, not T495. Its README says the generation pipeline can be applied to other models covered by the same Lenovo driver package, but the target must be verified by subsystem ID.

Important engineering finding from its documentation:

- The "Dolby originals" preset set is intended as a faithful translation reference.
- Its "enhanced" set deliberately removes the multiband compressor because the upstream author reports that the Windows DAX3 APO's content classifier is not reproduced on Linux and that the stage can cause audible artifacts.
- The enhanced set substitutes other processing stages. Those substitutions are subjective enhancements, not faithful Dolby reproduction.

License/provenance: the repository describes its scripts/docs as MIT, but also states that derived audio assets carry Lenovo distribution terms. Do not copy its generated IRS or preset assets into BLACKSTAR without a separate rights review.

Decision: use its documented pipeline and stage analysis as a second implementation/reference. Do not reuse Z16 presets on the T495.

### DSP runtime: EasyEffects

Repository: https://github.com/wwmm/easyeffects

EasyEffects is a maintained PipeWire effects application with convolver, equalizer, compressor, limiter and auto-volume plugins. It is a suitable optional interactive runtime for generated presets. It is not a DAX3 parser and does not itself supply Lenovo's device-specific tuning.

Decision: optional GUI/runtime path, not a mandatory system dependency until physical tests establish value. Avoid enabling EasyEffects and a separate PipeWire filter-chain simultaneously; that would double-process audio.

### DSP engine reference: JamesDSP for Linux

Repository: https://github.com/Audio4Linux/JDSP4Linux

This is a PipeWire/PulseAudio effects processor. It may be useful for comparing DSP capabilities and user-interface ideas, but it is not the preferred DAX3 XML converter.

Decision: research/reference only; do not install alongside EasyEffects by default.

### Acoustic measurement reference: linux-thinkpad-speaker-improvements

Repository: https://github.com/shuhaowu/linux-thinkpad-speaker-improvements

This project documents a measurement/impulse-response approach to improving ThinkPad speaker output. Its model-specific assets must not be treated as T495 calibration. The methodology may help validate the resulting T495 profile through repeatable measurements and listening comparisons.

Decision: use as a validation-method reference, not as a source of T495 presets.

### Other projects previously surfaced

- DA4Linux: the previously shared repository URL could not be verified as a publicly accessible GitHub repository during this audit (GitHub API returned 404). Do not make it a build dependency or claim verified compatibility until a working canonical repository URL and license are confirmed.
- OpenDolby, SpatialWire, PipeWireController, FxLinux and similar DSP tools remain exploratory. None is required for the first T495 proof of concept.

## Proposed BLACKSTAR architecture

1. Hardware detection: match the active ALSA/HDA codec and subsystem. Require 10EC:0257 plus subsystem 17AA:5125 for this exact profile. Do not match on codec alone.
2. Local source import: accept the matching Lenovo XML as a local input. Never fetch it automatically from Windows paths without the user's explicit action.
3. Conversion: run a pinned, reviewed version of speaker-tuning-to-easyeffects in an isolated, unprivileged process. Capture converter version, input SHA-256, diagnostics and generated output metadata.
4. Independent review: compare the generated output with the documented stages and, where feasible, generate a second reference result using the thinkpad-linux-audio pipeline. Differences must be explained; do not average or merge filters blindly.
5. Runtime: initially support one processing path at a time: EasyEffects preset OR PipeWire filter-chain. Provide a clear disable/rollback path.
6. Profiles: expose only modes that can be mapped from the T495 XML. Do not invent profile curves based solely on the Windows UI labels.
7. Safety: preserve headroom, validate filter/plugin availability before activation, avoid clipping, keep a clean bypass, and do not modify ALSA UCM, kernel parameters or codec verbs as part of this feature.
8. Privacy/licensing: vendor XML, generated FIR/IRS data and presets stay local by default. Public repository contains scripts, tests, documentation and metadata only unless redistribution is explicitly cleared.

## Implementation phases and acceptance criteria

### Phase A — source and parser validation

- [x] Obtain the exact T495 XML from the user-provided archive in the working environment.
- [x] Validate XML well-formedness for all five XML files in the archive.
- [x] Identify the device endpoint, profile names, sample rate, channel count and per-profile enable flags. Keep any source hash local; do not publish it if it can identify a proprietary file supplied privately.
- [ ] Inspect the full numerical transfer functions, FIR and dynamics/limiter mapping against converter output.
- [ ] Run the upstream converter in a temporary directory as a normal user. The current upstream revision reviewed is fd1a6c50a6e146f8644850d389a91317a8ce13f5; this is a review pin, not yet a tested BLACKSTAR dependency.
- [x] Confirm the supplied filename encodes DEV_0257 and SUBSYS_17AA5125. Important: passing a file path directly selects that file; it does not independently prove that the running Linux machine has matching hardware. Hardware matching must be checked separately before activation.
- [ ] Inspect generated output schema and ensure no other device's tuning was selected.
- [ ] Document unsupported fields and conversion warnings.

### Phase B — reproducibility and automated tests

- [ ] Add sanitized fixture XML created specifically for tests; do not use Lenovo's proprietary XML as a public fixture.
- [ ] Test wrong codec/subsystem rejection.
- [ ] Test malformed XML, missing profiles, empty filter arrays and unsupported fields.
- [ ] Test deterministic conversion metadata and output structure.
- [ ] Validate all referenced LV2 plugins before writing or activating a PipeWire filter.
- [ ] Add a static check that prevents vendor XML, IRS, WAV, FLAC and generated proprietary presets from entering the repository accidentally.

### Phase C — physical T495 validation

- [ ] Confirm Linux codec and subsystem with alsa-info, lspci and /proc/asound.
- [ ] Record baseline playback with processing bypassed.
- [ ] Compare original Windows Dolby Music mode with Linux converted profile using the same lossless test material, volume and output route.
- [ ] Test every profile individually; verify clipping/headroom and audible artifacts.
- [ ] Measure CPU use, latency and xruns.
- [ ] Test internal speakers, headphones, HDMI and USB audio to ensure the tuning only attaches to the internal speaker sink.
- [ ] Verify suspend/resume and service restart behavior.
- [ ] Keep hardware validation marked pending until a real T495 report is supplied.

### Phase D — product integration

- [ ] Decide between EasyEffects and PipeWire filter-chain based on physical validation.
- [ ] Add a T495-specific opt-in installer/profile selector with dry-run and uninstall.
- [ ] Add KDE controls only after the underlying profile lifecycle is stable.
- [ ] Integrate optional dependencies in the laptop profile, not the universal desktop package set.
- [ ] Keep the Machinist/X99 profile independent.

## Current decision

Proceed with a documentation-first, opt-in T495 audio prototype. The first experiment is the upstream speaker-tuning-to-easyeffects converter against the exact Lenovo XML. No Dolby package, proprietary asset, audio filter or default audio-routing change is added to the ISO at this stage.

This feature is separate from the Machinist MR9A PRO audit PR. It must not alter or merge that PR.


## Inspection of the user-supplied archive

The supplied ZIP contains five XML files. All five are well-formed XML documents. The exact device XML has root element device_data and nine profile entries with these type values:

- dynamic
- movie
- music
- game
- voice
- personalize_user1
- personalize_user2
- personalize_user3
- off

The device XML contains per-profile DAX3 parameters including dialog enhancer, IEQ, graphic EQ, bass enhancer/extraction, regulator, virtualizer and audio-optimizer settings. Its audio-optimizer structure contains 20-band gain arrays for multiple channel labels. The presence of those fields does not mean every stage is enabled or populated with non-zero values; each profile's enable flags and values must be parsed individually.

The matching device XML was successfully parsed as XML during this audit. This is **not** yet a successful conversion by the upstream converter: that converter has not been executed against this archive in the current build environment. No EasyEffects preset or PipeWire configuration has been generated or installed.

The user-facing Dolby app displayed a 10-band graphic equalizer. This is a UI control and must not be confused with the separate 20-band arrays present in the device XML. Profile-stage flags in this document remain subject to a fresh local parse of the original archive before they are used to generate or approve a preset.

Archive contents:
- exact ALC257 / 17AA5125 device XML;
- Lenovo operator information;
- operator settings;
- Dolby default settings;
- a generic headphone tuning XML.

The generic headphone XML is not evidence of a T495-specific headphone calibration. The device XML is the relevant source for the internal-speaker profile. Do not assume the generic headphone file belongs to the T495.

## Detailed T495 XML findings (local inspection)

The exact HDAUDIO_DEV_0257_SUBSYS_17AA5125_PCI_SUBSYS_512517AA.xml was parsed from the user-supplied archive. Its metadata identifies DAX 3, tuning version 50, dated 2019-02-13, and the DolbyAudioPremium SKU. The endpoint is internal_speaker, operating mode normal, 48,000 Hz, two channels.

The nine profiles are dynamic, movie, music, game, voice, personalize_user1, personalize_user2, personalize_user3 and off. The global constants include 20 frequency bands for the IEQ curves (balanced, detailed, warm) and separate 20-element arrays for graphic-EQ values. These are not the same control as the 10-band EQ shown in the Windows UI.

Profile flags observed in the XML:
- music: IEQ enabled with the ieq_balanced curve; regulator enabled; graphic EQ and bass enhancer disabled. The volume-leveler enable flag is marked for reinspection against the original local XML because earlier notes disagree; do not infer this stage from the profile name or Windows UI.
- voice: dialog enhancer enabled; IEQ and volume-leveler disabled; regulator enabled.
- game: IEQ and volume-leveler disabled; regulator enabled; surround decoder enabled.
- off: IEQ, dialog enhancer and volume-leveler disabled; audio optimizer disabled.
- The tuning-vlldp section enables audio optimizer for the active non-off profiles. This is a distinct section from the tuning-cp controls and must be mapped according to the converter parser, not inferred from the UI.

These flags are source observations, not proof that the Linux conversion will reproduce the Windows APO. The XML's presence of regulator, virtualizer, optimizer or multiband-related parameters does not prove the corresponding Linux stage is enabled or semantically equivalent.

## Reproducible local conversion procedure

Run this only on the T495 (or another Linux workstation used for an offline analysis), as an ordinary user. Keep the Lenovo XML outside the BLACKSTAR checkout and do not run any install/autoload option.

1. Confirm the live codec before treating the output as T495-specific:

```bash
grep -H -E '^(Codec:|Subsystem Id:)' /proc/asound/card*/codec#*
```

Proceed only when the relevant Realtek codec reports ALC257 / vendor 0x10ec device 0x0257 and subsystem 0x17aa5125. If the codec dump does not expose the subsystem, stop and collect `alsa-info.sh --no-upload` for manual review; do not infer a match from the laptop model name.

2. Fetch the reviewed upstream revision and create an isolated Python environment:

```bash
git clone https://github.com/antoinecellerier/speaker-tuning-to-easyeffects.git /tmp/blackstar-t495-converter
cd /tmp/blackstar-t495-converter
git checkout --detach fd1a6c50a6e146f8644850d389a91317a8ce13f5
python3 -m venv .venv
. .venv/bin/activate
python -m pip install --upgrade pip
python -m pip install -r requirements.txt
```

3. Inspect the endpoint and profiles before conversion:

```bash
python dolby_to_easyeffects.py "/absolute/path/to/HDAUDIO_DEV_0257_SUBSYS_17AA5125_PCI_SUBSYS_512517AA.xml" --list
```

4. Generate all profiles except `off` into fresh temporary directories. This command intentionally omits `--autoload`, `--install`, and any system destination:

```bash
mkdir -p /tmp/blackstar-t495-output/presets /tmp/blackstar-t495-output/irs
python dolby_to_easyeffects.py "/absolute/path/to/HDAUDIO_DEV_0257_SUBSYS_17AA5125_PCI_SUBSYS_512517AA.xml" \
  --all-profiles \
  --output-dir /tmp/blackstar-t495-output/presets \
  --irs-dir /tmp/blackstar-t495-output/irs
```

5. Save the complete terminal output and list generated files for review:

```bash
find /tmp/blackstar-t495-output -type f -printf '%P %s bytes\\n' | sort
```

Expected scope is eight named profiles for the selected endpoint/mode. The converter's success exit status alone is not acceptance: review its warnings, preset schema, referenced IRS files, filter stages and gain/headroom. A direct XML argument chooses the file but does not validate that the active machine matches it; step 1 is a separate mandatory guard. Do not copy the generated output into EasyEffects or activate it until an independent review and physical listening/clipping tests are complete.

## Converter and alternate-pipeline comparison

The primary converter accepts a Dolby tuning XML as a positional input and parses its endpoint/profile data. Its discovery code can match a tuning filename against detected codec/subsystem identifiers, but supplying a path directly bypasses that discovery step; BLACKSTAR must independently verify 10EC:0257 plus 17AA:5125 before any activation. Its documented EasyEffects path targets version 8.x and generates FIR/IRS data plus a preset; its PipeWire route has a separate plugin dependency set. The reviewed upstream branch head was fd1a6c50a6e146f8644850d389a91317a8ce13f5 (MIT license). No upstream code is vendored into BLACKSTAR yet.

The ThinkPad-specific reference documents a generation path from Lenovo's driver package and supports locating DEV_0257 files by subsystem ID. However, its published assets are Z16 Gen 1 only. Its helper script's built-in known-ID list does not contain the T495 subsystem 17AA5125; therefore its helper's known-device message cannot validate this T495. The generic generator can search the extracted driver tree for SUBSYS_17AA5125, but the script clones the converter's moving default branch and its optional --install copies generated files directly into EasyEffects. Do not use that installation mode in BLACKSTAR. For a reproducible comparison, pin both source revisions, generate into isolated temporary directories, and keep installation disabled.

Execution status: the source ZIP was available and inspected locally, but the current execution environment could not resolve github.com for cloning the converter repository. Consequently, neither converter has been run against the T495 XML, and no generated presets, IRS files, or PipeWire configuration are claimed. The upstream converter revision above is recorded for a later reproducible run; no network-dependent build step or proprietary asset was added to the ISO.
