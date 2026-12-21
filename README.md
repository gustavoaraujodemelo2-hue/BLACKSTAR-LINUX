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
- [x] Build da ISO-base experimental concluído na `main` no commit `60cda16`; execução [50822773262](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50822773262) aprovada.
- [x] APT do Debian Trixie, incluindo `trixie-security`, executado com HTTPS, validação TLS e verificação de assinaturas.
- [x] SHA-256, estrutura El Torito, SquashFS Debian 13 e manifesto de pacotes KDE/firmware verificados.
- [x] Boot BIOS, UEFI e UEFI Secure Boot alcançaram userspace/login no QEMU na execução [50822773262](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50822773262).
- [x] Assinaturas Authenticode presentes nos carregadores EFI `BOOTX64.EFI` e `GRUBX64.EFI`; isso não significa que a ISO inteira esteja assinada.
- [x] SHA-256 da ISO: `ca670fb57512bd027e0b9ef9cd3b1c084abcf58c4a5d516c768e061b498a3fae`.
- [x] Validate pós-merge da `main` atual no commit `d0eac5a1ed9368d10ddd5f95a3448e4a5333378b`: [run 50880888504](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50880888504), incluindo shfmt, ShellCheck e testes de reversibilidade dos perfis.
- [x] CodeQL pós-merge (Actions e Python) no mesmo commit: [run 50880888087](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50880888087).
- [ ] A ISO ainda não foi reconstruída no commit `d0eac5a1`; o build/boot documentado continua associado ao commit `60cda16` acima.
- [x] Auditoria geral de hardware e auditoria MR9A incluídas na ISO live.
- [ ] Sessão gráfica Wayland/X11 validada em VM e hardware; o teste atual confirma o boot até userspace/login, não uma sessão Plasma interativa.
- [ ] Instalador, drivers e jogos validados em hardware físico.
- [ ] Primeira release estável.

Criar um workflow ou arquivo não equivale a concluir a validação funcional. O trabalho ThinkPad T495 é pesquisa/diagnóstico apenas; nenhum suporte físico nem processamento Dolby está certificado. Consulte [ROADMAP.md](ROADMAP.md), [docs/VALIDATION-MATRIX.md](docs/VALIDATION-MATRIX.md) e os planos específicos do T495.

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
- [Compatibilidade Lenovo ThinkPad T495](docs/THINKPAD-T495-COMPATIBILITY.md)
- [Áudio Dolby DAX3 do ThinkPad T495](docs/THINKPAD-T495-DOLBY-AUDIO.md)
- [Machinist MR9A PRO V1.2](docs/MR9A-PRO.md)
- [Roadmap](ROADMAP.md)

## Licença

O código e os materiais originais do BLACKSTAR-LINUX controlados pelo projeto são licenciados sob **GNU GPL-3.0-or-later**; consulte [LICENSE](LICENSE) e [LICENSE-DECISION.md](LICENSE-DECISION.md).

Essa licença não substitui as licenças próprias do Debian, kernel, pacotes, firmware, drivers, fontes, temas, imagens ou outros componentes de terceiros incluídos na ISO. A distribuição é uma coleção de componentes com licenças distintas.
