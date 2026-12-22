# Matriz de validação

## Regra

Um item só passa com evidência identificada (log, resultado de teste, screenshot, relatório ou artefato). Build concluído não significa boot validado; boot em VM não significa compatibilidade com hardware físico.

## Estado da última execução integrada

Commit principal de referência após PR #41: 295ec13c84fb38d6ad9c45b376148b905dd114dd. Validate e CodeQL da PR #41 passaram. A linha do GRUB foi reduzida e os defaults de live-config foram movidos para arquivo dedicado; a revalidação do boot está sendo corrigida por causa de um falso positivo do OCR.

A ISO do run [50912339231](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50912339231), construída do commit 485e86444940e66d6d82561335b2a24fcec10038, passou pelo build, checksum SHA-256, inspeção do SquashFS e verificação das assinaturas EFI. SHA-256 da ISO: 82ea137d90c7aff0d0c776ecccc2d714b6d9a72e9ab745e0e8d2a379a221519. Artefatos: [ISO 17487441569](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50912339231/artifacts/17487441569) e [evidências VM 17487669306](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50912339231/artifacts/17487669306).

As capturas de BIOS, UEFI e UEFI Secure Boot mostram que o SDDM inicia e o desktop Plasma chega a desenhar o papel de parede e o painel. Entretanto, em todos os três modos, surge o diálogo de falha do plasmashell (“fechou de forma inesperada”); os logs seriais registram segfaults em threads llvmpipe. O atalho BLACKSTAR - INICIAR AQUI não foi reconhecido pelo OCR. A sessão gráfica aparece, mas não está estável nem aprovada para uso.

A GPU Virtio usada neste teste oferece o caminho 2D; o guest depende de renderização por software. O Mesa permite controlar o paralelismo de LLVMpipe por LP_NUM_THREADS. A execução mais recente [50931859569](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50931859569) construiu a ISO e verificou SquashFS/EFI, mas o QEMU falhou em BIOS e Secure Boot com segfaults llvmpipe. UEFI chegou a exibir o atalho, mas a mesma captura também continha o diálogo de falha do plasmashell; o OCR antigo aceitou incorretamente o desktop. A correção exige três capturas consecutivas sem diálogo de crash e reprova qualquer segfault llvmpipe.

| Área | Teste | Ambiente | Evidência | Estado |
|---|---|---|---|---|
| Validação estrutural | Bash, shfmt, ShellCheck, Prettier, manifests, guardas TLS/APT, privacidade, perfis e primeiro boot | GitHub Actions | [Validate 50914638029](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50914638029) | Aprovado no commit c7159c5d |
| CodeQL | Análise de GitHub Actions e Python | GitHub Actions / CodeQL | [CodeQL 50914635789](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50914635789) | Aprovado no commit c7159c5d |
| Build ISO, APT e integridade | Bootstrap Trixie, repositórios de segurança, SHA-256 e SquashFS | GitHub Actions | [Run 50912339231](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50912339231) | Build e inspeção aprovados; job geral falhou depois no QEMU |
| Conteúdo e localização | KDE, Discover, Welcome Center, SDDM, apps comuns e pt-BR | Inspeção do SquashFS | [Run 50912339231](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50912339231) | Pacotes e configurações verificados; testes interativos ainda pendentes |
| Assinaturas EFI | Authenticode em BOOTX64.EFI e GRUBX64.EFI | sbverify | [Run 50912339231](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50912339231) | Assinaturas presentes; ISO inteira não é assinada |
| Boot BIOS/UEFI/Secure Boot | live-config, SDDM, três capturas gráficas estáveis e ausência de crash/segfault | QEMU/OVMF | [Run 50931859569](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50931859569) | ISO construída; BIOS e Secure Boot falham com llvmpipe; UEFI contém diálogo de crash e foi falso positivo no OCR anterior. Revalidar com critério corrigido |
| Diagnóstico de CPU/renderização | Repetir BIOS com AVX2 mascarado, preservar logs e screenshots | QEMU/TCG | [PR #39](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/pull/39); [run 50922911973](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50922911973) | Código integrado; nova execução em andamento, resultado pendente |
| Atalho e estabilidade do Plasma | Atalho BLACKSTAR em três capturas consecutivas, sem diálogo de crash nem segfault | Screenshot/OCR + serial | Run 50931859569; correção em PR pendente | A captura UEFI mostrava o atalho junto da janela de crash; o OCR anterior aceitou indevidamente |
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
