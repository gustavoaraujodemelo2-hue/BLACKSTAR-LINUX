# Matriz de validação

## Regra

Um item só passa com evidência identificada (log, resultado de teste, screenshot, relatório ou artefato). Build concluído não significa boot validado; boot em VM não significa compatibilidade com hardware físico.

## Referência comprovada e comparação das ISOs

A execução [#24 / run 50822773262](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50822773262) foi aprovada no commit `60cda1687886213794a3be08c144a40ca43e5891`. O teste automatizado daquela versão comprovou a cadeia de boot BIOS/UEFI/Secure Boot até o marcador de userspace/login; ele não era um teste de estabilidade contínua do Plasma. **Além disso, o usuário instalou a ISO do run #24 em seu PC e relatou que o desktop funcionou normalmente.** Esse é o marco físico de referência e não deve ser descartado por um erro isolado do emulador.

O run [51114545949](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51114545949), embora executado no HEAD `5b8393e54484fdf3d6ebc4c20277001ff8b34046` da PR #42, reutilizou a ISO produzida pelo run [51046321158](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51046321158), no commit `4becd7951bb0777be9ec9794b74170dd68bb586f`. Portanto, ele **não testou a ISO do run #24 nem uma ISO construída do HEAD atual da PR**. A comparação de commits mostra 32 commits entre #24 e `4becd79`.

Entre a referência #24 e os commits testados posteriormente entraram, entre outras coisas, a configuração de usuário/locale/teclado via `live-config`, o autologin do SDDM para `plasma.desktop`, o atalho de boas-vindas, `plasma-welcome`, `plasma-discover` e aplicativos/localizações pt-BR. Essas mudanças merecem teste A/B, mas a comparação de commits, sozinha, não prova qual delas causou os erros Qt/llvmpipe vistos no QEMU.

## Política atual de interpretação do QEMU

BIOS, UEFI e Secure Boot continuam sendo gates obrigatórios: a ISO deve iniciar, concluir `live-config` e iniciar o SDDM. A captura gráfica é relatada separadamente. Uma falha reconhecida de llvmpipe, `QSGRenderThread` ou Qt/QML sob QEMU é classificada como **inconclusiva**, com logs e capturas preservados; não conta como aprovação do Plasma nem como prova de defeito no hardware físico. Uma falha gráfica sem essas assinaturas continua sendo falha do diagnóstico e bloqueia a etapa. O teste físico da ISO atual continua pendente.

| Área | Teste | Ambiente | Evidência | Estado |
|---|---|---|---|---|
| Validação estrutural | Bash, shfmt, ShellCheck, Prettier, manifests, guardas TLS/APT, privacidade, perfis e primeiro boot | GitHub Actions | [Validate 50914638029](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50914638029) | Aprovado no commit c7159c5d |
| CodeQL | Análise de GitHub Actions e Python | GitHub Actions / CodeQL | [CodeQL 50914635789](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50914635789) | Aprovado no commit c7159c5d |
| Build ISO, APT e integridade | Bootstrap Trixie, repositórios de segurança, SHA-256 e SquashFS | GitHub Actions | [Run 50912339231](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50912339231) | Build e inspeção aprovados; job geral falhou depois no QEMU |
| Conteúdo e localização | KDE, Discover, Welcome Center, SDDM, apps comuns e pt-BR | Inspeção do SquashFS | [Run 50912339231](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50912339231) | Pacotes e configurações verificados; testes interativos ainda pendentes |
| Assinaturas EFI | Authenticode em BOOTX64.EFI e GRUBX64.EFI | sbverify | [Run 50912339231](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50912339231) | Assinaturas presentes; ISO inteira não é assinada |
| Boot BIOS/UEFI/Secure Boot | firmware, boot, live-config e início do SDDM | QEMU/OVMF | [Run #24](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50822773262) e [run 51114545949](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51114545949) | #24 aprovado até userspace/login; run 511145 testou outra ISO (run 510463), não a ISO #24 nem o HEAD atual. Boot/SDDM deve continuar obrigatório |
| Diagnóstico de renderização | Capturas, OCR, logs de llvmpipe/Qt/QML e estado de SDDM | QEMU/TCG | [run 51114545949](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51114545949) | Resultado gráfico não é conclusivo para o hardware; run reutilizou a ISO 51046321158; commit mais novo da PR ainda não teve ISO própria construída |
| Sessão Plasma no hardware físico | Iniciar sessão, abrir menu, Dolphin, navegador e Configurações | PC físico | Relato do usuário para ISO #24; teste da ISO atual ainda pendente | ISO #24 funcionou normalmente no PC do usuário; não extrapolar esse resultado para imagens posteriores |
| Discover | Pesquisa, instalar, atualizar e remover apps sem terminal | Sessão Plasma estável | Screenshot e log PackageKit/Discover | Pendente; presença do pacote não comprova os fluxos |
| Segurança do CI | Build privilegiado somente em main; checkout sem credenciais persistidas; Actions por SHA | Workflows/ruleset | [Workflow ISO](../.github/workflows/iso-base.yml); [Validate](../.github/workflows/validate.yml); [ruleset main](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/rules/30071885) | Proteções ativas; Validate não é status check obrigatório e cobertura 100% não tem relatório |
| Privacidade dos diagnósticos | Redação MAC/IP/IPv6/UUID/home, modo 0600, proteção de arquivo existente e symlink | Testes automatizados | [Validate 50914638029](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50914638029) | Aprovado no commit atual |
| Perfis | Dry-run, Performance apply, retorno a balanced, perfil inválido e ausência de efeitos em zRAM | Testes automatizados | [Validate 50914638029](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50914638029) | Aprovado no commit atual |
| Instalador | Instalar em disco virtual descartável, criar usuário e primeiro boot | VM UEFI/BIOS | [Plano Calamares](INSTALLER.md) | Pendente; Calamares não integrado |
| Sessão X11 | Avaliar compatibilidade | VM/hardware | Screenshot e checklist | Pendente |
| Rede/armazenamento | DHCP, Wi-Fi/Ethernet, detecção e montagem de discos | Hardware | Relatório | Pendente |
| GPU AMD | AMDGPU, firmware, OpenGL e Vulkan | RX 6600 física | lspci, dmesg, glxinfo, vulkaninfo | Pendente |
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

Os resultados são associados ao commit e à execução indicados. Neste teste, o desktop apareceu, mas o processo de shell falhou; isso não equivale a uma sessão utilizável. Consulte também [a auditoria geral de 21/12/2026](AUDIT-2026-12-21.md).
