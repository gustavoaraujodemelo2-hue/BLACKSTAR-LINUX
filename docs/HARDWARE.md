# Compatibilidade de hardware

## Alvo inicial

- Arquitetura: amd64 (x86-64).
- Hardware de referência: Intel Xeon E5-2640 v4 (10 núcleos/20 threads), AMD Radeon RX 6600 8 GB e 16 GB DDR4.

O hardware de referência orienta desenvolvimento e benchmarks, mas não define requisitos mínimos nem comprova compatibilidade geral.

## Matriz de verificação

| Componente | Verificação necessária | Estado |
|---|---|---|
| CPU Intel | Identificação, microcode, SMT e estabilidade | Pendente |
| GPU AMD | AMDGPU, firmware, aceleração e logs do kernel | Pendente |
| OpenGL | Mesa e renderizador ativo | Pendente |
| Vulkan | RADV e `vulkaninfo --summary` | Pendente |
| Vídeo | Decodificação/encode acelerados, quando suportados | Pendente |
| Áudio | PipeWire, dispositivos e saída/entrada | Pendente |
| Rede | Ethernet, Wi-Fi, DHCP e reconexão | Pendente |
| Armazenamento | NVMe, SATA, detecção e montagem | Pendente |
| Energia | Suspensão, retomada e consumo | Pendente |
| Firmware | UEFI, Secure Boot e atualização de firmware | Pendente |

## Placa Machinist MR9A PRO V1.2

A auditoria específica e seus limites estão documentados em [MR9A-PRO.md](MR9A-PRO.md). A coleta não certifica compatibilidade e não aplica ajustes automáticos.

## Evidência

Para cada teste aprovado, anexar data, commit/ISO, modelo do dispositivo, versões de kernel/firmware/Mesa, comandos e logs. Exemplos de coleta: `lspci -nnk`, `dmesg`, `glxinfo -B` e `vulkaninfo --summary`.

Não declarar suporte a um dispositivo apenas porque o driver existe no kernel. É necessário testar a função real e registrar limitações.
