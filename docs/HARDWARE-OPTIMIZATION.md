# Hardware audit and optimization profiles

## Reference target
- Intel Xeon E5-2640 v4 (Broadwell-EP, 10 cores / 20 threads).
- AMD Radeon RX 6600 8 GB (AMDGPU + Mesa + RADV).
- 16 GB DDR4.
- Storage, motherboard, firmware, cooling and display are not yet confirmed.

## Policy
Universal is the default and preserves kernel, scheduler, firmware and memory defaults. Performance is opt-in and only requests a performance power mode when the platform advertises it. It may enable the zram-tools service when installed. It does not overclock, undervolt, force CPU governors, change boot parameters, disable security, or apply speculative sysctl tweaks.

The Xeon and RX 6600 remain supported by the generic amd64 build. Never compile distribution binaries with -march=native.

## Included tools
Intel microcode, AMD graphics firmware, Mesa/Vulkan diagnostics, PCI and sensor tools, zram-tools, power-profiles-daemon, sysbench and the automatic hardware test suite.

## Firmware and proprietary compatibility

The live image enables Debian's `non-free-firmware` component and includes redistributable firmware packages for AMD graphics, Intel graphics and wireless/audio devices, Realtek, Broadcom/Cypress, Qualcomm Atheros, MediaTek, Marvell, Bluetooth, Cirrus audio, and TI connectivity. The `firmware-linux` metapackage also brings in Debian's general kernel-firmware baseline. These firmware blobs are loaded only by matching kernel drivers; this does not replace the in-kernel drivers with proprietary kernel modules.

The package set is validated against Debian Trixie in CI with APT simulation. Firmware redistribution follows the license terms of the Debian packages and archive. Hardware-specific vendor kernel modules such as NVIDIA's proprietary driver or Broadcom STA are not forced into the default live image: they require device detection and separate checks for kernel updates, DKMS, Secure Boot signing and recovery. A guided optional installation path can be added when a supported device actually requires one.
The architecture-specific selection, legacy-driver limits and safe NVIDIA integration rules are maintained in [NVIDIA graphics driver policy](NVIDIA-GRAPHICS-DRIVERS.md).

Intel microcode is loaded only on matching Intel CPUs. Debian package verification remains enabled.

## Firmware updates in KDE Discover

The desktop image includes Debian's `fwupd` daemon, the signed amd64 UEFI updater binary and `plasma-discover-backend-fwupd`. This integrates supported device-firmware updates into the existing KDE Discover interface; it does not install a second software center.

Discover only offers updates when the detected device and its vendor firmware are supported by fwupd/LVFS. A device with no published update may show no firmware update at all. Firmware updates are hardware-specific operations and should be applied only when offered for the exact device, following the vendor's power and reboot requirements. The signed UEFI helper is included for systems using Secure Boot; it does not disable or bypass Secure Boot.

CI verifies all three packages resolve from Debian Trixie using APT simulation with recommends disabled.

## Automatic hardware test
The live ISO installs `blackstar-test`, `blackstar-hw-audit` and `blackstar-mr9a-audit`, plus a KDE application-menu entry named **BRASIL — Teste de hardware**.

Run it from a terminal:

    blackstar-test

Or open the application menu and select **BRASIL — Teste de hardware**. The suite writes a timestamped text report in the user's home directory with mode 0600. A supplied report destination must not already exist; symbolic links and overwrites are rejected:

    blackstar-test /path/to/report.txt

The non-destructive quick suite checks boot mode, OS/kernel, CPU, RAM, PCI/GPU driver, OpenGL/Vulkan availability, ALSA/PipeWire visibility, NetworkManager and basic network/DNS connectivity, USB, storage, sensors, systemd failed units, journal error count, and short CPU/memory sysbench runs.
For NVIDIA display controllers, the report also prints the exact PCI ID and active kernel driver. It does not infer the open/proprietary module flavor from the `nvidia` module name or recommend an installation automatically.

It does not change system settings, write to storage devices, run prolonged stress tests, or automatically suspend/reboot the machine. It cannot prove audio output quality, physical GPU performance, game performance, long-term stability, or suspend/resume. Some checks are reported as warnings when hardware, a graphical session, sensors, or network access is unavailable; warnings are not automatically hardware failures.

Diagnostic output is passed through `scripts/blackstar-redact.py`, which masks MAC addresses, IPv4/IPv6 addresses, UUIDs and `/home/<user>` paths. Report files are created with `umask 077` and mode `0600`; symbolic-link report targets are rejected by the hardware inventory tools. Storage output omits mount points, the full kernel command line is not collected, and summaries display only the report basename. Review reports before sharing: automated redaction cannot guarantee removal of every possible identifier.

## Other commands
Hardware inventory:
    sudo bash scripts/blackstar-hw-audit.sh hardware-audit.txt

Preview:
    bash scripts/blackstar-apply-profile.sh performance

Apply optional profile:
    sudo bash scripts/blackstar-apply-profile.sh performance --apply

Return to balanced:
    sudo bash scripts/blackstar-apply-profile.sh universal --apply

CPU and memory tests:
    bash scripts/blackstar-benchmark.sh 30 20

## Benchmark protocol
1. Record Universal baseline first.
2. Keep kernel, firmware, Mesa, BIOS settings, room temperature and background services unchanged.
3. Allow comparable idle temperatures.
4. Run each test at least five times; report median and spread, not the best result.
5. Repeat with Performance.
6. Record temperatures, clock behavior, throttling and power mode.
7. Revert if temperature, stability, noise or responsiveness regress.

The dedicated benchmark script reports CPU and memory throughput only. It is not a GPU/game benchmark. GPU validation requires glxinfo -B and vulkaninfo --summary in a real graphical session.

## Limitations
- GitHub-hosted runners do not represent the target Xeon/RX 6600.
- QEMU does not validate AMDGPU acceleration, game performance, audio, suspend/resume or thermals.
- zram-tools service and power profile availability must be confirmed at runtime.
- No performance claim is approved until baseline and tuned measurements exist.


## Diagnóstico detalhado (suíte 1.3)

A suíte automática mantém a coleta não destrutiva e adiciona um filtro comum de privacidade para MAC, IPv4, IPv6, UUID e caminhos pessoais em `/home`. Relatórios são criados com permissões restritas (umask 077 e modo 0600). Os scripts de inventário MR9A e hardware não exibem pontos de montagem; a auditoria geral também não coleta a linha completa de parâmetros do kernel.

A seção NVMe associa sensores hwmon ao controlador, modelo e namespaces quando possível. A temperatura Composite é o indicador primário: avisos a partir de 70°C e aviso elevado a partir de 80°C. Sensores auxiliares são informativos e usam limite conservador de 85°C. Os limites são triagem, não diagnóstico de defeito; compare com as especificações do fabricante.

Erros conhecidos de integrações opcionais PowerDevil/DDC-I²C e OBEX/Evolution são classificados separadamente. Outros erros do journal continuam visíveis, após redação dos identificadores. A suíte não comprova estabilidade prolongada, qualidade de áudio, desempenho em jogos ou suspensão/retomada.
