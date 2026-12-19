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
Intel microcode, AMD graphics firmware, Mesa/Vulkan diagnostics, PCI and sensor tools, zram-tools, power-profiles-daemon and sysbench. Intel microcode is loaded only on matching Intel CPUs. Debian package verification remains enabled.

## Commands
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

The script reports CPU and memory throughput only. It is not a GPU/game benchmark. GPU validation requires glxinfo -B and vulkaninfo --summary in a real graphical session.

## Limitations
- GitHub-hosted runners do not represent the target Xeon/RX 6600.
- QEMU does not validate AMDGPU acceleration, game performance, audio, suspend/resume or thermals.
- zram-tools service and power profile availability must be confirmed at runtime.
- No performance claim is approved until baseline and tuned measurements exist.
