# BLACKSTAR LINUX

Distribuição Linux comunitária em desenvolvimento, com foco em desempenho mensurável, segurança, compatibilidade e manutenção sustentável.

> **Estado:** protótipo experimental. Ainda não é uma ISO de produção.
> **Base provisória:** Debian 13 (Trixie), amd64; o manifesto KDE está integrado, mas a sessão gráfica ainda não foi validada.

## Objetivos
- Construir uma ISO live x86-64 baseada inicialmente em Debian 13.
- Manter uma única base e oferecer perfis Universal e Performance.
- Integrar KDE Plasma com SDDM, Wayland e X11.
- Automatizar builds, testes e publicação pelo GitHub Actions.
- Documentar otimizações com baseline, resultados e procedimento de reversão.
- Manter atualizações seguras e rastreáveis.

## Estado real
- [x] Build da ISO-base experimental concluído em commits anteriores; o build pós-merge atual está em validação.
- [x] SHA-256, estrutura El Torito e SquashFS verificados.
- [x] Boot BIOS e UEFI alcançaram userspace/login no QEMU.
- [x] Verificadores de formatação Shell e YAML integrados ao CI.
- [x] Auditoria geral de hardware e auditoria MR9A incluídas na ISO live.
- [x] Manifesto de pacotes KDE integrado ao build; validação do SquashFS e da sessão Plasma ainda pendente.
- [ ] Sessão gráfica Wayland/X11 validada em VM e hardware.
- [ ] Instalador, drivers e jogos validados em hardware físico.
- [ ] Primeira release estável.

Criar um workflow ou arquivo não equivale a concluir a validação funcional. O trabalho ThinkPad T495 é pesquisa/diagnóstico apenas; nenhum suporte físico nem processamento Dolby está certificado. Consulte [ROADMAP.md](ROADMAP.md), [docs/VALIDATION-MATRIX.md](docs/VALIDATION-MATRIX.md) e os planos específicos do T495.

## Arquitetura
A arquitetura provisória e os critérios de decisão estão em [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) e [docs/decisions/0003-provisional-base-and-architecture.md](docs/decisions/0003-provisional-base-and-architecture.md).

## Perfis
- **Universal:** configuração genérica amd64, compatibilidade ampla e defaults conservadores.
- **Performance:** conjunto opcional de ajustes testados, reversíveis e documentados. Não é uma segunda distribuição independente.

## Hardware de referência
Intel Xeon E5-2640 v4, AMD Radeon RX 6600 8 GB e 16 GB DDR4. Esse hardware orienta benchmarks, mas não limita a compatibilidade da edição Universal.

## Documentação
- [Comparação de bases](docs/BASE-COMPARISON.md)
- [Checklists mestres](docs/CHECKLISTS.md)
- [Matriz de validação](docs/VALIDATION-MATRIX.md)
- [Construção da ISO](docs/BUILDING-ISO.md)
- [Construção (detalhes e critérios)](docs/BUILDING.md)
- [Segurança](docs/SECURITY.md)
- [Auditoria de copyright e licenciamento](docs/COPYRIGHT-AND-LICENSE-AUDIT.md)
- [Otimização](docs/OPTIMIZATION.md)
- [Compatibilidade Lenovo ThinkPad T495](docs/THINKPAD-T495-COMPATIBILITY.md)
- [Áudio Dolby DAX3 do ThinkPad T495](docs/THINKPAD-T495-DOLBY-AUDIO.md)
- [Machinist MR9A PRO V1.2](docs/MR9A-PRO.md)
- [Roadmap](ROADMAP.md)

## Licença

O código e os materiais originais do BLACKSTAR-LINUX controlados pelo projeto são licenciados sob **GNU GPL-3.0-or-later**; consulte [LICENSE](LICENSE) e [LICENSE-DECISION.md](LICENSE-DECISION.md).

Essa licença não substitui as licenças próprias do Debian, kernel, pacotes, firmware, drivers, fontes, temas, imagens ou outros componentes de terceiros incluídos na ISO. A distribuição é uma coleção de componentes com licenças distintas.
