# BLACKSTAR LINUX

Distribuição Linux comunitária em desenvolvimento, com foco em desempenho mensurável, segurança, compatibilidade e manutenção sustentável.

> **Estado:** protótipo experimental. Ainda não é uma ISO de produção.
> **Base provisória:** Debian 13 (Trixie), amd64. O desktop Plasma aparece em QEMU, mas plasmashell falha durante o teste; a sessão ainda não é estável.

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
- [x] Validate na PR #39: [run 50922710877](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50922710877), aprovado.
- [x] CodeQL Actions e Python na PR #39: [run 50922706902](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50922706902), aprovado.
- [x] Validate e CodeQL pós-merge da PR #39 passaram; a PR #41 também passou em Validate e CodeQL e foi integrada na main.
- [x] Build da ISO, atualização APT e inspeção do SquashFS no commit `d58cb5a862ec4d9231c193257faf8cf0c7077b84`: [run 50891644008](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50891644008). O conteúdo e as configurações foram encontrados na imagem; SHA-256 bruto da ISO: `5787fd7ac3429822e298cb67253c12b3b4488aef58a7c6b0e578ea87a9627539`.
- [x] O teste de boot anterior alcançou userspace/login em BIOS, UEFI e Secure Boot, mas **não comprovou uma sessão Plasma interativa**.
- [x] PR #33 corrigiu a espera por `live-config.service` e SDDM. O teste posterior [run 50903511331](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50903511331) ainda falhou na detecção do atalho nos três modos de boot.
- [x] PR #37 melhorou a instrumentação gráfica: Virtio GPU, 4 GB RAM, capturas PNG, OCR por captura e logs do monitor. A PR não foi tratada como correção comprovada do Plasma.
- [x] A captura QEMU mostra o desktop Plasma e o painel após SDDM, mas plasmashell fecha inesperadamente; BLACKSTAR - INICIAR AQUI não foi detectado.
- [x] Logs seriais de BIOS, UEFI e Secure Boot registram segfaults em threads llvmpipe; a causa exata ainda não foi isolada.
- [x] PR #39 foi mesclada; adicionou timeout QEMU de 45 minutos, logs explícitos de falha llvmpipe/plasmashell e boot diagnóstico BIOS com AVX2 mascarado.
- [x] A execução antiga [50922911973](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50922911973) foi cancelada quando a build mais nova começou.
- [x] Build da ISO, checksum, inspeção do SquashFS e assinaturas EFI no [run 50912339231](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50912339231). SHA-256: `82ea137d90c7aff0d0c776ecccc2d714b6d9a72e9ab745e0e8d2a379a221519`. A validação gráfica falhou nos três modos; veja o diagnóstico abaixo.
- [x] PR #41 reduziu a linha padrão do GRUB para `boot=live components console=tty0 console=ttyS0,115200n8`, movendo os padrões do live-config para arquivo dedicado.
- [x] Run [50931859569](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50931859569): build, checksum, SquashFS e assinaturas EFI aprovados; teste QEMU falhou em BIOS e Secure Boot por segfaults llvmpipe. O modo UEFI exibiu também o diálogo de crash do plasmashell, embora o teste antigo tivesse aceitado o atalho ainda visível (falso positivo).
- [x] A correção atual exige três capturas consecutivas do atalho, rejeita diálogo de crash do plasmashell e segfault llvmpipe, e mantém PC105 explicitamente no live-config.
- [ ] Revalidar os três modos QEMU após a correção do critério gráfico; até lá, a sessão Plasma permanece não aprovada.
- [ ] Testar Discover numa sessão Plasma estável (pesquisa, instalação, atualização e remoção).
- [x] Pacotes de interface/ajuda/dicionários pt-BR de Firefox ESR e LibreOffice encontrados na inspeção SquashFS do run 50912339231; teste visual e correção ortográfica numa sessão estável continuam pendentes.
- [ ] Inspecionar visualmente Firefox e LibreOffice e testar correção ortográfica em pt-BR na sessão Plasma.
- [ ] Integrar e testar o instalador Calamares; hoje há apenas plano, sem instalação em disco.
- [ ] Validar rede, áudio, GPU, suspensão, desempenho e compatibilidade em hardware físico representativo.
- [ ] Primeira release estável.

A ISO continua **experimental**. No run 50931859569, a ISO foi construída e inspecionada, mas a validação gráfica falhou em BIOS e Secure Boot por segfaults llvmpipe. A captura UEFI também mostra o diálogo de falha do plasmashell com o atalho ainda visível; o aceite anterior por OCR foi um falso positivo e está sendo corrigido para exigir três capturas consecutivas sem crash ou segfault. A sessão não é estável nem aprovada para uso diário. Discover não foi validado de ponta a ponta e Calamares não está integrado. O trabalho ThinkPad T495 é pesquisa/diagnóstico apenas; nenhum suporte físico nem processamento Dolby está certificado. Consulte [ROADMAP.md](ROADMAP.md), [docs/VALIDATION-MATRIX.md](docs/VALIDATION-MATRIX.md) e os planos específicos do T495.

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
- [Auditoria geral do repositório (21/12/2026)](docs/AUDIT-2026-12-21.md)

## Licença

O código e os materiais originais do BLACKSTAR-LINUX controlados pelo projeto são licenciados sob **GNU GPL-3.0-or-later**; consulte [LICENSE](LICENSE) e [LICENSE-DECISION.md](LICENSE-DECISION.md).

Essa licença não substitui as licenças próprias do Debian, kernel, pacotes, firmware, drivers, fontes, temas, imagens ou outros componentes de terceiros incluídos na ISO. A distribuição é uma coleção de componentes com licenças distintas.
