# Matriz de validação

## Regra de interpretação

O build da ISO, o boot em máquina virtual e o teste em computador físico são evidências diferentes. Um não substitui o outro.

A partir desta política:
- **Automático para o repositório:** Validate repository e CodeQL.
- **Automático para a ISO:** smoke test de inicialização no QEMU, em BIOS, UEFI e UEFI Secure Boot, exigindo marcador explícito da sessão Plasma e conteúdo VGA no quadro inteiro e na região central.
- **Build e segurança:** o workflow precisa concluir o build, atualizar APT com TLS e assinaturas válidas, manter `trixie-security`, gerar checksum e proveniência.
- **Manual no computador físico:** todas as demais validações da ISO, incluindo hash após download, conteúdo/pacotes, desktop, rede, áudio, GPU, periféricos, suspensão e comportamento geral.

O teste automatizado confirma somente que a sessão Plasma foi iniciada e que há conteúdo gráfico visível na VM; não verifica a interação completa com aplicações, hardware físico ou estabilidade prolongada. Os testes manuais devem ser registrados antes de considerar uma ISO candidata aprovada.

## Referência histórica: ISO #24

A ISO #24 foi construída a partir do commit `60cda1687886213794a3be08c144a40ca43e5891`. A execução [50822773262](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50822773262) foi concluída com sucesso; o usuário também informou que instalou essa ISO e tudo funcionou normalmente em seu computador.

A restauração integrada em `main` pelo [PR #43](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/pull/43) recuperou exatamente a árvore de arquivos da referência #24. Isso não significa que uma nova compilação já tenha sido novamente testada fisicamente.

## Matriz atual de validação

| Área | Como será verificada | Evidência exigida | Estado |
|---|---|---|---|
| Validate repository | GitHub Actions em PR | Log do workflow | Automático |
| CodeQL | GitHub CodeQL (Actions/Python) | Resultado CodeQL | Automático |
| Build ISO | GitHub Actions, Debian Trixie | Log e artefato da execução | Automático |
| Candidata Calamares #240 | Build na main, perfil calamares, sem instrumentação QEMU | Run #51682691831; ISO SHA-256 registrado abaixo; relato de boot físico em dois computadores | Build aprovado; boot físico reportado no T495 e Machinist; hash local, modo de firmware e instalação desta geração pendentes |
| APT e segurança | Atualização APT, TLS, assinaturas e `trixie-security` durante o build | Logs e fontes APT registradas | Portão obrigatório do build |
| Proveniência | Manifesto de pacotes, versões de ferramentas, fontes APT, commit e ID da execução | Artefatos `provenance/` | Gerado no build |
| SHA-256 | Calcular no computador após download e comparar com `SHA256SUMS` | Hash calculado localmente | Manual |
| Boot BIOS/Legacy | QEMU no CI e depois hardware físico se houver suporte | Log QEMU e resultado físico | Automático em VM; físico pendente |
| Boot UEFI | QEMU no CI e computador físico | Log QEMU e resultado físico | Automático em VM; físico pendente |
| Boot UEFI Secure Boot | QEMU/OVMF com chaves provisionadas e computador físico quando aplicável | Log QEMU e resultado físico | Automático em VM; físico pendente |
| Boot físico da ISO live | Lenovo ThinkPad T495 e computador Machinist | Confirmação do usuário em 24/12/2026, identificando a mídia como candidata #240 (run #51682691831); SHA-256 local e modo de firmware não informados | Boot da candidata #240 reportado nos dois computadores; modo BIOS/UEFI/Secure Boot não especificado |
| Estrutura e conteúdo da ISO | Verificar no computador do usuário | Inspeção e checklist da ISO | Manual |
| Pacotes KDE, SDDM e firmware | Verificar no ambiente live físico | Inventário/relatório | Manual |
| Sessão Plasma | Abrir e usar a sessão live | Resultado, fotos/logs se necessário | Manual |
| X11 | Avaliar no hardware quando necessário | Resultado funcional | Manual |
| Rede | Testar Ethernet e Wi-Fi | Relatório físico | Manual |
| Armazenamento e USB | Detectar e acessar dispositivos | Relatório físico | Manual |
| GPU AMD | Validar driver, firmware, OpenGL e Vulkan | `lspci`, `dmesg`, `glxinfo`, `vulkaninfo` | Manual |
| Áudio | Saída, microfone e dispositivos | Relatório físico | Manual |
| Suspensão/retomada | Suspender e retomar | Resultado e logs | Manual |
| Reinicialização/desligamento | Operação normal da sessão live | Resultado físico | Manual |
| Instalação Calamares (perfil experimental) | Usuário confirmou instalação; captura posterior mostra Debian 13 Trixie iniciado no ThinkPad T495, com KDE Plasma 6.3.6/Wayland | Relato do usuário e captura de tela de 23/12/2026 | Instalação e primeiro boot em hardware real confirmados pelo usuário | 
| APT no sistema instalado | Usuário informou funcionamento normal após instalação | Confirmação manual do usuário em 23/12/2026; sem logs/saída do comando anexados | Funcionamento básico informado como aprovado; inspeção de fontes Deb822/duplicidade ainda pendente |
| Sincronização automática de data/hora | Usuário informou que o relógio sincroniza automaticamente após instalação | Confirmação manual do usuário em 23/12/2026; sem saída de `timedatectl` anexada | Funcionamento informado como aprovado; verificação detalhada de status/servidor NTP ainda pendente |
| Jogos/performance | Benchmarks no hardware de referência | FPS, frametimes, temperatura e versões | Futuro/manual |
| MR9A PRO e ThinkPad T495 | Auditoria física específica | Relatórios dedicados | Pendente |

## Registro da ISO Calamares — 23/12/2026

- Workflow: [Build base ISO (experimental), execução #216](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51362310650), disparo manual (`workflow_dispatch`), branch `main`, perfil `calamares`.
- Commit da imagem: `0f44d7d1cae90d1c3e0e01f0e3d7b842a728de7c`.
- Build: concluído com sucesso; artefato [blackstar-linux-calamares-installer-prototype-amd64](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51362310650/artifacts/17675627829), ID `17675627829`.
- SHA-256 da ISO, registrado no log do build: `729a3d852e6dfc566d1313ede42a90e361b3831374fedd8418bedb96047d6648`.
- Digest SHA-256 do ZIP do artefato no GitHub (não confundir com o hash da ISO): `785424a73626d5a29d6e2c0fcb4c4964375f10d9ffd05bacf0dd42f8c319ad06`.
- Testes manuais reportados pelo usuário: geração da ISO, inicialização no computador real e instalação pelo Calamares — os três informados como bem-sucedidos.
- Captura de tela posterior, compartilhada em 23/12/2026, mostra Debian GNU/Linux 13 (Trixie) x86_64 em execução no Lenovo ThinkPad T495, kernel `6.12.12+deb13-amd64`, AMD Ryzen 7 PRO 3700U, Radeon Vega 10 integrada, KDE Plasma 6.3.6 com KWin/Wayland, locale `pt_BR.UTF-8` e interface Wi-Fi `wlp1s0` conectada. O endereço IP e o nome da conta foram deliberadamente omitidos do registro.
- A captura dá evidência visual do primeiro boot em hardware real e da sessão Plasma.
- Em 23/12/2026, o usuário confirmou que o APT funciona normalmente e que data/hora estão sincronizadas automaticamente no sistema instalado. Isso é registrado como validação manual informada pelo usuário; não foram anexadas saídas de `apt update`, `timedatectl` ou `timedatectl timesync-status`.
- A inspeção explícita das fontes Deb822/duplicidade, GRUB/Secure Boot do sistema instalado, recuperação e estabilidade prolongada continuam pendentes.
- Teste automático QEMU do mesmo run: o job terminou **reprovado** porque não encontrou o marcador textual Debian userspace/login em nenhum dos três modos. A inspeção do artefato `blackstar-linux-iso-boot-test` refinou a interpretação: as capturas finais BIOS e UEFI estão pretas; a captura UEFI Secure Boot mostra visualmente o painel inferior do KDE com lançadores e relógio, enquanto o OCR não reconheceu o marcador. O log serial desse modo confirma que o firmware habilitou Secure Boot e carregou o initrd, mas não fornece log de userspace porque a linha padrão deliberadamente não habilita console serial. Assim, o gate automatizado falhou, mas o artefato não prova que os três boots falharam; o modo UEFI Secure Boot apresenta indício visual de inicialização gráfica. O resultado físico confirmado pelo usuário permanece uma evidência independente.

## Relato adicional de inicialização física — 24/12/2026

O usuário confirmou que iniciou a ISO em dois computadores físicos: Lenovo ThinkPad T495 e um computador Machinist. Este é um registro de inicialização reportada, não uma certificação integral desses equipamentos. O relato não identifica o ID do workflow/artefato, commit, SHA-256 ou se o boot ocorreu em BIOS, UEFI ou UEFI Secure Boot. Por isso, não se deve marcar as linhas específicas de UEFI/BIOS/Secure Boot como aprovadas a partir desse relato genérico. O plano para associar testes futuros a uma candidata identificada está em [RELEASE-STABILIZATION.md](RELEASE-STABILIZATION.md).

## Candidata Calamares — execução #240 (24/12/2026)

A execução manual [#240](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51682691831) gerou com sucesso uma ISO normal do perfil `calamares`, sem instrumentação QEMU (`qemu_diagnostic=false`).

- Commit de origem: `53806b86e4ef3c1eed050026090586fe0776c15b`.
- Proveniência do artefato: perfil `calamares`, `qemu_diagnostic=false`, run ID `51682691831`.
- Artefato: [blackstar-linux-calamares-installer-prototype-amd64](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51682691831/artifacts/17808666729), ID `17808666729`.
- SHA-256 da ISO, conferido entre o `SHA256SUMS` do build e o artefato de teste: `7445ccfcc9dfe921d21a2137da7068afa0cd30eb485b4e25b8c96418d48aec70`.
- Digest SHA-256 do ZIP do artefato: `sha256:6edaacdb856cda5c300f8716531c8836ea59544039f7968c40f4daf049ad11b7`. Esse valor identifica o ZIP do GitHub Actions, não substitui o SHA-256 da ISO.
- Os jobs de build e smoke test QEMU encerraram com sucesso. O build consumiu repositórios Debian Trixie oficiais, incluindo índices/pacotes de `trixie-security` via HTTPS, e concluiu a geração da ISO e do checksum.

### Leitura correta do QEMU

O perfil normal não contém o marcador serial de prontidão do diagnóstico. Portanto, `boot-outcomes.txt` classificou BIOS, UEFI e UEFI Secure Boot como `INCONCLUSIVE_NO_READINESS_MARKER`. Isso não é uma aprovação do gate estrito de prontidão.

Ainda assim, os três screenshots finais foram inspecionados visualmente e mostram a área de trabalho KDE completa, com wallpaper e painel. Os três JSONs de visibilidade registram os mesmos resultados: `global_visible=true`, `center_visible=true`, 1.023.913/1.024.000 pixels visíveis (99,9915%) e 655.273/655.360 pixels visíveis na região central (99,9867%). O serial UEFI informa que o EFI stub carregou o initrd; no modo UEFI Secure Boot, o serial informa explicitamente `UEFI Secure Boot is enabled` e o initrd carregado. O serial BIOS não contém saída.

Interpretação: há evidência visual forte de que o desktop chegou a ser desenhado nos três modos virtuais; o resultado formal do marcador permanece inconclusivo. O sucesso do job QEMU decorre do modo observacional da ISO normal e não deve ser descrito como aprovação do gate serial instrumentado. Não inferir estabilidade prolongada, instalação em disco ou suporte físico a partir disso.

### Validação física reportada — 24/12/2026

O usuário confirmou que a ISO identificada como candidata #240 iniciou normalmente nos dois computadores físicos: Lenovo ThinkPad T495 e computador Machinist. O registro associa o teste ao run #240 conforme identificação informada pelo usuário. Ele comprova o boot live reportado, mas não informa se a inicialização foi em BIOS, UEFI ou UEFI Secure Boot e não comprova a conferência local do SHA-256.

### Itens ainda pendentes

A conferência local do SHA-256 após o download continua pendente de confirmação. A instalação Calamares desta candidata e o primeiro boot do sistema instalado também não foram testados. Não inferir funcionamento completo da sessão live, suporte a todos os modos de firmware, estabilidade prolongada ou compatibilidade integral a partir do relato de boot. Até os portões restantes, o artefato continua experimental.

## Registro da ISO padrão #217 — 23/12/2026

- Workflow: [Build base ISO (experimental), execução #217](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51385036817), acionado pelo push em `main`, perfil `none`.
- Commit-fonte: `1f3c7466b826c1aa7aff9f7c1bcfbc2c75d93c14`.
- Build da ISO: concluído com sucesso; artefato [blackstar-linux-base-amd64-experimental](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51385036817/artifacts/17685387503).
- SHA-256 da ISO, proveniente do `SHA256SUMS` gerado pelo build: `1d0fa6a9f7a105afb7e33044c2a75b2807bcb054f2992ca5a70760f5ab95d199`.
- O digest SHA-256 do arquivo ZIP do artefato é diferente do hash da ISO: `sha256:22407c81ca911c4efb3018006fd1218a256b4205aea77ec1ed696c08588db36d`.
- O teste QEMU terminou reprovado no gate de prontidão. O artefato [blackstar-linux-iso-boot-test](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51385036817/artifacts/17686757751) contém `boot-outcomes.txt` com `INCONCLUSIVE_NO_READINESS_MARKER` nos três modos.
- Inspeção das imagens finais do artefato: BIOS mostra tela preta; UEFI mostra apenas o painel inferior/lançadores e relógio sobre fundo preto; UEFI Secure Boot mostra tela preta. OCR não identificou login ou marcador de ambiente gráfico. Os logs seriais UEFI e UEFI Secure Boot confirmam que o firmware iniciou a mídia e o EFI stub carregou o initrd; o log Secure Boot também informa Secure Boot habilitado. Não há marcador confiável de userspace.
- Interpretação: o build da ISO padrão está aprovado; o smoke test QEMU não está aprovado. O resultado é inconclusivo quanto à prontidão do userspace, não prova isoladamente que todos os modos falharam. Esta execução usa o perfil `none` e não contém Calamares.
- Esta ISO #217 não foi relatada pelo usuário como testada fisicamente; os resultados manuais do ThinkPad T495 referem-se à instalação Calamares #216 e não devem ser transferidos para a ISO #217.

Este registro não declara o instalador pronto para uso geral. Continuam pendentes a investigação/refinamento do critério QEMU, a inspeção explícita das fontes APT Deb822/duplicidade, verificação detalhada do NTP por `timedatectl`, GRUB/Secure Boot pós-instalação e recuperação/cancelamento. O funcionamento básico do APT e a sincronização automática de data/hora foram confirmados manualmente pelo usuário. Não foram inferidos testes a partir de uma ISO ou execução anterior.

## Escopo do teste QEMU

O QEMU só deve aprovar quando a ISO alcançar o marcador explícito da sessão Plasma e apresentar conteúdo VGA visível: pelo menos 1% dos pixels acima do limiar no quadro inteiro e pelo menos 1% também na região central de 80% × 80%. O requisito central evita que apenas o painel inferior ou o cursor aprove uma tela sem a área de trabalho renderizada. A finalidade é detectar regressões básicas de inicialização em BIOS, UEFI e Secure Boot.

Não executar no CI inspeção do SquashFS, conferência de lista de pacotes, validação de aplicações, inspeção El Torito, verificação isolada de assinaturas EFI ou outros testes funcionais da ISO. Essas verificações ficam no procedimento físico de [TESTING.md](TESTING.md).

## Hardware físico de referência

- CPU: Intel Xeon E5-2640 v4.
- GPU: AMD Radeon RX 6600 8 GB.
- RAM: 16 GB DDR4.

Registrar também placa-mãe/firmware, armazenamento, monitor, versão de BIOS/UEFI e estado do Secure Boot.

## Portão de release

Não publicar como estável se houver:
- Falha no build, APT, TLS ou verificação de assinaturas.
- Falha de boot BIOS/UEFI/Secure Boot no escopo declarado.
- Hash local divergente do arquivo `SHA256SUMS`.
- Falha física crítica de boot, desktop, rede, armazenamento ou GPU.
- Atualização que impeça inicialização sem recuperação documentada.
- Ausência de proveniência, checksum, notas de versão ou documentação de licenças.
- Testes físicos obrigatórios ainda pendentes.

## Registro

Atualizar esta matriz para cada ISO candidata com commit, link da execução, SHA-256, hardware físico, data e resultados reais. Nunca copiar o resultado de uma ISO anterior para uma nova compilação.
