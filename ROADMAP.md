# Roadmap BRASIL Linux

Marcar uma tarefa como concluída exige implementação, teste e documentação. Criar arquivo ou workflow não equivale a validar funcionalidade.

## 01 — Fundação
- [x] Estrutura documental e scaffold inicial.
- [ ] Confirmar nome, identidade, licença e política de marcas.
- [ ] Definir versionamento e política de suporte.
- [ ] Revisar contribuição, segurança e templates.

## 02 — Arquitetura
- [x] Registrar Debian 13 amd64 como base provisória.
- [x] Definir perfis Universal e Performance sobre uma base comum.
- [x] Documentar critérios de comparação Debian, Ubuntu LTS e Fedora.
- [ ] Aprovar base definitiva após protótipos e validação.
- [ ] Definir política de kernel, Mesa, firmware e repositórios.
- [ ] Definir UEFI e eventual suporte BIOS legado.

## 03 — Sistema-base
- [x] Criar configuração inicial live-build.
- [x] Corrigir o script para habilitar segurança e exigir APT seguro.
- [x] Validar a suite trixie-security no build real e na imagem gerada.
- [x] Construir ISO experimental no Actions.
- [x] Manter a linha de inicialização Debian Live mínima (`boot=live components`), com teste de regressão e documentação.
- [x] Incluir e habilitar `systemd-timesyncd` pela unidade oficial do Debian (`sysinit.target`), com teste offline de habilitação e documentação.
- [x] Verificar artefato, checksum e logs.
- [x] Inicializar em VM BIOS e UEFI e alcançar userspace/login.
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
- [ ] Construir e validar ISO com os pacotes KDE instalados.
- [ ] Validar login e sessão Plasma Wayland em VM.
- [ ] Avaliar X11 para compatibilidade.
- [ ] Medir consumo e responsividade.
- [x] Criar perfil de build opt-in para protótipo Calamares com pacotes oficiais Debian Trixie, separado da ISO normal.
- [x] Normalizar as fontes APT finais do protótipo para um único `debian.sources` Deb822 assinado, mantendo os repositórios HTTPS oficiais e sem ativar backports automaticamente; incluir teste do helper.
- [ ] Construir e testar o protótipo em QEMU: particionamento, instalação, primeiro boot, atualização e recuperação em disco virtual descartável.
- [x] Registrar a build #216 do perfil Calamares e os três testes manuais reportados pelo usuário em 23/12/2026: geração do artefato, inicialização no computador real e instalação pelo Calamares; evidências e limites em `docs/INSTALLER-PROTOTYPE.md`.
- [x] Melhorar os diagnósticos do smoke test QEMU: registrar resultado por modo e preservar captura VGA/OCR final, sem alterar parâmetros de boot de produção (PR #54).
- [ ] Implementar marcador determinístico de prontidão do userspace aplicado somente no QEMU, sem persistir argumentos de diagnóstico na ISO ou no sistema instalado.
- [ ] Investigar os resultados inconclusivos dos runs #216 (Calamares) e #217 (perfil padrão): comparar captura VGA, logs seriais e inicialização até userspace/login; validar ambos os perfis separadamente.
- [x] Registrar a confirmação manual do usuário de que o APT funciona normalmente no sistema instalado pelo Calamares (23/12/2026); ver `docs/INSTALLER-PROTOTYPE.md`.
- [x] Registrar a confirmação manual do usuário de que data e hora estão sincronizadas automaticamente após a instalação (23/12/2026); ver `docs/INSTALLER-PROTOTYPE.md`.
- [ ] Inspecionar as fontes APT instaladas para confirmar a presença de um único `debian.sources` Deb822, sem entradas duplicadas, e registrar a saída de `apt update`.
- [ ] Validar GRUB, boot Secure Boot do sistema instalado e recuperação/cancelamento; registrar evidências antes da aprovação do instalador.
- [ ] Revisar configuração, módulos, remoção dos pacotes live e instalação do bootloader; revisar identidade visual própria do BRASIL Linux (tema, wallpaper e arte gráfica).
- [ ] Comparar Calamares com Debian Installer e registrar a decisão antes de escolher o instalador definitivo.

## 09 — Aplicativos
- [ ] Definir conjunto mínimo.
- [ ] Avaliar Flatpak/Flathub e política de remotes.
- [ ] Validar Steam/Proton e bibliotecas 32-bit.
- [ ] Evitar duplicação de bibliotecas.
- [ ] Medir tamanho da ISO.

## 10 — Segurança
- [ ] Definir atualizações e repositórios confiáveis.
- [ ] Validar AppArmor, firewall e Secure Boot.
- [ ] Revisar serviços e permissões.
- [ ] Verificar proveniência e checksums.
- [ ] Definir assinatura de artefatos e reporte de vulnerabilidades.

## 11 — CI/CD
- [ ] Validar YAML e scripts em PRs.
- [ ] Fixar actions por SHA nos workflows de release.
- [ ] Construir ISO sob demanda e em tags.
- [ ] Guardar logs e artefatos.
- [ ] Gerar SHA-256.
- [ ] Publicar release após aprovação.

## 12 — Testes e benchmarks
- [ ] Aplicar a matriz em docs/VALIDATION-MATRIX.md.
- [ ] Comparar baseline Debian e BRASIL Linux.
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

## Critério geral
Uma tarefa só pode ser marcada [x] quando houver evidência verificável: teste, log, benchmark, revisão ou release.
