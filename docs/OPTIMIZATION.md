# Otimização e desempenho

Toda otimização precisa de hipótese, baseline, método, resultado e reversão. Evitar tweaks sem validação.

## CPU e compilação
- Manter binários Universal compatíveis com amd64.
- Não distribuir builds com -march=native.
- Avaliar flags padrão Debian antes de alterar.
- LTO/PGO somente após testes de compatibilidade, tempo e ganho.
- Kernel próprio somente se houver benefício mensurável.

## Memória
- Medir consumo em idle e sob carga.
- Avaliar zRAM e swap conforme RAM disponível.
- Não desabilitar swap nem alterar sysctl sem teste.

## Armazenamento
- Validar TRIM, scheduler e montagem com dados reais.
- Não aplicar parâmetros universais a todos os SSDs/NVMes.
- Registrar filesystem e hardware.

## GPU
Preferir AMDGPU do kernel e Mesa/RADV Debian. Instalar firmware necessário e validar OpenGL, Vulkan e vídeo.

## Benchmarks
Registrar hardware, kernel, pacotes, temperatura, perfil de energia, versão do benchmark, comando, repetições e dispersão.

## Perfis
Universal mantém defaults seguros. Performance agrega ajustes testados e reversíveis.
