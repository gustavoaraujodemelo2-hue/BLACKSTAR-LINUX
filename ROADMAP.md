# Roadmap BLACKSTAR LINUX

Marcar uma tarefa como concluída exige implementação, teste e documentação. Criar arquivo ou workflow não equivale a validar funcionalidade.

## 01 — Fundação
- [x] Estrutura documental e scaffold inicial.
- [ ] Confirmar nome, identidade, licença e política de marcas.
- [ ] Definir versionamento e política de suporte.
- [ ] Revisar contribuição, segurança e templates.

## 02 — Arquitetura
- [x] Registrar Debian 13 amd64 como base provisória.
- [x] Definir perfis Universal e Performance sobre uma base comum; ambos deixam serviços zRAM/swap inalterados e só solicitam o modo de energia anunciado pelo sistema.
- [x] Documentar critérios de comparação Debian, Ubuntu LTS e Fedora.
- [ ] Aprovar base definitiva após protótipos e validação.
- [ ] Definir política de kernel, Mesa, firmware e repositórios.
- [ ] Definir UEFI e eventual suporte BIOS legado.

## 03 — Sistema-base
- [x] Criar configuração inicial live-build.
- [x] Corrigir o script para habilitar segurança e exigir APT seguro.
- [x] Validar a suite trixie-security no build real e na imagem gerada.
- [x] Construir ISO experimental no Actions.
- [x] Verificar artefato, checksum e logs.
- [x] Inicializar em VM BIOS e UEFI e alcançar userspace/login.
- [x] Verificar assinaturas EFI e inicializar com Secure Boot em QEMU/OVMF; firmware físico permanece pendente.
- [ ] Testar rede, armazenamento e sessão live.

## 04 — Protótipos comparativos
- [ ] Construir protótipo Ubuntu LTS com escopo equivalente.
- [ ] Construir protótipo Fedora KDE com escopo equivalente.
- [ ] Comparar build, boot, instalação, atualização e manutenção.
- [ ] Comparar desempenho em hardware físico sob condições controladas.
- [ ] Registrar decisão final em ADR.

## 05 — Kernel e CPU
- [ ] Medir baseline do kernel Debian.
- [x] Criar auditoria automatizada de hardware e scripts de perfil Universal/Performance.
- [x] Integrar suíte automática de testes rápidos de hardware e relatório à ISO live.
- [x] Adicionar ferramenta reproduzível de benchmark de CPU e memória.
- [ ] Executar baseline e perfil Performance no Xeon/RX 6600 físico.
- [ ] Validar microcode Intel e SMT.
- [ ] Medir escalonamento e governor.
- [ ] Avaliar flags sem quebrar portabilidade.
- [ ] Considerar kernel próprio apenas com benefício demonstrado.

## 06 — Memória e armazenamento
- [ ] Medir RAM em idle e sob carga.
- [ ] Comparar zRAM ligada/desligada com workloads reais.
- [ ] Avaliar zRAM e swap.
- [ ] Validar TRIM e parâmetros de armazenamento.
- [ ] Medir I/O em SSD, NVMe e SATA.
- [ ] Documentar reversão.

## 07 — GPU e multimídia
- [x] Incluir firmware AMD, Mesa/RADV e ferramentas de diagnóstico no manifesto base.
- [ ] Validar firmware AMD, AMDGPU, Mesa e RADV no hardware físico.
- [ ] Testar OpenGL, Vulkan e aceleração de vídeo.
- [ ] Validar PipeWire.
- [ ] Testar RX 6600 e uma GPU alternativa.
- [ ] Testar suspensão e retomada.

## 08 — Desktop e instalador
- [x] Definir KDE Plasma como desktop do protótipo Debian.
- [x] Criar manifesto de pacotes KDE, SDDM, Wayland e Xorg.
- [x] Integrar o manifesto ao build automatizado.
- [x] Construir ISO e verificar os pacotes KDE no SquashFS.

- [ ] Validar login e sessão Plasma Wayland em VM e hardware representativo.
- [ ] Validar autologin SDDM para `blackstar`/`plasma.desktop`, pt-BR/ABNT2, Plasma Welcome Center e atalho visível no desktop por meio do teste de tela QEMU.
- [ ] Avaliar X11 para compatibilidade e documentar a escolha padrão.
- [ ] Configurar desktop familiar: painel inferior, menu, favoritos, bandeja, notificações e atalhos; identidade visual própria, sem copiar recursos proprietários.
- [ ] Validar rede, som, brilho, resolução, Bluetooth, impressoras, touchpad e USB pela interface gráfica.
- [ ] Medir consumo e responsividade sem prejudicar a usabilidade.
- [x] Selecionar Calamares como framework candidato e documentar configuração, identidade e critérios de segurança em [docs/INSTALLER.md](docs/INSTALLER.md).
- [ ] Integrar configuração Calamares própria do BLACKSTAR, com confirmação antes de gravações e sem branding Debian.
- [ ] Validar instalação em discos virtuais descartáveis UEFI/BIOS, criação de usuário, idioma, teclado e fuso horário.
- [ ] Testar cancelamento antes da confirmação final e provar que nenhum disco é alterado.
- [ ] Validar KDE Plasma Welcome Center e atalho `BLACKSTAR - INICIAR AQUI`, garantindo que possa ser ignorado e reaberto.

## 09 — Aplicativos
- [x] Incluir o conjunto inicial de aplicativos comuns via `task-kde-desktop` (Firefox ESR, LibreOffice Writer/Calc/Impress, Dolphin, Okular, VLC, Ark, Gwenview e Spectacle), com os pacotes de idioma/dicionários pt-BR adicionados no manifesto.
- [x] Integrar KDE Discover e PackageKit/APT à ISO e verificar os binários/pacotes no SquashFS.
- [ ] Testar em sessão Plasma real a pesquisa, instalação, atualização e remoção de aplicativos pelo Discover sem terminal.
- [ ] Definir política de fontes que mostre a origem dos aplicativos, mantenha as assinaturas e comece pelos repositórios Debian oficiais.
- [ ] Avaliar Flatpak/Flathub como fonte opcional, incluindo permissões, manutenção e atualizações; não habilitar por padrão sem essa revisão.
- [ ] Integrar atualizações gráficas do sistema e aplicativos com avisos claros de reinicialização.
- [ ] Validar Wine/Bottles e Proton apenas para aplicativos/jogos escolhidos; publicar uma matriz real de compatibilidade, sem prometer execução universal de .exe.
- [ ] Validar Steam/Proton e bibliotecas 32-bit.
- [ ] Evitar duplicação de bibliotecas e de mecanismos de atualização.
- [ ] Medir tamanho da ISO e impacto no primeiro uso.

## 10 — Segurança
- [ ] Definir atualizações e repositórios confiáveis.
- [x] Verificar assinaturas dos carregadores EFI e boot UEFI Secure Boot em QEMU.
- [ ] Validar Secure Boot, AppArmor e firewall no sistema instalado e em firmware físico.
- [ ] Revisar serviços e permissões.
- [ ] Verificar proveniência e checksums.
- [ ] Definir assinatura de artefatos e reporte de vulnerabilidades.

## 11 — CI/CD
- [x] Validar YAML e scripts em PRs.
- [x] Fixar actions por SHA completo nos workflows.
- [ ] Construir ISO sob demanda e em tags.
- [x] Guardar logs, artefatos e evidências dos testes.
- [x] Gerar e conferir SHA-256 da ISO.
- [ ] Publicar release após aprovação.

## 12 — Testes e benchmarks
- [ ] Aplicar a matriz em docs/VALIDATION-MATRIX.md.
- [ ] Comparar baseline Debian e BLACKSTAR.
- [ ] Registrar versões, comandos e resultados.
- [ ] Bloquear regressões críticas.

## 13 — Release
- [ ] Congelar escopo.
- [ ] Validar ISO candidata.
- [ ] Revisar licenças e documentação.
- [ ] Gerar checksums, assinatura e notas.
- [ ] Publicar release e problemas conhecidos.

## 16 — Manutenção
- [ ] Acompanhar atualizações Debian, kernel, Mesa e firmware.
- [ ] Reexecutar testes.
- [ ] Corrigir vulnerabilidades e bugs.
- [ ] Atualizar changelog e roadmap.
- [ ] Planejar próxima versão.

## 14 — Plataforma Lenovo ThinkPad T495
- [ ] Executar `scripts/blackstar-t495-audit.sh` e revisar o relatório sanitizado; confirmar SKU exato do Ryzen 7 PRO e inventário PCI/USB/ACPI.
- [ ] Validar boot UEFI, armazenamento e sessão KDE no hardware físico.
- [ ] Validar AMDGPU/Vega, firmware, Mesa, Vulkan, aceleração de vídeo e brilho.
- [ ] Identificar e validar as variantes Wi-Fi/Bluetooth e Ethernet.
- [ ] Validar teclado, Fn, TrackPoint, touchpad, webcam, microfone e leitor biométrico quando presentes.
- [ ] Validar USB-A/USB-C, carregamento, HDMI/DisplayPort e leitor SD quando presentes.
- [ ] Validar bateria, consumo, frequência da CPU, temperaturas, ventoinha e suspensão/retomada.
- [ ] Manter o perfil T495 independente do perfil Machinist MR9A PRO/X99.

## 15 — Áudio específico de notebooks
- [ ] Comparar os XMLs locais com o estudo upstream sem publicar arquivos proprietários.
- [ ] Executar primeiro dry-run sem perfil explícito e depois `music`; inspecionar todos os avisos e valores antes de qualquer geração de preset.
- [ ] Não implementar ativação automática nem escrever em diretórios EasyEffects por padrão.
- [ ] Validar clipping, headroom, latência, consumo e saídas externas em T495 físico.
- [ ] Não declarar equivalência com Dolby APO nem compatibilidade de áudio sem teste auditivo controlado.

## 17 — Experiência simples para quem vem do Windows
- [x] Definir a direção de produto e critérios de usabilidade em [docs/USER-EXPERIENCE.md](docs/USER-EXPERIENCE.md).
- [ ] Garantir que instalação, primeira configuração, rede, som, tela, arquivos, aplicativos e atualização possam ser feitos graficamente.
- [ ] Testar os fluxos essenciais com pessoas sem experiência em Linux e corrigir bloqueios de usabilidade.
- [ ] Criar ajuda contextual, diagnóstico compreensível e procedimento de recuperação testado.
- [ ] Não declarar a experiência pronta antes de cumprir os critérios de aceite do documento.

## Critério geral
Uma tarefa só pode ser marcada [x] quando houver evidência verificável: teste, log, benchmark, revisão ou release.
