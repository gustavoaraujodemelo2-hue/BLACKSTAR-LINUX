# Roadmap BLACKSTAR LINUX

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
- [ ] Medir baseline do kernel Debian.\n- [x] Criar auditoria automatizada de hardware e scripts de perfil Universal/Performance.\n- [x] Integrar suíte automática de testes rápidos de hardware e relatório à ISO live.\n- [x] Adicionar ferramenta reproduzível de benchmark de CPU e memória.\n- [ ] Executar baseline e perfil Performance no Xeon/RX 6600 físico.
- [ ] Validar microcode Intel e SMT.
- [ ] Medir escalonamento e governor.
- [ ] Avaliar flags sem quebrar portabilidade.
- [ ] Considerar kernel próprio apenas com benefício demonstrado.

## 06 — Memória e armazenamento
- [ ] Medir RAM em idle e sob carga.\n- [ ] Comparar zRAM ligada/desligada com workloads reais.
- [ ] Avaliar zRAM e swap.
- [ ] Validar TRIM e parâmetros de armazenamento.
- [ ] Medir I/O em SSD, NVMe e SATA.
- [ ] Documentar reversão.

## 07 — GPU e multimídia
- [x] Incluir firmware AMD, Mesa/RADV e ferramentas de diagnóstico no manifesto base.\n- [ ] Validar firmware AMD, AMDGPU, Mesa e RADV no hardware físico.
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
- [ ] Avaliar Calamares e alternativas.
- [ ] Validar instalação em disco virtual descartável.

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
- [ ] Comparar baseline Debian e BLACKSTAR.
- [ ] Registrar versões, comandos e resultados.
- [ ] Bloquear regressões críticas.

## 13 — Release
- [ ] Congelar escopo.
- [ ] Validar ISO candidata.
- [ ] Revisar licenças e documentação.
- [ ] Gerar checksums, assinatura e notas.
- [ ] Publicar release e problemas conhecidos.

## 14 — Plataforma Lenovo ThinkPad T495

- [ ] Executar scripts/blackstar-t495-audit.sh e anexar relatório sanitizado; confirmar SKU exato do Ryzen 7 PRO e inventário PCI/USB/ACPI.
- [ ] Validar boot UEFI, instalação, armazenamento e sessão KDE no hardware físico.
- [ ] Validar AMDGPU/Vega, firmware, Mesa, Vulkan, aceleração de vídeo e brilho.
- [ ] Identificar e validar a variante Wi-Fi/Bluetooth e Ethernet.
- [ ] Validar teclado, teclas Fn, TrackPoint, touchpad, webcam, microfone e leitor biométrico quando presente.
- [ ] Validar USB-A/USB-C, carregamento USB-C, HDMI/DisplayPort e leitor SD quando presente.
- [ ] Validar bateria, consumo, frequência da CPU, térmicas, ventoinha e suspensão/retomada.
- [ ] Produzir relatório sanitizado de hardware e evidências de testes físicos.
- [ ] Implementar somente ajustes ThinkPad opt-in, reversíveis e justificados por medições.
- [ ] Manter o perfil T495 independente do perfil Machinist MR9A PRO/X99.
- [ ] Não declarar suporte completo antes de concluir a matriz física em docs/THINKPAD-T495-COMPATIBILITY.md.

## 15 — Áudio específico de notebooks
- [ ] Executar dry-run sem perfil explícito e depois `music` com o conversor fixado; comparar o default e os valores do XML local com o alerta upstream do T495 (ALC257, 17AA:5125) antes de gerar arquivos; ver docs/THINKPAD-T495-DOLBY-AUDIO.md.
- [ ] Revalidar os nove tipos de perfil do XML (oito ativos e `off`) e as três voicings IEQ por perfil; comparar conversores somente após a análise inicial.
- [ ] Não implementar ativação automática; só considerar instalador opt-in e reversível após comparação auditiva com Windows e revisão de headroom.
- [ ] Validar clipping, latência, CPU, saídas externas e suspensão em T495 físico.

## 16 — Manutenção
- [ ] Acompanhar atualizações Debian, kernel, Mesa e firmware.
- [ ] Reexecutar testes.
- [ ] Corrigir vulnerabilidades e bugs.
- [ ] Atualizar changelog e roadmap.
- [ ] Planejar próxima versão.

## Critério geral
Uma tarefa só pode ser marcada [x] quando houver evidência verificável: teste, log, benchmark, revisão ou release.
