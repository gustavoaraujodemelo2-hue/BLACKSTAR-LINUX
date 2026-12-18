# BLACKSTAR LINUX

Distribuição Linux comunitária em desenvolvimento, com foco em desempenho mensurável, segurança, compatibilidade e manutenção sustentável.

> **Estado:** protótipo experimental. Ainda não é uma ISO de produção.
> **Base provisória:** Debian 13 (Trixie), amd64. A escolha permanece sujeita aos critérios de validação.

## Objetivos
- Construir uma ISO live x86-64 baseada inicialmente em Debian 13.
- Manter uma única base e oferecer perfis Universal e Performance.
- Integrar KDE Plasma e stack gráfica AMD após validação.
- Automatizar builds, testes e publicação pelo GitHub Actions.
- Documentar otimizações com baseline, resultados e procedimento de reversão.
- Manter atualizações seguras e rastreáveis.

## Estado real
- [x] Scaffold inicial de documentação e automação.
- [x] Configuração inicial de Debian Live Build.
- [ ] Build da ISO validado e artefato verificado (script agora valida a presença de trixie-security).
- [ ] Boot UEFI/BIOS validado em máquinas virtuais.
- [ ] Desktop KDE e instalador validados.
- [ ] Drivers, jogos e perfis testados em hardware físico.
- [ ] Primeira release estável.

Criar um workflow ou arquivo não equivale a concluir a validação. Consulte [ROADMAP.md](ROADMAP.md).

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

## Licença
A licença do projeto e a política de marcas ainda precisam ser definidas antes da primeira distribuição pública. Componentes de terceiros mantêm suas próprias licenças.
