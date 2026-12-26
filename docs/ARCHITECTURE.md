# Arquitetura do BLACKSTAR LINUX

## Estado da decisão

A arquitetura descrita aqui é **provisória**. Debian 13 Trixie é a base inicial de desenvolvimento, não uma escolha irreversível nem uma declaração de superioridade em desempenho. A decisão final depende de build reproduzível, boot, instalação, segurança, atualização e testes comparativos.

## Requisitos de projeto

1. Ser possível construir a imagem de forma automatizada no GitHub Actions.
2. Ter um ciclo de manutenção sustentável por uma equipe pequena.
3. Permitir atualizações de segurança e correções rastreáveis.
4. Suportar hardware amd64 amplo, incluindo GPUs AMD.
5. Oferecer uma experiência desktop e de jogos sem depender de patches proprietários desnecessários.
6. Ter rollback ou recuperação documentada.
7. Não sacrificar estabilidade por ganhos de desempenho não medidos.

## Base e política de distribuição

- Base inicial: Debian 13 (Trixie), amd64.
- Gerenciamento: APT e pacotes Debian.
- Repositórios: Debian oficial como fonte padrão; backports somente para componentes selecionados, revisados e testados.
- Não misturar indiscriminadamente suites Debian nem habilitar repositórios de terceiros sem revisão.
- Não fixar números de versão de kernel, Mesa ou Plasma na documentação sem registrar a origem e a data de validação.
- Reavaliar Debian, Ubuntu LTS e Fedora em protótipos comparáveis antes de declarar a base definitiva.
- Não manter duas bases de produção em paralelo na primeira geração.

## Camadas

1. **Boot:** UEFI como alvo prioritário; suporte a BIOS legado será validado e documentado. Bootloader e parâmetros devem ser testados em VM e hardware.
2. **Sistema-base:** Debian, APT, systemd, bibliotecas, certificados e ferramentas essenciais.
3. **Hardware:** kernel, microcódigo Intel/AMD quando aplicável, firmware, AMDGPU, Mesa, RADV, áudio e rede.
4. **Desktop:** KDE Plasma, Wayland como sessão preferencial quando suportada e X11 quando necessário para compatibilidade.
5. **Aplicações:** navegador, ferramentas de produtividade e componentes de jogos selecionados por política de manutenção.
6. **Operação:** atualização, segurança, diagnóstico, recuperação e documentação.
7. **Engenharia:** build, testes, SBOM/proveniência, checksums, assinatura e releases.

## Gráficos AMD

Para a Radeon RX 6600, a direção inicial é:
- Driver de kernel AMDGPU.
- Mesa para OpenGL.
- RADV para Vulkan.
- Firmware AMD apropriado.
- Bibliotecas de 64 e 32 bits quando necessárias para jogos.

A versão final deve ser uma combinação validada de kernel, firmware e Mesa. Não assumir que a versão mais recente de um componente isolado oferece o melhor resultado. AMDGPU-PRO não será padrão sem requisito concreto e teste que justifique sua inclusão.

## Gerenciamento de energia

A política de perfis, ações AMDGPU, detecção de hardware, defaults conservadores e critérios para futuras integrações KDE está documentada em [docs/POWER-MANAGEMENT.md](POWER-MANAGEMENT.md). PowerDevil e Power Profiles Daemon permanecem a única pilha de perfis suportada; não adicionar gerenciadores concorrentes nem forçar governors ou parâmetros de kernel.

## Perfis de produto

### Universal
- Uma configuração genérica amd64.
- Binários distribuídos sem -march=native.
- Defaults conservadores e compatibilidade como prioridade.
- Nenhum ajuste agressivo aplicado apenas porque funcionou na máquina de referência.

### Performance
- Mesmo sistema-base e repositórios da edição Universal.
- Ajustes opcionais por pacote/configuração.
- Cada ajuste tem hipótese, baseline, método, resultado, hardware testado e reversão.
- Nenhum perfil deve desativar segurança ou atualizações.
- Não constitui uma segunda distribuição ou uma suite Debian separada.

## Sistema de arquivos e recuperação

- ext4 como opção padrão inicial por simplicidade e compatibilidade.
- Btrfs poderá ser oferecido como opção de instalação se snapshots, espaço e recuperação forem testados.
- Manter um kernel anterior quando tecnicamente viável.
- Documentar recuperação de boot e restauração de snapshots.
- Não prometer rollback transacional completo em uma instalação APT tradicional.

## Segurança e atualizações

- Repositórios Debian assinados e verificação APT habilitada.
- Repositório próprio, se criado, deverá ter metadados assinados e processo de publicação controlado.
- Atualizações de segurança devem permanecer habilitadas na ISO instalada.
- Actions com permissões mínimas; actions externas devem ser fixadas por SHA em pipelines de release.
- Gerar checksums e, antes de release pública, assinar artefatos.
- Não publicar imagem como estável antes de testes de atualização e recuperação.

## Construção e qualidade

A primeira ISO é uma imagem live mínima para validar a cadeia de construção. Não representa o produto final. O pipeline deve registrar commit, suite, arquitetura, versões das ferramentas, logs e checksum. Builds que não inicializam não passam no critério de aceite.

## Decisões ainda abertas

- Base definitiva após protótipos comparáveis.
- Política e cadência de kernel/Mesa/firmware.
- Versão do KDE disponível e suportada.
- Suporte final a BIOS legado.
- Instalador (Calamares ou alternativa) e integração.
- Política de Secure Boot e assinatura.
- Licença, marcas e política de suporte.
