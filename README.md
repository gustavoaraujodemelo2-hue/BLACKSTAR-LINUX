# BLACKSTAR LINUX

Distribuição Linux comunitária em desenvolvimento, com foco em desempenho mensurável, segurança, compatibilidade e manutenção sustentável.

> **Estado:** protótipo experimental. Ainda não é uma ISO de produção.
> **Base provisória:** Debian 13 (Trixie), amd64, com KDE Plasma em integração.

## Objetivos
- Construir uma ISO live x86-64 baseada inicialmente em Debian 13.
- Manter uma única base e oferecer perfis Universal e Performance.
- Integrar KDE Plasma com SDDM, Wayland e X11.
- Automatizar builds, testes e publicação pelo GitHub Actions.
- Documentar otimizações com baseline, resultados e procedimento de reversão.
- Manter atualizações seguras e rastreáveis.

## Estado real
- [x] Build da ISO-base experimental concluído no GitHub Actions.
- [x] SHA-256, estrutura El Torito e SquashFS verificados.
- [x] Boot BIOS e UEFI alcançaram userspace/login no QEMU.
- [x] Verificadores de formatação Shell e YAML integrados ao CI.
- [ ] KDE Plasma integrado e validado na ISO (em implementação).
- [ ] Sessão gráfica Wayland/X11 validada em VM e hardware.
- [ ] Instalador, drivers e jogos validados em hardware físico.
- [ ] Primeira release estável.

Criar um workflow ou arquivo não equivale a concluir a validação funcional. Consulte [ROADMAP.md](ROADMAP.md) e [docs/VALIDATION-MATRIX.md](docs/VALIDATION-MATRIX.md).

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
- [Otimização](docs/OPTIMIZATION.md)
- [Roadmap](ROADMAP.md)

## Limitações e problemas conhecidos
Consulte [KNOWN-ISSUES.md](docs/KNOWN-ISSUES.md) antes de testar ou redistribuir o protótipo. O [CHANGELOG.md](CHANGELOG.md) resume as mudanças e pendências desta versão de desenvolvimento.

## Licença e marcas
A licença do código próprio ainda não foi escolhida. Componentes Debian e demais terceiros mantêm suas próprias licenças e avisos. A revisão de escopo, as lacunas e os portões de distribuição estão em [LICENSING-AND-TRADEMARKS.md](docs/LICENSING-AND-TRADEMARKS.md). BLACKSTAR LINUX é um projeto independente; referências a marcas de terceiros não implicam endosso ou afiliação.
