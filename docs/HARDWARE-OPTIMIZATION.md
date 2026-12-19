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
Intel microcode, AMD graphics firmware, Mesa/Vulkan diagnostics, PCI and sensor tools, zram-tools, power-profiles-daemon, sysbench and the automatic hardware test suite. Intel microcode is loaded only on matching Intel CPUs. Debian package verification remains enabled.

## Automatic hardware test
The live ISO installs the command `blackstar-test` and a KDE application-menu entry named **BLACKSTAR Hardware Test**.

Run it from a terminal:

    blackstar-test

Or open the application menu and select **BLACKSTAR Hardware Test**. The suite writes a timestamped text report in the user's home directory. A different destination can be supplied:

    blackstar-test /path/to/report.txt

The non-destructive quick suite checks boot mode, OS/kernel, CPU, RAM, PCI/GPU driver, OpenGL/Vulkan availability, ALSA/PipeWire visibility, NetworkManager and basic network/DNS connectivity, USB, storage, sensors, systemd failed units, journal error count, and short CPU/memory sysbench runs.

It does not change system settings, write to storage devices, run prolonged stress tests, or automatically suspend/reboot the machine. It cannot prove audio output quality, physical GPU performance, game performance, long-term stability, or suspend/resume. Some checks are reported as warnings when hardware, a graphical session, sensors, or network access is unavailable; warnings are not automatically hardware failures.

The report avoids collecting MAC addresses, disk serial numbers and machine IDs. Review it before sharing.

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


## Diagnóstico detalhado (suíte 1.2)
A versão 1.1 apresenta até 30 entradas de erro do journal do boot atual, mascarando endereços MAC, IPv4, UUIDs e nomes de usuário em caminhos /home. Entradas adicionais são contabilizadas, mas omitidas do relatório.

A seção NVMe consulta sensores hwmon identificados como NVMe, mostra rótulos e temperaturas e emite aviso a partir de 70°C (aviso elevado) ou 80°C (muito alto). Quando nvme-cli ou smartmontools já estiverem instalados, consulta também campos SMART selecionados, sem exibir números de série. Essas verificações são somente leitura; a ausência das ferramentas SMART não instala pacotes nem altera o sistema.

Os limites térmicos são alertas conservadores de triagem, não diagnóstico de defeito. Compare os valores com as especificações do fabricante e considere a carga do dispositivo. O relatório deve ser revisado antes de compartilhado, pois a redação automática não garante anonimização de todo conteúdo de logs.


Na suíte 1.2, cada conjunto hwmon NVMe tenta ser associado ao controlador, modelo e namespaces correspondentes por meio de sysfs; números de série não são exibidos. A temperatura Composite é tratada como indicador principal: avisos a partir de 70°C e aviso elevado a partir de 80°C. Sensores auxiliares são exibidos separadamente e não geram aviso até 85°C, pois seu significado e limites variam entre fabricantes. Isso evita classificar automaticamente um sensor auxiliar isolado como superaquecimento do SSD.

No journal, mensagens conhecidas de integração opcional do PowerDevil/DDC-I²C e OBEX/Evolution são contabilizadas como informação separada. Elas não geram aviso de saúde do sistema quando são as únicas entradas; quaisquer outros erros continuam sendo exibidos e classificados como WARN. A filtragem é limitada a padrões específicos e não desativa serviços nem altera permissões.


## Machinist MR9A PRO V1.2 compatibility

A dedicated read-only audit is included as `blackstar-mr9a-audit` with a KDE launcher named **BLACKSTAR MR9A PRO Audit**. It records DMI/BIOS identity, CPU power interfaces, PCI/chipset inventory, hwmon driver exposure, ACPI/IOMMU/kernel diagnostics, PCIe link status, DIMM SMBIOS data and EDAC counters where available.

See [MR9A PRO V1.2 compatibility profile](MR9A-PRO-V1.2.md) for scope, limitations and the physical validation plan. The audit does not load Super I/O modules, run sensors-detect, change CPU/PCIe power settings, write registers, or modify firmware. The board revision must be confirmed from the PCB marking; DMI strings alone are not authoritative.
