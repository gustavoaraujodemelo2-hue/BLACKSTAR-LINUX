# Matriz de validação

## Regra

Um item só passa com evidência identificada (log, resultado de teste, screenshot, relatório ou artefato). Build concluído não significa boot validado; boot em VM não significa compatibilidade com hardware físico.

## Estado da última execução integrada

Commit atual da `main`: `485e86444940e66d6d82561335b2a24fcec10038`, em 21 de dezembro de 2026. Validate [50912339063](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50912339063) e CodeQL Actions/Python [50912338623](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50912338623) passaram nesse commit.

A build anterior [run 50903511331](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50903511331), no commit `d87dd46d`, concluiu a construção da ISO, a verificação do checksum interno e a inspeção do SquashFS, inclusive os pacotes de localização pt-BR. A etapa QEMU terminou com falha: em BIOS, UEFI e UEFI Secure Boot, `live-config.service` concluiu e SDDM iniciou, mas o atalho BLACKSTAR não foi detectado nas capturas. Portanto, a sessão Plasma não foi comprovada.

O PR #37 foi mesclado em `main` no commit atual. Ele melhorou a instrumentação QEMU (Virtio GPU, 4 GB, capturas PNG, OCR por captura, transcrição do monitor e artefato de evidências menor), mas não alterou a configuração do SDDM nem comprova por si só que o desktop inicia. A nova build [run 50912339231](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50912339231) ainda estava em execução na última consulta: o job permanecia no bootstrap Debian Trixie e não havia artefatos/capturas disponíveis. O resultado gráfico continua pendente.

| Área | Teste | Ambiente | Evidência | Estado |
|---|---|---|---|---|
| Validação estrutural | Bash, shfmt, ShellCheck, Prettier, manifests, guardas TLS/APT, privacidade, perfis e primeiro boot | GitHub Actions | [Validate 50912339063](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50912339063) | Aprovado no commit `485e8644` |
| CodeQL | Análise de GitHub Actions e Python | GitHub Actions / CodeQL | [CodeQL 50912338623](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50912338623) | Aprovado no commit `485e8644` |
| Build ISO e inspeção | Bootstrap, atualização APT, ISO, checksum e inspeção do SquashFS | GitHub Actions | [Run 50903511331](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50903511331) | Build e inspeção aprovados; job global falhou depois, na validação gráfica QEMU |
| Conteúdo e localização | KDE, Discover, Welcome Center, SDDM, apps comuns e pacotes pt-BR | Inspeção do SquashFS | [Run 50903511331](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50903511331) | Pacotes/configurações verificados na ISO; uso interativo e visual ainda pendentes |
| Transporte APT | `trixie-security` via HTTPS, CA bundle, validação TLS e assinaturas | Logs do build | [Run 50903511331](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50903511331) | Build passou pelas verificações APT; revisar logs completos antes de release |
| Assinaturas EFI | Authenticode em `BOOTX64.EFI` e `GRUBX64.EFI` | `sbverify` | [Run 50903511331](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50903511331) | Assinaturas presentes; ISO inteira não é assinada |
| Boot BIOS/UEFI/Secure Boot | Userspace, live-config, SDDM e sessão gráfica | QEMU/OVMF | [Run 50903511331](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50903511331) | Userspace e SDDM alcançados; marcador do desktop não detectado nos três modos |
| Instrumentação gráfica | Virtio GPU, captura PNG, OCR por captura e transcrição do monitor | PR / GitHub Actions | [PR #37](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/pull/37); [run atual 50912339231](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50912339231) | Código integrado; nova execução ainda sem resultados QEMU |
| Discover | Pesquisa, instalar, atualizar e remover apps sem terminal | Sessão Plasma interativa | Screenshot e log do PackageKit/Discover | Pendente; presença do pacote não comprova os fluxos |
| Segurança do CI | Build privilegiado somente em main; checkout sem credenciais persistidas; Actions por SHA | Workflows/ruleset | [Workflow ISO](../.github/workflows/iso-base.yml); [Validate](../.github/workflows/validate.yml); [ruleset main](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/rules/30071885) | Proteções ativas; Validate não é status check obrigatório e regra de 100% de cobertura não tem relatório associado |
| Privacidade dos diagnósticos | Redação MAC/IP/IPv6/UUID/home, modo 0600, proteção de arquivo existente e symlink | Testes automatizados | [Validate 50912339063](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50912339063) | Aprovado no commit atual |
| Perfis | Dry-run, Performance apply, retorno a balanced, perfil inválido e ausência de efeitos em zRAM | Testes automatizados | [Validate 50912339063](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50912339063) | Aprovado no commit atual |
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

Os resultados são associados ao commit e à execução indicados; um teste de boot até userspace/login não deve ser descrito como validação da sessão gráfica. Na última consulta, o commit atual `485e8644` tinha Validate e CodeQL aprovados, enquanto a build `50912339231` ainda não havia produzido ISO ou capturas. Consulte também [a auditoria geral de 21/12/2026](AUDIT-2026-12-21.md).
