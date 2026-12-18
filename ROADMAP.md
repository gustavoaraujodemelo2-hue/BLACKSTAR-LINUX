# Roadmap BLACKSTAR LINUX

Marcar uma tarefa como concluída exige implementação, teste e documentação; não basta criar o arquivo.

## 01 — Fundação
- [ ] Confirmar nome, identidade e escopo.
- [ ] Escolher licença e revisar licenças de terceiros.
- [ ] Definir versionamento e convenção de commits.
- [ ] Finalizar README, arquitetura, contribuição e segurança.
- [ ] Criar templates de Issues e Pull Requests.
- [ ] Definir política de suporte.

## 02 — Arquitetura
- [ ] Fixar Debian 13 (Trixie) como base inicial.
- [ ] Definir amd64 como arquitetura inicial.
- [ ] Documentar boot UEFI/BIOS e limitações.
- [ ] Definir perfis Universal e Performance.
- [ ] Registrar decisões em docs/decisions.

## 03 — Sistema-base
- [ ] Validar configuração live-build.
- [ ] Construir ISO experimental no Actions.
- [ ] Verificar artefato, checksum e logs.
- [ ] Inicializar em VM UEFI e BIOS, quando suportado.
- [ ] Testar rede e sessão live.

## 04 — Kernel e CPU
- [ ] Medir baseline do kernel Debian.
- [ ] Validar microcode Intel e SMT.
- [ ] Medir escalonamento e governor.
- [ ] Avaliar flags sem quebrar portabilidade.
- [ ] Considerar kernel próprio apenas com benefício demonstrado.

## 05 — Memória e armazenamento
- [ ] Medir RAM em idle e sob carga.
- [ ] Avaliar zRAM e swap.
- [ ] Validar TRIM e parâmetros de armazenamento.
- [ ] Medir I/O em SSD, NVMe e SATA.
- [ ] Documentar reversão.

## 06 — GPU e multimídia
- [ ] Validar firmware AMD, AMDGPU, Mesa e RADV.
- [ ] Testar OpenGL, Vulkan e aceleração de vídeo.
- [ ] Validar PipeWire.
- [ ] Testar RX 6600 e uma GPU alternativa.

## 07 — Desktop
- [ ] Escolher versão KDE disponível e compatível.
- [ ] Definir sessão Wayland/X11 conforme suporte.
- [ ] Criar tema, ícones, wallpaper e defaults.
- [ ] Medir consumo e responsividade.

## 08 — Aplicativos
- [ ] Definir conjunto mínimo.
- [ ] Avaliar Flatpak/Flathub e política de remotes.
- [ ] Evitar duplicação de bibliotecas.
- [ ] Medir tamanho da ISO.

## 09 — Segurança
- [ ] Definir atualizações e repositórios confiáveis.
- [ ] Validar AppArmor e firewall.
- [ ] Revisar serviços e permissões.
- [ ] Verificar proveniência e checksums.
- [ ] Publicar processo de reporte de vulnerabilidades.

## 10 — Instalador
- [ ] Avaliar Calamares no Debian Live.
- [ ] Configurar módulos e particionamento.
- [ ] Validar UEFI, GRUB e recuperação.
- [ ] Testar em disco virtual descartável.
- [ ] Nunca testar inicialmente em disco com dados pessoais.

## 11 — CI/CD
- [ ] Validar YAML e scripts em PRs.
- [ ] Construir ISO sob demanda e em tags.
- [ ] Guardar logs e artefatos.
- [ ] Gerar SHA-256.
- [ ] Publicar release após aprovação manual.

## 12 — Testes e benchmarks
- [ ] Criar matriz VM/hardware.
- [ ] Testar boot, rede, áudio, vídeo, GPU e instalação.
- [ ] Comparar baseline Debian e BLACKSTAR.
- [ ] Registrar versões, comandos e resultados.
- [ ] Bloquear regressões críticas.

## 13 — Release
- [ ] Congelar escopo.
- [ ] Validar ISO candidata.
- [ ] Revisar licenças e documentação.
- [ ] Gerar checksum e notas.
- [ ] Publicar release e problemas conhecidos.

## 14 — Manutenção
- [ ] Acompanhar atualizações Debian, kernel, Mesa e firmware.
- [ ] Reexecutar testes.
- [ ] Corrigir vulnerabilidades e bugs.
- [ ] Atualizar changelog e roadmap.
- [ ] Planejar próxima versão.

## Critério geral
Uma tarefa só pode ser marcada [x] quando houver evidência verificável: teste, log, benchmark, revisão ou release.
