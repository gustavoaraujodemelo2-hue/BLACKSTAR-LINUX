# Matriz de validação

## Regra

Um item só passa com evidência identificada (log, resultado de teste, screenshot, relatório ou artefato). Build concluído não significa boot validado; boot em VM não significa compatibilidade com hardware físico.

## Estado da última execução integrada

Commit validado: `60bdbe91843108ada2de733cc6114e363caf4d52` na branch `main`, em 21 de dezembro de 2026.

| Área | Teste | Ambiente | Evidência | Estado |
|---|---|---|---|---|
| Validação estrutural | Sintaxe/formatos, estrutura, manifests, guardas de TLS/APT e testes dos diagnósticos | GitHub Actions | [Run 50699881322](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50699881322) | Aprovado |
| CodeQL | Análise de GitHub Actions e Python | GitHub Actions / CodeQL | [Run 50699880736](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50699880736) | Aprovado |
| Build ISO | Bootstrap Debian Trixie, atualização APT e build live | GitHub Actions | [Run 50699881606 — job build](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50699881606) | Aprovado |
| Transporte APT | `trixie-security` via CloudFront HTTPS, CA bundle disponível nas fases internas, validação TLS e assinaturas | Logs do build Debian Trixie | [Run 50699881606](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50699881606) | Aprovado |
| Integridade do artefato | SHA-256 interno conferido após baixar o artefato; El Torito e SquashFS 4.0 reconhecidos | GitHub Actions | [Run 50699881606 — inspeção](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50699881606); SHA-256 ISO: `220dda718be48e2e428830ecd03344a1bde5b2222dbd8a8e15bcdf220b9dd695` | Aprovado |
| Conteúdo da ISO | Debian 13, pacotes KDE/firmware requeridos, `blackstar-test`, auditoria MR9A e auditoria geral de hardware | Inspeção do SquashFS | [Run 50699881606 — inspeção](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50699881606) | Aprovado |
| Boot BIOS | Marcador Debian userspace/login alcançado | QEMU/TCG no GitHub Actions | [Run 50699881606 — QEMU](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50699881606) | Aprovado em VM |
| Boot UEFI | Marcador Debian userspace/login alcançado | QEMU/OVMF no GitHub Actions | [Run 50699881606 — QEMU](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50699881606) | Aprovado em VM |
| Privacidade dos diagnósticos | Redação MAC/IP/IPv6/UUID/home, modo 0600, proteção de arquivos existentes e rejeição de symlink | Testes automatizados no workflow Validate | [Run 50699881322](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50699881322) | Aprovado |
| Segurança do CI | Build privilegiado restrito à `main`; checkout sem credenciais persistidas; Actions fixadas por SHA completo | Revisão de workflows e regraset do repositório | [Workflow ISO](../.github/workflows/iso-base.yml); [workflow Validate](../.github/workflows/validate.yml); [ruleset main](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/rules/30071885) | Configuração verificada |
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

Os resultados são associados ao commit e à execução indicados; um teste de boot até userspace/login não deve ser descrito como validação da sessão gráfica. A matriz registra o resultado mais recente da `main` no commit `60bdbe9`; atualize-a a cada nova build ou alteração que modifique o escopo dos testes.
