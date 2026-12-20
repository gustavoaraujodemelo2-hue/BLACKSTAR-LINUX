# Matriz de validação

## Regra

Um item só passa com evidência anexada ou identificada (log, resultado de teste, screenshot, relatório ou artefato). Build concluído não significa boot validado; boot em VM não significa compatibilidade com hardware físico.

## Fases

| Área | Teste | Ambiente | Evidência exigida | Estado |
|---|---|---|---|---|
| Build | Construir ISO e gerar SHA-256 | GitHub Actions | Log, artefato e checksum | Pendente |
| Integridade | Recalcular checksum após download | GitHub Actions | Saída sha256sum --check | Pendente até o novo workflow passar |\n| Inspeção ISO | El Torito, SquashFS e os-release | GitHub Actions | Relatórios xorriso/unsquashfs | Pendente até o novo workflow passar |\n| Boot BIOS/UEFI | Inicializar live ISO e alcançar marcador serial de userspace/login | QEMU/TCG no GitHub Actions | Logs seriais BIOS e UEFI | Pendente até o novo workflow passar |
| Boot UEFI | Iniciar live ISO | VM UEFI | Log e resultado visual | Aprovado na ISO-base sem KDE; rebuild KDE pendente |
| Pacotes KDE | Verificar task-kde-desktop, SDDM e Plasma no dpkg status do SquashFS | GitHub Actions | Log do verificador de manifesto | Pendente |
| Sessão Plasma | Abrir e usar sessão Wayland | VM e hardware | Screenshot, journal e checklist funcional | Pendente |
| Sessão X11 | Avaliar sessão X11 | VM e hardware | Screenshot e checklist funcional | Pendente |
| Boot BIOS | Iniciar live ISO | VM BIOS, se suportado | Log e resultado visual | Pendente |
| Rede | DHCP e conectividade | VM e hardware | Relatório | Pendente |
| Armazenamento | Detectar discos e montar filesystem | VM | Relatório | Pendente |
| Instalação | Instalar em disco virtual descartável | VM UEFI/BIOS | Relatório de instalação | Pendente |
| GPU AMD | AMDGPU e aceleração | RX 6600 física | lspci, dmesg, glxinfo, vulkaninfo | Pendente |
| Jogos | Steam/Proton e títulos de teste | RX 6600 física | Versões, logs, FPS e frametimes | Pendente |
| Áudio | PipeWire e dispositivos | VM/hardware | Relatório | Pendente |
| Suspensão | Suspender/retomar e validar GPU/rede/áudio | Hardware físico | Logs e resultado | Pendente |
| Atualização | Atualizar pacotes e reiniciar | VM | Log e versão antes/depois | Pendente |
| Recuperação | Reverter kernel/configuração | VM | Procedimento executado | Pendente |
| Segurança | APT, repositórios, firewall e serviços | VM | Checklist e logs | Pendente |
| Performance | Comparar Universal e Performance | Hardware de referência | Repetições e estatísticas | Pendente |

## Hardware de referência

- CPU: Intel Xeon E5-2640 v4.
- GPU: AMD Radeon RX 6600 8 GB.
- RAM: 16 GB DDR4.

Registrar também placa-mãe/firmware, armazenamento, monitor, versão de BIOS/UEFI, temperatura ambiente e perfil de energia quando disponíveis.

## Portão de release

Não publicar como estável se houver:
- Falha de boot ou instalação.
- Repositório de segurança desabilitado ou quebrado.
- Pacotes sem origem/verificação.
- Falha crítica de GPU, rede ou armazenamento.
- Atualização que impeça inicialização sem recuperação documentada.
- Ausência de checksums e notas de versão.

## Testes em nuvem

GitHub-hosted runners podem validar build, scripts e parte dos testes automatizados. Não substituem testes de GPU, jogos, suspensão, áudio real ou compatibilidade física.


## Revisão de permissões do GitHub Actions — 2026-12-20

**Estado: Aprovado (revisão estática dos três workflows da branch da PR #8).**

| Workflow | Gatilhos | Permissões declaradas | Resultado |
|---|---|---|---|
| `.github/workflows/iso-base.yml` | pull_request, push em main, workflow_dispatch | `contents: read` | Aprovado |
| `.github/workflows/validate-pr.yml` | pull_request, push em main, workflow_dispatch | `contents: read` | Aprovado |
| `.github/workflows/validate.yml` | pull_request, push em main, workflow_dispatch | `contents: read` | Aprovado |

Nenhum dos três workflows declara permissões de escrita, `write-all`, acesso a secrets ou uso de `pull_request_target`. O build publica artefatos por meio do mecanismo de artifacts, sem conceder `actions: write` ou `contents: write`.

**Limite da aprovação:** esta é uma revisão estática dos arquivos versionados na branch. Não comprova as configurações de segurança/restrições do repositório nem substitui revisão futura quando novos workflows ou permissões forem adicionados. A fixação de Actions por SHA permanece como item separado e pendente.
