# Matriz de validação

## Regra

Um item só passa com evidência identificada (log, resultado de teste, screenshot, relatório ou artefato). Build concluído não significa boot validado; boot em VM não significa compatibilidade com hardware físico.

## Fases

| Área | Teste | Ambiente | Evidência | Estado |
|---|---|---|---|---|
| Validação estática pós-PR #12 | Shell, YAML, estrutura, perfis e regressões | GitHub Actions | Run [50682105669](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50682105669), commit `d419033` | Aprovado |
| Build ISO pós-PR #12 | Construção Debian Trixie, APT seguro e checksum | GitHub Actions | Run [50682105790](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50682105790), commit `d419033` | Em andamento na última consulta; atualizar após conclusão |
| Build ISO anterior | Build, fontes `trixie-security`, checksum e artefato | GitHub Actions | Run [50670099932](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50670099932), commit `72e2011` | Aprovado para aquele commit |
| Inspeção ISO | El Torito, SquashFS, Debian 13 e manifesto KDE/MR9A | GitHub Actions | Job de inspeção da run 50670099932 | Aprovado para aquele commit |
| Boot BIOS/UEFI | Alcançar marcador de userspace/login | QEMU/TCG no GitHub Actions | Job QEMU da run 50670099932 | Aprovado para aquele commit |
| Privacidade dos diagnósticos | Redação e integração dos relatórios reais; modo 0600; rejeição de symlink | GitHub Actions | `scripts/tests/test-privacy-redaction.sh` na PR de hardening | Nova cobertura de integração adicionada; aguarda CI desta correção |
| Sessão Plasma | Login e sessão Wayland interativa | VM/hardware | Screenshot, journal e checklist funcional | Pendente |
| Sessão X11 | Avaliar sessão X11 | VM/hardware | Screenshot e checklist funcional | Pendente |
| Rede | DHCP, Wi-Fi/Ethernet e conectividade | VM/hardware | Relatório | Pendente |
| Armazenamento | Detecção e montagem de discos | VM/hardware | Relatório | Pendente |
| Instalação | Instalar em disco virtual descartável | VM UEFI/BIOS | Relatório de instalação | Pendente; instalador ainda não incluído |
| GPU AMD | AMDGPU, firmware, OpenGL e Vulkan | RX 6600 física | `lspci`, `dmesg`, `glxinfo`, `vulkaninfo` | Pendente |
| Jogos | Steam/Proton e títulos de teste | RX 6600 física | Versões, logs, FPS e frametimes | Pendente |
| Áudio | PipeWire e dispositivos físicos | Hardware | Relatório | Pendente |
| Suspensão | Suspender/retomar e validar GPU/rede/áudio | Hardware físico | Logs e resultado | Pendente |
| Atualização | Atualizar pacotes e reiniciar | VM | Log e versão antes/depois | Pendente |
| Recuperação | Reverter kernel/configuração | VM | Procedimento executado | Pendente |
| Segurança instalada | APT, repositórios, firewall e serviços | VM | Checklist e logs | Pendente |
| Performance | Comparar Universal e Performance | Hardware de referência | Repetições e estatísticas | Pendente |
| MR9A PRO | Auditoria física da Machinist MR9A PRO V1.2 | Hardware físico | Relatório `blackstar-mr9a-audit` revisado | Pendente |

| Segurança do CI | Build privilegiado não executado em PR não confiável; checkout sem credenciais persistidas | Revisão de workflow e CI | Branch `fix/security-audit-remediation` | Em revisão |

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

## Testes em nuvem

GitHub-hosted runners podem validar build, scripts e parte dos testes automatizados. Não substituem testes de GPU, jogos, suspensão, áudio real ou compatibilidade física.

Os resultados associados a commits anteriores não devem ser tratados como validação automática de commits posteriores. A run 50677452760 é a referência para o build após a integração; atualize esta matriz quando ela terminar.
