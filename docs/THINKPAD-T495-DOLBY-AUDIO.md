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

Reviewed revision: `fd1a6c50a6e146f8644850d389a91317a8ce13f5` (MIT).

This is no longer merely an unverified generic candidate: its corpus and issue tracker contain a physical ThinkPad T495 report with the exact Realtek ALC257 / subsystem `17AA:5125`. The report identifies a T495 Type 20NK, confirms a matching Lenovo tuning XML and shows that the converter can parse it. However, the reporter described the generated sound as tinny/robotic with clipping-like distortion at ordinary listening volume. The maintainer's subsequent offline analysis found a severe tuning-specific response shape and a profile-selection mismatch. This is direct evidence that successful parsing or FIR verification does **not** establish perceptual equivalence to Windows Dolby. Important limitation: upstream issue #46 used driver package `v5.204.651.25`; the user-supplied archive in this project came from a differently named package directory. Matching codec/subsystem and XML filename do not prove byte-identical tuning data. Upstream research explicitly notes that one subsystem ID can ship different tuning contents in different driver packages. The numeric curve and `default_profile` findings below are therefore a warning and comparison target, not verified measurements of the exact local archive.

Important T495-specific findings in upstream issue #46 and its research notes:

- In upstream issue #46's driver package, the XML declares `<default_profile>music</default_profile>`, but the converter's bare/default selection is the first profile, `dynamic`. It reports the mismatch; it does not silently honor the XML default. The `dynamic` profile has MI-steering flags that the static Linux chain cannot reproduce. Upstream analysis considers `music` the more defensible static comparison for that file. We have not verified that the local archive has the same default-profile value or identical MI-steering data; inspect the converter report for the actual file before choosing.
- In the upstream issue #46 file, the audio-optimizer curve reaches +12 dB at 141 Hz and has roughly 23.7 dB peak-to-peak spread. The midrange is deeply attenuated relative to that peak (about 19 dB down at 844 Hz and 23.5 dB down at 1031 Hz in the cited analysis). Peak-normalizing the FIR does not remove this tonal shape. Do not transfer those numbers to the project's archive until its exact XML contents are compared.
- In the upstream issue #46 file, the regulator leaves the strongest low-frequency boost bands at a 0 dB threshold, while the XML also applies a +9 dB volume boost on most profiles. The converter warns about boosts that reach the declared gain rail on bands not covered by the regulator. Treat the same warning on the local archive as a stop-and-review condition, but confirm its values from the local dry-run rather than assuming they match the other package.
- The converter models selected DAX blocks but does not reproduce every adaptive/proprietary stage. Its own research notes explicitly leave parts of DAX behavior unimplemented or approximated. It must not be described as bit-for-bit Dolby APO reproduction.
- The T495 issue was closed specifically due to lack of further activity, not because the reporter confirmed a fix. The maintainer proposed isolating the convolver, disabling the volume boost, and trying the declared `music` profile, but the thread contains no follow-up result for those experiments. The maintainer's notes still describe the T495 gain-rail tuning as unheard on their own hardware. The original negative listening result therefore remains unresolved; issue closure is not a certification of matching Windows audio.

References:
- Device report: https://github.com/antoinecellerier/speaker-tuning-to-easyeffects/issues/46
- T495 gain-rail analysis: https://github.com/antoinecellerier/speaker-tuning-to-easyeffects/blob/fd1a6c50a6e146f8644850d389a91317a8ce13f5/docs/research/loudness-and-limiting.md#r-gain-rail-tuning
- Cross-device gain-rail findings: https://github.com/antoinecellerier/speaker-tuning-to-easyeffects/blob/fd1a6c50a6e146f8644850d389a91317a8ce13f5/docs/cross-device-findings.md

CLI behavior verified from the pinned source:
- `--list` lists endpoints and profiles.
- `--profile music` explicitly selects the `music` profile. Upstream issue #46's package declared it as the default; the local archive's `<default_profile>` must be verified from its own dry-run.
- `--dry-run` computes and reports the preset without writing files.
- `--skip-ee-check` skips the post-run EasyEffects environment check, useful when generating on a machine without EasyEffects installed.
- `--output-dir` and `--irs-dir` redirect generated files; never rely on the default user EasyEffects folders for this experiment.
- `--all-profiles` is not the right first test: each eligible profile can produce multiple IEQ voicings (Balanced, Detailed, Warm), so it can create substantially more than eight files.

Decision: retain this converter as the primary *analysis* tool, not as an automatic installation path. Start with an explicit `music` dry-run and inspect every warning, gain-rail message, response table and profile report. Only then consider writing temporary files for independent inspection. Do not enable autoload, install into EasyEffects, or activate a PipeWire filter-chain at this stage.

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

1. Hardware detection: require DMI identity `ThinkPad T495` and match the active ALSA/HDA codec/subsystem pair `10EC:0257` + `17AA:5125`. The read-only helper `scripts/blackstar-t495-dolby-detect.sh` checks both. This establishes eligibility only; it does not select or activate DSP.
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

Proceed with a documentation-first, opt-in T495 audio investigation. The first experiment is a no-write default-profile dry-run followed by a separate `--profile music` dry-run with the pinned upstream converter. An independent T495 report for the same codec/subsystem found audible problems with the generated preset, and upstream analysis identified a gain-rail/profile-selection hazard. The user's archive came from a differently named driver package, so its exact tuning values/default profile must be verified locally. Do not generate all profiles or install/activate any filter until both dry-run outputs are reviewed. No Dolby package, proprietary asset, audio filter or default audio-routing change is added to the ISO at this stage.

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

The exact HDAUDIO_DEV_0257_SUBSYS_17AA5125_PCI_SUBSYS_512517AA.xml was parsed from the user-supplied archive. Its metadata identifies DAX 3, tuning version 50, dated 2019-02-13, and the DolbyAudioPremium SKU. The endpoint is internal_speaker, operating mode normal, 48,000 Hz, two channels. The pinned upstream converter's T495 issue #46 independently identifies this same codec/subsystem and matching XML filename in a Lenovo T495 report; that report is a valuable external cross-check, not proof that the exact archive/package revision is byte-identical.

The nine profiles are dynamic, movie, music, game, voice, personalize_user1, personalize_user2, personalize_user3 and off. The global constants include 20 frequency bands for the IEQ curves (balanced, detailed, warm) and separate 20-element arrays for graphic-EQ values. These are not the same control as the 10-band EQ shown in the Windows UI.

Profile flags observed in the XML:
- music: IEQ enabled with the ieq_balanced curve; regulator enabled; graphic EQ and bass enhancer disabled. The volume-leveler enable flag is marked for reinspection against the original local XML because earlier notes disagree; do not infer this stage from the profile name or Windows UI. The local XML's `<default_profile>` value has not been reverified here.
- voice: dialog enhancer enabled; IEQ and volume-leveler disabled; regulator enabled.
- game: IEQ and volume-leveler disabled; regulator enabled; surround decoder enabled.
- off: IEQ, dialog enhancer and volume-leveler disabled; audio optimizer disabled.
- The tuning-vlldp section enables audio optimizer for the active non-off profiles. This is a distinct section from the tuning-cp controls and must be mapped according to the converter parser, not inferred from the UI.
- Upstream issue #46 identifies `music` as this T495 tuning's declared `default_profile`. The converter's default first-profile choice is `dynamic`, and upstream analysis notes that the dynamic profile's MI steering cannot be reproduced by its static Linux chain. For the first diagnostic pass, explicitly select `music`; do not assume this alone guarantees Windows equivalence.

These flags are source observations, not proof that the Linux conversion will reproduce the Windows APO. The XML's presence of regulator, virtualizer, optimizer or multiband-related parameters does not prove the corresponding Linux stage is enabled or semantically equivalent.

## Reproducible local conversion procedure

This procedure deliberately starts with a no-write diagnostic. The T495 tuning has a documented gain-rail/profile-selection issue in upstream issue #46, so do not begin with `--all-profiles`, `--autoload`, or installation.

Run as an ordinary user. Keep the Lenovo XML outside the BLACKSTAR checkout.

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
python -m pip install numpy scipy
```

The converter's required runtime libraries are NumPy and SciPy; Rich/argcomplete are optional. Avoid installing its full development requirements file for this one-off diagnostic because it also includes test tooling.

3. List the XML endpoint/profile inventory:

```bash
python dolby_to_easyeffects.py "/absolute/path/to/HDAUDIO_DEV_0257_SUBSYS_17AA5125_PCI_SUBSYS_512517AA.xml" --list
```

4. Run a no-write dry-run using the converter's default profile first. This reveals which profile it selects and whether the actual local XML declares a different default:

```bash
python dolby_to_easyeffects.py "/absolute/path/to/HDAUDIO_DEV_0257_SUBSYS_17AA5125_PCI_SUBSYS_512517AA.xml" \
  --dry-run --skip-ee-check
```

Save the complete terminal output. If `music` is present, run a second diagnostic explicitly selecting it:

```bash
python dolby_to_easyeffects.py "/absolute/path/to/HDAUDIO_DEV_0257_SUBSYS_17AA5125_PCI_SUBSYS_512517AA.xml" \
  --profile music --dry-run --skip-ee-check
```

Stop if there are parse errors, unexpected profile selection, unexplained warnings, gain-rail/unprotected-band warnings, or output values that cannot be reconciled with the **local** XML. Review the reported AO curve, IEQ curve, regulator thresholds, volume boost, declared default profile and any stages marked approximated/not reproduced. Do not “fix” a warning by guessing a gain offset or disabling protection. The `music` run is a comparison because upstream issue #46 used it as the XML default; it is not assumed to be the local archive's default.

5. Only after both dry-runs are reviewed, generate a temporary, non-installed copy of the selected profile's voicings for structural inspection:

```bash
mkdir -p /tmp/blackstar-t495-output/presets /tmp/blackstar-t495-output/irs
python dolby_to_easyeffects.py "/absolute/path/to/HDAUDIO_DEV_0257_SUBSYS_17AA5125_PCI_SUBSYS_512517AA.xml" \
  --profile music --output-dir /tmp/blackstar-t495-output/presets \
  --irs-dir /tmp/blackstar-t495-output/irs --skip-ee-check
find /tmp/blackstar-t495-output -type f -printf '%P %s bytes\\n' | sort
```

This example creates the `music` profile's available IEQ voicings (normally Balanced, Detailed and Warm). If the local dry-run shows that `music` is not the intended profile, replace it with the profile selected for the controlled comparison. It writes only under `/tmp`; it does not enable autoload, install into EasyEffects, or change PipeWire. The converter's successful exit status is not acceptance. Inspect JSON schema, IRS integrity, filter stages, peak/headroom, and all diagnostics. Never activate these files before independent listening/clipping tests on the actual T495.

## Converter and alternate-pipeline comparison

The primary converter accepts a Dolby tuning XML as a positional input and parses its endpoint/profile data. Its discovery code can match a tuning filename against detected codec/subsystem identifiers, but supplying a path directly bypasses that discovery step; BLACKSTAR must independently verify 10EC:0257 plus 17AA:5125 before any activation. Its documented EasyEffects path targets version 8.x and generates FIR/IRS data plus a preset; its PipeWire route has a separate plugin dependency set. The reviewed upstream branch head was fd1a6c50a6e146f8644850d389a91317a8ce13f5 (MIT license). No upstream code is vendored into BLACKSTAR yet.

The ThinkPad-specific reference documents a generation path from Lenovo's driver package and supports locating DEV_0257 files by subsystem ID. However, its published assets are Z16 Gen 1 only. Its helper script's built-in known-ID list does not contain the T495 subsystem 17AA5125; therefore its helper's known-device message cannot validate this T495. The generic generator can search the extracted driver tree for SUBSYS_17AA5125, but the script clones the converter's moving default branch and its optional --install copies generated files directly into EasyEffects. Do not use that installation mode in BLACKSTAR. For a reproducible comparison, pin both source revisions, generate into isolated temporary directories, and keep installation disabled.

Execution status: the source ZIP was available and inspected locally, but the current execution environment could not resolve github.com for cloning the converter repository. Consequently, neither converter has been run against the T495 XML, and no generated presets, IRS files, or PipeWire configuration are claimed. The upstream converter revision above is recorded for a later reproducible run; no network-dependent build step or proprietary asset was added to the ISO.


## Current detector implementation

The repository now contains `scripts/blackstar-t495-dolby-detect.sh`. Run it from the checkout with:

```bash
bash scripts/blackstar-t495-dolby-detect.sh
```

It requires the DMI product name/version to identify ThinkPad T495 and at least one readable ALSA HDA codec dump to report both Realtek vendor/device `10EC:0257` and subsystem `17AA:5125`. It is read-only and exits non-zero if either identity check fails or the codec inventory is unavailable. It does not inspect or import the proprietary XML, generate presets, install EasyEffects, start services, select an audio sink, or alter routing.

The helper is an eligibility gate only. Automatic profile selection and activation remain deliberately unimplemented until the exact local XML has been converted and reviewed, the generated chain passes headroom/clipping inspection, and physical T495 listening plus sink-isolation and rollback tests pass. A matching hardware ID must never cause DSP to turn on by itself at this stage.
