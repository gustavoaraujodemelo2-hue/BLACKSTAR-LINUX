# Matriz de validação

## Regra

Um item só passa com evidência identificada (log, resultado de teste, screenshot, relatório ou artefato). Build concluído não significa boot validado; boot em VM não significa compatibilidade com hardware físico.

## Estado da última execução integrada

Commit atual da `main`: `4a6cd6aa4d758b3c92964715955ecc505b44a548`, em 21 de dezembro de 2026. Validate [50904330935](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50904330935) e CodeQL Actions/Python [50904325650](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50904325650) passaram.

A ISO do commit anterior `d58cb5a862ec4d9231c193257faf8cf0c7077b84` foi construída, teve SHA-256 conferido e passou pela inspeção do SquashFS em [run 50891644008](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50891644008). SHA-256 bruto: `5787fd7ac3429822e298cb67253c12b3b4488aef58a7c6b0e578ea87a9627539`. A inspeção encontrou os pacotes KDE/Discover/Welcome Center e as configurações do usuário live e SDDM.

O QEMU desse run alcançou o marcador de userspace/login, mas o teste gráfico falhou porque as capturas começaram antes de `live-config.service` concluir e antes do início de SDDM. Os logs mostram que SDDM iniciou depois da janela antiga de screenshots. PR #33 corrigiu a ordem: agora o teste aguarda `live-config.service` e SDDM e continua exigindo OCR do atalho BLACKSTAR. A execução anterior `50901401048` foi cancelada pela política `cancel-in-progress` quando um commit posterior chegou à `main`. A nova execução, [run 50903511331](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50903511331), no commit funcional `d87dd46d`, inclui a espera por `live-config.service`/SDDM e os pacotes de aplicativos pt-BR; estava em andamento no último registro. Não declarar a sessão gráfica aprovada até seu resultado.

| Área | Teste | Ambiente | Evidência | Estado |
|---|---|---|---|---|
| Validação estrutural | Bash, shfmt, ShellCheck, Prettier, manifests, guardas TLS/APT, privacidade, perfis e primeiro boot | GitHub Actions | [Validate 50904330935](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50904330935) | Aprovado no commit `4a6cd6aa` |
| CodeQL | Análise de GitHub Actions e Python | GitHub Actions / CodeQL | [CodeQL 50904325650](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50904325650) | Aprovado no commit `4a6cd6aa` |
| Build ISO anterior | Bootstrap Debian Trixie, atualização APT e build live | GitHub Actions | [Run 50891644008 — build](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50891644008) | Build aprovado no commit `d58cb5a8` |
| Transporte APT | `trixie-security` via HTTPS, CA bundle, validação TLS e assinaturas | Logs do build | [Run 50891644008](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50891644008) | Aprovado no build anterior |
| Integridade do artefato | SHA-256 interno, estrutura El Torito e SquashFS | GitHub Actions | [Run 50891644008](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50891644008); SHA-256 ISO: `5787fd7ac3429822e298cb67253c12b3b4488aef58a7c6b0e578ea87a9627539` | Aprovado |
| Conteúdo da ISO | Debian 13, KDE, Discover/PackageKit, Welcome Center, user-setup, locale, SDDM e utilitários | Inspeção do SquashFS | [Run 50891644008 — inspeção](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50891644008); [artefato de evidência](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50891644008/artifacts/17480591386) | Aprovado no commit anterior |
| Assinaturas EFI | Authenticode em `BOOTX64.EFI` e `GRUBX64.EFI` | `sbverify` | [Run 50891644008](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50891644008) | Assinaturas presentes; ISO inteira não é assinada |
| Boot BIOS/UEFI/Secure Boot | Marcador de userspace/login | QEMU/OVMF | [Run 50891644008](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50891644008) | Alcançado nos três modos; não comprova sessão gráfica |
| Sessão Plasma | Aguardar `live-config.service` e SDDM; capturar desktop e detectar `BLACKSTAR - INICIAR AQUI` | QEMU/VNC/OCR | [PR #33](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/pull/33); [run 50901401048](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50901401048) | Pendente no último registro; teste anterior usou janela de captura antes da conclusão de live-config |
| Discover | Pesquisa, instalar, atualizar e remover apps sem terminal | Sessão Plasma interativa | Screenshot e log do PackageKit/Discover | Pendente; pacote está na ISO, uso real não validado |
| pt-BR de aplicativos | Firefox ESR/LibreOffice com interface, ajuda e dicionários brasileiros | SquashFS e sessão Plasma interativa | Manifestos e checks do [PR #34](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/pull/34) | Pacotes no manifesto e verificados por Validate; confirmação no SquashFS após build e validação visual pendentes |
| Segurança do CI | Build privilegiado somente em main; checkout sem credenciais persistidas; Actions por SHA | Workflows/ruleset | [Workflow ISO](../.github/workflows/iso-base.yml); [Validate](../.github/workflows/validate.yml); [ruleset main](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/rules/30071885) | Proteções ativas; Validate não é status check obrigatório e regra de 100% de cobertura não tem relatório associado |
| Privacidade dos diagnósticos | Redação MAC/IP/IPv6/UUID/home, modo 0600, proteção de arquivo existente e symlink | Testes automatizados | [Validate 50901401094](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50901401094) | Aprovado |
| Perfis | Dry-run, Performance apply, retorno a balanced, perfil inválido e ausência de efeitos em zRAM | Testes automatizados | [Validate 50901401094](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50901401094) | Aprovado |
| Instalador | Instalar em disco virtual descartável, criar usuário e primeiro boot | VM UEFI/BIOS | [Plano Calamares](INSTALLER.md) | Pendente; Calamares não integrado |
| Sessão X11 | Avaliar compatibilidade | VM/hardware | Screenshot e checklist | Pendente |
| Rede/armazenamento | DHCP, Wi-Fi/Ethernet, detecção e montagem de discos | Hardware | Relatório | Pendente |
| GPU AMD | AMDGPU, firmware, OpenGL e Vulkan | RX 6600 física | `lspci`, `dmesg`, `glxinfo`, `vulkaninfo` | Pendente |
| Áudio/suspensão | PipeWire, dispositivos, suspender e retomar | Hardware físico | Logs e relatório | Pendente |
| Segurança instalada | APT, repositórios, firewall e serviços no sistema instalado | VM com instalação | Checklist e logs | Pendente |
| Performance | Comparar Universal e Performance | Hardware de referência | Repetições e estatísticas | Pendente |
| MR9A PRO / ThinkPad T495 | Compatibilidade física | Hardware físico | Matrizes específicas | Pendente; diagnósticos/pesquisa não certificam suporte |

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
- Licença e política de distribuição indefinidas.
- Sessão desktop e instalação sem validação adequada.

## Testes em nuvem

GitHub-hosted runners podem validar build, scripts, integridade do artefato e boot em VM. Não substituem testes de GPU, jogos, suspensão, áudio real, sessão Plasma interativa ou compatibilidade física.

Os resultados são associados ao commit e à execução indicados; um teste de boot até userspace/login não deve ser descrito como validação da sessão gráfica. O último commit com Validate/CodeQL aprovado é `29e04bc0`; a build da ISO e o teste de screenshot após a correção do QEMU estavam em andamento no run `50901401048` no último registro desta matriz.
