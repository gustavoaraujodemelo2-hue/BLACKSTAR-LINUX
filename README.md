# BLACKSTAR LINUX

Distribuição Linux comunitária em desenvolvimento, com foco em desempenho mensurável, segurança, compatibilidade e manutenção sustentável.

> **Estado:** protótipo experimental. Ainda não é uma ISO de produção.
> **Base provisória:** Debian 13 (Trixie), amd64; o manifesto KDE está integrado, mas a sessão gráfica ainda não foi validada.

## Objetivos
- Construir uma ISO live x86-64 baseada inicialmente em Debian 13.
- Manter uma única base e oferecer perfis Universal e Performance.
- Integrar KDE Plasma com SDDM, Wayland e X11.
- Oferecer uma experiência familiar para quem vem do Windows, com tarefas do dia a dia pela interface gráfica e sem exigir terminal.
- Automatizar builds, testes e publicação pelo GitHub Actions.
- Documentar otimizações com baseline, resultados e procedimento de reversão.
- Manter atualizações seguras e rastreáveis.

## Estado real

- [x] KDE Plasma, SDDM, Discover/PackageKit, Welcome Center e sessão Wayland incluídos no manifesto/ISO-base.
- [x] Usuário live `blackstar`, locale `pt_BR.UTF-8`, teclado ABNT2, autologin SDDM e atalho `BLACKSTAR - INICIAR AQUI` configurados.
- [x] Validate na `main` no commit `d87dd46dc710650231be806f78feee7b719c0cba`: [run 50903511283](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50901401094), aprovado.
- [x] CodeQL Actions e Python pós-merge no mesmo commit: [run 50903510163](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50901400003), aprovado.
- [x] Build da ISO, atualização APT e inspeção do SquashFS no commit `d58cb5a862ec4d9231c193257faf8cf0c7077b84`: [run 50891644008](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50891644008). O conteúdo e as configurações foram encontrados na imagem; SHA-256 bruto da ISO: `5787fd7ac3429822e298cb67253c12b3b4488aef58a7c6b0e578ea87a9627539`.
- [x] O teste de boot anterior alcançou userspace/login em BIOS, UEFI e Secure Boot, mas **não comprovou uma sessão Plasma interativa**.
- [x] PR #33 corrigiu a sequência do teste QEMU para aguardar `live-config.service` e SDDM antes das capturas, sem relaxar a exigência de detectar o atalho BLACKSTAR.
- [ ] Nova build e teste de tela após a correção, no commit funcional `d87dd46d` (antes do commit documental `4a6cd6aa`): [run 50903511331](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50903511331), em andamento no último registro.
- [ ] Testar Discover numa sessão Plasma real (pesquisa, instalação, atualização e remoção).
- [x] Adicionar pacotes de interface/ajuda/dicionários pt-BR para Firefox ESR e LibreOffice ao manifesto; a verificação do SquashFS será feita na próxima build.
- [ ] Inspecionar visualmente Firefox e LibreOffice e testar correção ortográfica em pt-BR na sessão Plasma.
- [ ] Integrar e testar o instalador Calamares; hoje há apenas plano, sem instalação em disco.
- [ ] Validar rede, áudio, GPU, suspensão, desempenho e compatibilidade em hardware físico representativo.
- [ ] Primeira release estável.

A ISO continua **experimental**. A presença de pacotes ou configurações não comprova funcionalidade interativa. O projeto ainda não tem sessão Plasma confirmada por screenshot pós-SDDM, loja validada de ponta a ponta ou instalador de disco. Criar um workflow ou arquivo não equivale a concluir a validação funcional. O trabalho ThinkPad T495 é pesquisa/diagnóstico apenas; nenhum suporte físico nem processamento Dolby está certificado. Consulte [ROADMAP.md](ROADMAP.md), [docs/VALIDATION-MATRIX.md](docs/VALIDATION-MATRIX.md) e os planos específicos do T495.

## Arquitetura
A arquitetura provisória e os critérios de decisão estão em [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) e [docs/decisions/0003-provisional-base-and-architecture.md](docs/decisions/0003-provisional-base-and-architecture.md).

## Perfis
- **Universal:** configuração genérica amd64, compatibilidade ampla e defaults conservadores.
- **Performance:** conjunto opcional de ajustes conservadores e documentados; altera somente o modo de energia anunciado pela plataforma e deixa serviços ZRAM/swap intactos. Não é uma segunda distribuição independente.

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
- [Experiência de uso simples e familiar](docs/USER-EXPERIENCE.md)
- [Plano do instalador gráfico](docs/INSTALLER.md)
- [Compatibilidade Lenovo ThinkPad T495](docs/THINKPAD-T495-COMPATIBILITY.md)
- [Áudio Dolby DAX3 do ThinkPad T495](docs/THINKPAD-T495-DOLBY-AUDIO.md)
- [Machinist MR9A PRO V1.2](docs/MR9A-PRO.md)
- [Roadmap](ROADMAP.md)

## Licença

O código e os materiais originais do BLACKSTAR-LINUX controlados pelo projeto são licenciados sob **GNU GPL-3.0-or-later**; consulte [LICENSE](LICENSE) e [LICENSE-DECISION.md](LICENSE-DECISION.md).

Essa licença não substitui as licenças próprias do Debian, kernel, pacotes, firmware, drivers, fontes, temas, imagens ou outros componentes de terceiros incluídos na ISO. A distribuição é uma coleção de componentes com licenças distintas.
