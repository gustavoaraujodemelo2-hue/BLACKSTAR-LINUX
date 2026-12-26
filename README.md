# BRASIL Linux

Distribuição Linux comunitária em desenvolvimento, com foco em desempenho mensurável, segurança, compatibilidade e manutenção sustentável.

> **Estado:** protótipo experimental. Ainda não é uma ISO de produção.
> **Base:** Debian 13 (Trixie), amd64. A atualização Stable mais recente é Debian 13.8 (21/11/2026); o build acompanha as suites Trixie para continuar recebendo correções, sem fixar o número da atualização pontual. A ISO #24 foi instalada e considerada funcional pelo usuário em seu computador; novas compilações ainda precisam repetir a validação.

## Objetivos
- Construir uma ISO live x86-64 baseada inicialmente em Debian 13.
- Manter uma única base e oferecer perfis Universal e Performance.
- Integrar KDE Plasma com SDDM, Wayland e X11.
- Automatizar builds, testes e publicação pelo GitHub Actions.
- Documentar otimizações com baseline, resultados e procedimento de reversão.
- Manter atualizações seguras e rastreáveis.

## Estado real
- [x] ISO #24 aprovada no workflow [50822773262](https://github.com/gustavoaraujodemelo2-hue/BRASIL-LINUX/actions/runs/50822773262); o usuário confirmou instalação e funcionamento normal em hardware físico.
- [x] Em 24/12/2026, o usuário confirmou inicialização física da ISO no Lenovo ThinkPad T495 e em um computador Machinist. Os relatos ainda não estão associados a commit, artefato e SHA-256 específicos; não equivalem a uma certificação completa de compatibilidade.
- [x] APT do Debian Trixie, incluindo `trixie-security`, executado com HTTPS, validação TLS e verificação de assinaturas.
- [x] Na validação histórica da ISO #24: SHA-256, estrutura El Torito, SquashFS Debian 13 e manifesto de pacotes KDE/firmware verificados. Para novas ISOs, os testes funcionais além do boot serão executados no computador físico.
- [x] Boot BIOS, UEFI e Secure Boot testados na validação da ISO #24; isso não substitui novos testes físicos para cada ISO.
- [x] Conteúdo do repositório restaurado à árvore da ISO #24 na integração [PR #43](https://github.com/gustavoaraujodemelo2-hue/BRASIL-LINUX/pull/43).
- [x] Auditoria geral de hardware e auditoria MR9A incluídas na ISO live.
- [ ] Revalidar a sessão gráfica e os periféricos em cada nova ISO candidata; a validação física da #24 não transfere automaticamente para builds futuras.
- [x] Instalação experimental pelo Calamares concluída no ThinkPad T495 com a ISO #216, com primeiro boot do sistema instalado e funcionamento básico de APT e sincronização de horário informados pelo usuário; recuperação e ampla compatibilidade do instalador continuam pendentes.
- [x] Execução #240 gerou uma candidata Calamares no commit `53806b86`; SHA-256 `7445ccfcc9dfe921d21a2137da7068afa0cd30eb485b4e25b8c96418d48aec70`. O usuário confirmou que essa candidata iniciou normalmente no ThinkPad T495 e no computador Machinist. A conferência local do hash, o modo de firmware e a instalação desta geração ainda não foram confirmados.
- [ ] Drivers, suspensão/retomada e jogos validados de forma abrangente em hardware físico.
- [ ] Primeira release estável, após cumprir os portões da [política de estabilidade](docs/STABILITY-POLICY.md).

Criar um workflow ou arquivo não equivale a concluir a validação funcional. O T495 já tem validação física parcial reportada, mas a matriz de componentes ainda está incompleta; nenhum perfil específico nem processamento Dolby está certificado. Consulte [ROADMAP.md](ROADMAP.md), [docs/VALIDATION-MATRIX.md](docs/VALIDATION-MATRIX.md), [docs/RELEASE-STABILIZATION.md](docs/RELEASE-STABILIZATION.md) e os planos específicos do T495.

## Arquitetura
A arquitetura provisória e os critérios de decisão estão em [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) e [docs/decisions/0003-provisional-base-and-architecture.md](docs/decisions/0003-provisional-base-and-architecture.md).

## Perfis
- **Universal:** configuração genérica amd64, compatibilidade ampla e defaults conservadores.
- **Performance:** conjunto opcional de ajustes testados, reversíveis e documentados. Não é uma segunda distribuição independente.

## Hardware de referência
Intel Xeon E5-2640 v4, AMD Radeon RX 6600 8 GB e 16 GB DDR4. Esse hardware orienta benchmarks, mas não limita a compatibilidade da edição Universal.

## Estabilidade e releases
- [Política de estabilidade, atualizações e releases](docs/STABILITY-POLICY.md)
- [Plano de estabilização e prontidão para release](docs/RELEASE-STABILIZATION.md)

## Documentação
- [Comparação de bases](docs/BASE-COMPARISON.md)
- [Checklists mestres](docs/CHECKLISTS.md)
- [Matriz de validação](docs/VALIDATION-MATRIX.md)
- [Relatar bugs e revisar relatórios de diagnóstico](docs/BUG-REPORTING.md)
- [Construção da ISO](docs/BUILDING-ISO.md)
- [Construção (detalhes e critérios)](docs/BUILDING.md)
- [Construção e assinatura do kernel vanilla 6.18 LTS](docs/VANILLA-KERNEL-BUILD.md)
- [Segurança](docs/SECURITY.md)
- [Auditoria de copyright e licenciamento](docs/COPYRIGHT-AND-LICENSE-AUDIT.md)
- [Otimização](docs/OPTIMIZATION.md)
- [Compatibilidade Lenovo ThinkPad T495](docs/THINKPAD-T495-COMPATIBILITY.md)
- [Áudio Dolby DAX3 do ThinkPad T495](docs/THINKPAD-T495-DOLBY-AUDIO.md)
- [Machinist MR9A PRO V1.2](docs/MR9A-PRO.md)
- [Roadmap](ROADMAP.md)

## Licença

O código e os materiais originais do BRASIL Linux controlados pelo projeto são licenciados sob **GNU GPL-3.0-or-later**; consulte [LICENSE](LICENSE) e [LICENSE-DECISION.md](LICENSE-DECISION.md).

Essa licença não substitui as licenças próprias do Debian, kernel, pacotes, firmware, drivers, fontes, temas, imagens ou outros componentes de terceiros incluídos na ISO. A distribuição é uma coleção de componentes com licenças distintas.
