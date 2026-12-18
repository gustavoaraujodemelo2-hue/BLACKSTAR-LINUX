# Otimização e desempenho

O objetivo é desempenho consistente, não acumular tweaks. Toda otimização precisa de hipótese, baseline, método, resultado, hardware testado, impacto na estabilidade e reversão.

## CPU e compilação
- Manter binários Universal compatíveis com amd64.
- Não distribuir builds com -march=native.
- Avaliar flags padrão da distribuição antes de alterar.
- LTO/PGO somente após testes de compatibilidade, tempo de build e ganho.
- Kernel próprio somente se houver benefício repetível e custo de manutenção justificado.
- Não forçar afinidade de CPU nem trocar scheduler sem evidência.

## Memória
- Medir consumo em idle e sob carga.
- Avaliar zRAM e swap em cenários de multitarefa e pressão de memória.
- Não desabilitar swap nem alterar vm.swappiness sem teste.
- Medir compressão, CPU consumida e latência sob pressão.

## Armazenamento
- Validar TRIM, scheduler e montagem por tipo de dispositivo.
- Não aplicar parâmetros universais a todos os SSDs/NVMes.
- Registrar filesystem, firmware e hardware.
- ext4 é o padrão inicial; Btrfs é opcional após validar snapshots e recuperação.

## GPU e jogos
- Direção inicial: AMDGPU do kernel + Mesa + RADV + firmware.
- Testar conjunto de versões, não componentes isolados.
- Incluir bibliotecas de 32 bits quando necessárias.
- Registrar versão de Proton, jogo, resolução, preset e compositor.
- Medir FPS médio, 1% low, 0,1% low quando disponível e frametime.
- Testar Wayland e X11 em cenários equivalentes.
- Não assumir que AMDGPU-PRO, kernel customizado ou uma distribuição específica será mais rápida sem comparação.

## Benchmarks
Registrar hardware, BIOS/UEFI, kernel, pacotes, temperatura, perfil de energia, versão do benchmark, comando, repetições, média/mediana e dispersão. Repetir após atualizações relevantes.

## Perfis
Universal mantém defaults seguros e portáveis. Performance agrega somente ajustes testados e reversíveis; nunca remove atualizações de segurança ou proteções essenciais.
