# Solução de problemas

## Build falhou
- Abrir logs completos do workflow.
- Identificar etapa e código de saída.
- Conferir espaço em disco e dependências.
- Reproduzir em Debian compatível.

## ISO não inicializa
- Conferir checksum.
- Testar outra VM e firmware UEFI/BIOS.
- Anexar logs e configuração da VM.

## Sem aceleração AMD
- Conferir firmware carregado.
- Verificar módulo amdgpu e mensagens do kernel.
- Conferir versões Mesa e Vulkan.
- Coletar lspci -k, glxinfo -B e vulkaninfo --summary, quando disponíveis.
