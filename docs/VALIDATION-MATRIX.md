# Matriz de validação

## Regra de interpretação

O build da ISO, o boot em máquina virtual e o teste em computador físico são evidências diferentes. Um não substitui o outro.

A partir desta política:
- **Automático para o repositório:** Validate repository e CodeQL.
- **Automático para a ISO:** somente smoke test de inicialização no QEMU, em BIOS, UEFI e UEFI Secure Boot, até o marcador Debian de userspace/login.
- **Build e segurança:** o workflow precisa concluir o build, atualizar APT com TLS e assinaturas válidas, manter `trixie-security`, gerar checksum e proveniência.
- **Manual no computador físico:** todas as demais validações da ISO, incluindo hash após download, conteúdo/pacotes, desktop, rede, áudio, GPU, periféricos, suspensão e comportamento geral.

O teste automatizado de boot não verifica sessão Plasma interativa. Os testes manuais devem ser registrados antes de considerar uma ISO candidata aprovada.

## Referência histórica: ISO #24

A ISO #24 foi construída a partir do commit `60cda1687886213794a3be08c144a40ca43e5891`. A execução [50822773262](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/50822773262) foi concluída com sucesso; o usuário também informou que instalou essa ISO e tudo funcionou normalmente em seu computador.

A restauração integrada em `main` pelo [PR #43](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/pull/43) recuperou exatamente a árvore de arquivos da referência #24. Isso não significa que uma nova compilação já tenha sido novamente testada fisicamente.

## Matriz atual de validação

| Área | Como será verificada | Evidência exigida | Estado |
|---|---|---|---|
| Validate repository | GitHub Actions em PR | Log do workflow | Automático |
| CodeQL | GitHub CodeQL (Actions/Python) | Resultado CodeQL | Automático |
| Build ISO | GitHub Actions, Debian Trixie | Log e artefato da execução | Automático |
| APT e segurança | Atualização APT, TLS, assinaturas e `trixie-security` durante o build | Logs e fontes APT registradas | Portão obrigatório do build |
| Proveniência | Manifesto de pacotes, versões de ferramentas, fontes APT, commit e ID da execução | Artefatos `provenance/` | Gerado no build |
| SHA-256 | Calcular no computador após download e comparar com `SHA256SUMS` | Hash calculado localmente | Manual |
| Boot BIOS/Legacy | QEMU no CI e depois hardware físico se houver suporte | Log QEMU e resultado físico | Automático em VM; físico pendente |
| Boot UEFI | QEMU no CI e computador físico | Log QEMU e resultado físico | Automático em VM; físico pendente |
| Boot UEFI Secure Boot | QEMU/OVMF com chaves provisionadas e computador físico quando aplicável | Log QEMU e resultado físico | Automático em VM; físico pendente |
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
| Instalação | Ainda não há instalador gráfico | Não aplicável nesta ISO | Não incluído |
| Jogos/performance | Benchmarks no hardware de referência | FPS, frametimes, temperatura e versões | Futuro/manual |
| MR9A PRO e ThinkPad T495 | Auditoria física específica | Relatórios dedicados | Pendente |

## Escopo do teste QEMU

O QEMU só deve aprovar quando a ISO alcançar o marcador Debian de userspace/login. A finalidade é detectar regressões básicas de inicialização em firmware BIOS, UEFI e Secure Boot.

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
