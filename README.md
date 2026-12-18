# BLACKSTAR LINUX

Distribuição Linux comunitária baseada em Debian, com foco em desempenho mensurável, segurança, compatibilidade e automação.

> **Estado:** planejamento e scaffold inicial; ainda não é uma ISO de produção.
> **Repositório:** blackjack-os. **Produto proposto:** BLACKSTAR LINUX.

## Objetivos
- ISO live x86-64 baseada inicialmente em Debian 13 (Trixie).
- Perfis Universal e Performance.
- KDE Plasma e stack gráfico AMD após validação.
- Builds e testes automatizados no GitHub Actions.
- Otimizações documentadas com baseline e comparação.

## Estado
- [x] Plano mestre e estrutura documental inicial.
- [x] Configuração inicial de Debian Live Build.
- [x] Workflows de validação e build experimental.
- [ ] ISO construída e inicializada com sucesso.
- [ ] KDE, instalador e perfis validados.
- [ ] Release estável.

Consulte [ROADMAP.md](ROADMAP.md), [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) e [docs/BUILDING.md](docs/BUILDING.md).

## Perfis
- **Universal:** compatibilidade ampla amd64; sem instruções específicas da máquina.
- **Performance:** ajustes opcionais, reversíveis e medidos.

## Hardware de referência
Intel Xeon E5-2640 v4, AMD Radeon RX 6600 8 GB e 16 GB DDR4. Este hardware orienta testes, não limita a variante Universal.

## Licença
A licença será escolhida e documentada antes da primeira distribuição pública. Componentes de terceiros mantêm suas próprias licenças.
