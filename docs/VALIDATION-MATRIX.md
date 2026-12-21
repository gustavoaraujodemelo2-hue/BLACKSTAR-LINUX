# Matriz de validação

## Regra

Um item só passa com evidência identificada (log, resultado de teste, screenshot, relatório ou artefato). Build concluído não significa boot validado; boot em VM não significa compatibilidade com hardware físico.

## Estado da última execução integrada

Commit atual da `main` com CI pós-merge concluído: `ddb7f80e9bfcf61a62cf79d3af1fb736788193c5`, em 21 de dezembro de 2026. Validate e CodeQL passaram nesse commit.

A última ISO gerada e testada em BIOS/UEFI/Secure Boot continua associada ao commit `60cda1687886213794a3be08c144a40ca43e5891` ([build 50822773262](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50822773262)). A PR #27 integrou o comando de perfis ao conteúdo da ISO e ao mecanismo de inspeção. A nova build pós-merge está em andamento em [run 50882673320](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50882673320); ainda não há resultado de boot ou artefato validado para `ddb7f80e`.

| Área | Teste | Ambiente | Evidência | Estado |
|---|---|---|---|---|
| Validação estrutural | Sintaxe Bash, shfmt, ShellCheck, Prettier, manifests, guardas TLS/APT e testes de privacidade/perfil | GitHub Actions | [Run 50882673347](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50882673347) | Aprovado no commit atual `ddb7f80e` |
| CodeQL | Análise de GitHub Actions e Python | GitHub Actions / CodeQL | [Run 50882671948](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50882671948) | Aprovado no commit atual `ddb7f80e` |
| Build ISO | Bootstrap Debian Trixie, atualização APT e build live | GitHub Actions | [Run 50822773262 — build](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50822773262) | Aprovado |
| Transporte APT | `trixie-security` via CloudFront HTTPS, CA bundle nas fases internas, validação TLS e assinaturas | Logs do build Debian Trixie | [Run 50822773262](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50822773262) | Aprovado |
| Integridade do artefato | SHA-256 interno conferido após baixar o artefato; El Torito e SquashFS reconhecidos | GitHub Actions | [Run 50822773262 — inspeção](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50822773262); SHA-256 ISO: `ca670fb57512bd027e0b9ef9cd3b1c084abcf58c4a5d516c768e061b498a3fae` | Aprovado |
| Conteúdo da ISO | Debian 13, pacotes KDE/firmware, `blackstar-test`, auditoria MR9A e auditoria geral de hardware | Inspeção do SquashFS | [Run 50822773262 — inspeção](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50822773262) | Aprovado |
| Assinaturas EFI | Presença de assinaturas Authenticode em `BOOTX64.EFI` e `GRUBX64.EFI` | `sbverify` sobre imagem EFI extraída | [Evidências da execução 50822773262](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50822773262/artifacts/17449043286) | Aprovado; presença de assinatura, não assinatura da ISO |
| Boot BIOS | Marcador Debian userspace/login alcançado | QEMU/TCG no GitHub Actions | [Run 50822773262 — QEMU](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50822773262) | Aprovado em VM |
| Boot UEFI | Marcador Debian userspace/login alcançado | QEMU/OVMF no GitHub Actions | [Run 50822773262 — QEMU](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50822773262) | Aprovado em VM |
| Boot UEFI Secure Boot | Marcador Debian userspace/login alcançado com OVMF Microsoft-key Secure Boot, Q35/SMM e pflash protegido | QEMU/OVMF no GitHub Actions | [Run 50822773262 — QEMU](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50822773262) | Aprovado em VM; firmware físico pendente |
| Privacidade dos diagnósticos | Redação MAC/IP/IPv6/UUID/home, modo 0600, proteção de arquivos existentes e rejeição de symlink | Testes automatizados no workflow Validate | [Run 50882673347](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50882673347) | Aprovado no commit atual `ddb7f80e` |
| Segurança do CI | Build privilegiado restrito à `main`; checkout sem credenciais persistidas; Actions fixadas por SHA completo | Revisão de workflows e ruleset | [Workflow ISO](../.github/workflows/iso-base.yml); [workflow Validate](../.github/workflows/validate.yml); [ruleset main](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/rules/30071885) | Aprovação humana permanece em 0 por decisão operacional; Validate ainda não é status obrigatório no ruleset; a regra de 100% de cobertura não tem relatório de cobertura associado |
| ShellCheck | Análise estática dos scripts Bash com `--severity=error` | GitHub Actions | [Validate pós-merge — run 50882673347](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50882673347) | Aprovado no commit atual `ddb7f80e` |
| Perfis | Dry-run, Performance apply, retorno a balanced, perfil inválido e ausência de efeitos em serviços ZRAM | Testes automatizados | [Validate pós-merge — run 50882673347](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50882673347) | Aprovado no commit atual `ddb7f80e` |
| Sessão Plasma | Login em sessão Wayland interativa e funcionamento do desktop | VM/hardware | Screenshot, journal e checklist funcional | Pendente |
| Sessão X11 | Avaliar sessão X11 | VM/hardware | Screenshot e checklist funcional | Pendente |
| Rede | DHCP, Wi-Fi/Ethernet e conectividade em hardware real | Hardware | Relatório | Pendente |
| Armazenamento | Detecção e montagem de discos no hardware alvo | Hardware | Relatório | Pendente |
| Instalação | Instalar em disco virtual descartável | VM UEFI/BIOS | Relatório de instalação | Pendente; instalador ainda não incluído |
| GPU AMD | AMDGPU, firmware, OpenGL e Vulkan | RX 6600 física | `lspci`, `dmesg`, `glxinfo`, `vulkaninfo` | Pendente |
| Jogos | Steam/Proton e títulos de teste | RX 6600 física | Versões, logs, FPS e frametimes | Pendente |
| Áudio | PipeWire e dispositivos físicos | Hardware | Relatório | Pendente |
| Suspensão | Suspender/retomar e validar GPU/rede/áudio | Hardware físico | Logs e resultado | Pendente |
| Atualização | Atualizar pacotes e reiniciar | VM | Log e versão antes/depois | Pendente |
| Recuperação | Reverter kernel/configuração | VM | Procedimento executado | Pendente |
| Segurança instalada | APT, repositórios, firewall e serviços no sistema instalado | VM | Checklist e logs | Pendente |
| Performance | Comparar Universal e Performance | Hardware de referência | Repetições e estatísticas | Pendente |
| MR9A PRO | Auditoria funcional da Machinist MR9A PRO V1.2 | Hardware físico | Relatório `blackstar-mr9a-audit` revisado | Pendente |
| ThinkPad T495 | Compatibilidade física e validação de áudio | ThinkPad T495 físico | Matriz T495 e testes funcionais | Pendente; pesquisa/diagnóstico apenas |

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

Os resultados são associados ao commit e à execução indicados; um teste de boot até userspace/login não deve ser descrito como validação da sessão gráfica. A matriz distingue o commit atual validado por CI (`ddb7f80e`) do commit que gerou a última ISO concluída e testada (`60cda168`). A nova build do commit atual ainda está em andamento.
