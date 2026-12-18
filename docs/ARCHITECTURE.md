# Arquitetura

## Princípios
- Base Debian e ferramentas nativas sempre que possível.
- Compatibilidade primeiro; otimizações específicas isoladas.
- Componentes configuráveis e testáveis.
- Builds automatizadas e logs preservados.
- Nenhum ajuste de desempenho sem medição e reversão.

## Camadas
1. Boot: firmware UEFI/BIOS, GRUB e ambiente live.
2. Base: Debian, APT, systemd, firmware e bibliotecas.
3. Hardware: kernel, microcode, AMDGPU, Mesa/RADV e áudio.
4. Desktop: KDE Plasma e aplicações.
5. Operação: segurança, atualização, diagnóstico e recuperação.
6. Engenharia: scripts, testes, CI e release.

## Perfis
**Universal:** configurações genéricas amd64. Não usar -march=native em binários distribuídos.

**Performance:** ajustes opcionais, reversíveis e medidos. Cada ajuste deve ter baseline, resultado, hardware testado e impacto na compatibilidade.

## Hardware de referência
Xeon E5-2640 v4, Radeon RX 6600 8 GB e 16 GB DDR4. Não define os requisitos mínimos.

## Decisões pendentes
- Versão de Plasma disponível na suite Debian escolhida.
- Política de firmware e non-free-firmware.
- Suporte a BIOS legado além de UEFI.
- Instalador e integração.
- Licença do projeto e política de marcas.
