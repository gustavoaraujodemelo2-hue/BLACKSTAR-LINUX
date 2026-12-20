# Matriz de validação

## Regra

Um item só passa com evidência anexada ou identificada (log, resultado de teste, screenshot, relatório ou artefato). Build concluído não significa boot validado; boot em VM não significa compatibilidade com hardware físico.

## Fases

| Área | Teste | Ambiente | Evidência exigida | Estado |
|---|---|---|---|---|
| Build | Construir ISO e gerar SHA-256 | GitHub Actions | Log, artefato e checksum | Pendente |
| Integridade | Recalcular checksum após download | GitHub Actions | Saída sha256sum --check | Pendente até o novo workflow passar |
| Inspeção ISO | El Torito, SquashFS e os-release | GitHub Actions | Relatórios xorriso/unsquashfs | Pendente até o novo workflow passar |
| Boot BIOS/UEFI | Inicializar live ISO e alcançar marcador serial de userspace/login | QEMU/TCG no GitHub Actions | Logs seriais BIOS e UEFI | Pendente até o novo workflow passar |
| Boot UEFI | Iniciar live ISO | VM UEFI | Log e resultado visual | Aprovado na ISO-base sem KDE; rebuild KDE pendente |
| Pacotes KDE | Verificar task-kde-desktop, SDDM e Plasma no dpkg status do SquashFS | GitHub Actions | Log do verificador de manifesto | Pendente |
| Sessão Plasma | Abrir e usar sessão Wayland | VM e hardware | Screenshot, journal e checklist funcional | Pendente |
| Sessão X11 | Avaliar sessão X11 | VM e hardware | Screenshot e checklist funcional | Pendente |
| Boot BIOS | Iniciar live ISO | VM BIOS, se suportado | Log e resultado visual | Pendente |
| Rede/armazenamento — gate estático | Pacotes dpkg, binários, units systemd e fstab no rootfs SquashFS | Build GitHub Actions | Log do `check-live-system.py` e self-test positivo/negativo | Pendente até execução do workflow |\n| Rede | DHCP e conectividade | VM e hardware | Relatório | Pendente |
| Armazenamento | Detectar discos e montar filesystem | VM | Relatório | Pendente |
| Instalação | Instalar em disco virtual descartável | VM UEFI/BIOS | Relatório de instalação | Pendente |
| GPU AMD | AMDGPU e aceleração | RX 6600 física | lspci, dmesg, glxinfo, vulkaninfo | Pendente |
| Jogos | Steam/Proton e títulos de teste | RX 6600 física | Versões, logs, FPS e frametimes | Pendente |
| Áudio | PipeWire e dispositivos | VM/hardware | Relatório | Pendente |
| Suspensão | Suspender/retomar e validar GPU/rede/áudio | Hardware físico | Logs e resultado | Pendente |
| Atualização | Atualizar pacotes e reiniciar | VM | Log e versão antes/depois | Pendente |
| Recuperação | Reverter kernel/configuração | VM | Procedimento executado | Pendente |
| Segurança | APT, repositórios, firewall e serviços | VM | Checklist e logs | Pendente |
| Performance | Comparar Universal e Performance | Hardware de referência | Repetições e estatísticas | Pendente |

## Hardware de referência

- CPU: Intel Xeon E5-2640 v4.
- GPU: AMD Radeon RX 6600 8 GB.
- RAM: 16 GB DDR4.

Registrar também placa-mãe/firmware, armazenamento, monitor, versão de BIOS/UEFI, temperatura ambiente e perfil de energia quando disponíveis.

## Portão de release

Não publicar como estável se houver:
- Falha de boot ou instalação.
- Repositório de segurança desabilitado ou quebrado.
- Pacotes sem origem/verificação.
- Falha crítica de GPU, rede ou armazenamento.
- Atualização que impeça inicialização sem recuperação documentada.
- Ausência de checksums e notas de versão.

## Testes em nuvem

GitHub-hosted runners podem validar build, scripts e parte dos testes automatizados. Não substituem testes de GPU, jogos, suspensão, áudio real ou compatibilidade física.


## Revisão de permissões do GitHub Actions — 2026-12-20

**Estado: Aprovado (revisão estática dos três workflows da branch da PR #8).**

| Workflow | Gatilhos | Permissões declaradas | Resultado |
|---|---|---|---|
| `.github/workflows/iso-base.yml` | pull_request, push em main, workflow_dispatch | `contents: read` | Aprovado |
| `.github/workflows/validate-pr.yml` | pull_request, push em main, workflow_dispatch | `contents: read` | Aprovado |
| `.github/workflows/validate.yml` | pull_request, push em main, workflow_dispatch | `contents: read` | Aprovado |

Nenhum dos três workflows declara permissões de escrita, `write-all`, acesso a secrets ou uso de `pull_request_target`. O build publica artefatos por meio do mecanismo de artifacts, sem conceder `actions: write` ou `contents: write`.

**Limite da aprovação:** esta é uma revisão estática dos arquivos versionados na branch. Não comprova as configurações de segurança/restrições do repositório nem substitui revisão futura quando novos workflows ou permissões forem adicionados. A fixação de Actions por SHA permanece como item separado e pendente.

## Revisão estática da política de autenticação APT — 2026-12-20

**Estado: Aprovado para revisão estática da configuração versionada e do gate de build.**

- `scripts/build-base-iso.sh` usa HTTPS para o mirror Debian Trixie Security, exige `LB_SECURITY=true` e `LB_APT_SECURE=true` e valida as duas opções persistidas do live-build.
- `scripts/check-apt-security.py` verifica no chroot construído e no filesystem SquashFS que `trixie-security` está ativo, que o keyring `debian-archive-keyring.gpg` existe e não está vazio, e que fontes/configurações APT não declaram `trusted=yes`, opções `allow-insecure` ou diretivas globais de repositórios não autenticados.
- `scripts/validate.sh` exercita o verificador com fixtures válidas e casos negativos: suite ausente, `Trusted: yes`, `trusted=yes` em source tradicional, diretiva global de APT insegura e keyring ausente.
- `debian-archive-keyring` foi incluído explicitamente no manifesto da imagem live.

**Limites:** a revisão estática e os testes com fixtures não provam que `apt-get update` foi executado com sucesso, que índices assinados foram baixados ou que a ISO foi construída. A checklist da seção B, “Confirmar atualização APT e validação de assinaturas”, permanece pendente até o workflow produzir logs reais sem falhas.

## Pinning imutável de GitHub Actions — 2026-12-20

**Estado: Aprovado na revisão estática das referências.**

- `actions/checkout` v7: `3d3c42e5aac5ba805825da76410c181273ba90b1`.
- `actions/upload-artifact` v7: `cf430e030ddbb5b0abf93d22962f4752f3646cd9`.
- `actions/download-artifact` v8: `9000827ccba6bdab643e8b6fd33ac0654aef8333`.
- Os três hashes foram obtidos dos refs oficiais `refs/tags/v7` / `refs/tags/v8` dos respectivos repositórios `actions/*` e os objetos retornados são commits.
- Os workflows `.github/workflows/iso-base.yml`, `.github/workflows/validate-pr.yml` e `.github/workflows/validate.yml` usam os hashes completos. O workflow de validação também rejeita futuras referências externas que não usem SHA hexadecimal de 40 caracteres; actions locais `./...` continuam permitidas.

**Limites:** a revisão confirma pinning de referências, não audita integralmente o código interno das actions nem substitui a revisão de atualizações futuras dos hashes.


## Integridade de artefatos e política de assinatura — 2026-12-20

**Estado: Aprovado para mecanismo SHA-256 existente e política documental de assinatura.**

- `scripts/build-base-iso.sh` gera `SHA256SUMS` para a ISO com SHA-256.
- `.github/workflows/iso-base.yml` verifica `sha256sum --check SHA256SUMS` antes da inspeção da ISO e dos testes de boot.
- `docs/RELEASE.md` agora define assinatura OpenPGP destacada de `SHA256SUMS` em `SHA256SUMS.asc`, validação do fingerprint por canal independente, proteção offline da chave privada, critérios de autorização e procedimento do consumidor.

**Limites e portões ainda pendentes:** nenhuma chave foi criada/publicada e nenhum artefato foi assinado nesta alteração. A primeira release assinada depende de chave aprovada, fingerprint publicado independentemente, assinatura verificável e checksum conferido após download. O estado experimental atual não equivale a uma release assinada.


## Revisão de escopo de licenças e marcas — 2026-12-20

**Estado: Aprovado para revisão documental estática; liberação para distribuição continua pendente.**

- Revisados o estado de `LICENSE-DECISION.md`, o texto de licença do `README.md`, os manifestos atuais de pacotes base/desktop e os critérios de release.
- Confirmado que o repositório não apresenta licença raiz aprovada para o código próprio. Não foi presumida licença permissiva nem domínio público.
- Documentado que pacotes Debian/KDE e demais componentes retêm licenças e avisos próprios; o inventário definitivo precisa ser extraído da ISO efetivamente construída, incluindo dependências transitivas e `/usr/share/doc/*/copyright`.
- Registrados riscos de marcas: uso nominativo de nomes de projetos/fabricantes não implica afiliação, autorização ou endosso; logotipos e identidade visual de terceiros não devem ser usados sem permissão.
- Criado `docs/LICENSING-AND-TRADEMARKS.md` com escopo, limites, obrigações e portões explícitos antes de distribuição pública. README e RELEASE apontam para essa política.

**Limites:** esta revisão não é parecer jurídico, não seleciona a licença do código próprio, não verifica disponibilidade/registro da marca BLACKSTAR LINUX e não comprova a conformidade de todos os pacotes da ISO final. Esses itens permanecem bloqueadores de distribuição pública.


## Inventário de pacotes e arquivos copyright da ISO — 2026-12-20

**Estado: mecanismo implementado; execução sobre uma ISO real ainda pendente.**

- `scripts/generate-license-inventory.py` lê o banco `var/lib/dpkg/status` extraído do SquashFS e inclui todos os pacotes com estado `install ok installed`, abrangendo dependências transitivas presentes na imagem.
- Para cada pacote, registra versão, arquitetura, pacote-fonte quando informado, presença do caminho convencional `/usr/share/doc/<pacote>/copyright`, indicação de symlink e SHA-256 do arquivo quando é um arquivo regular.
- Produz JSON, CSV e resumo textual em `build-output/license-inventory/`; o workflow de ISO anexa esse diretório ao artefato e executa o gerador no filesystem final extraído.
- `scripts/validate.sh` exercita o parser com pacotes instalados e não instalados, incluindo casos com e sem arquivo copyright.

**Limites:** ausência do caminho convencional é reportada, não tratada automaticamente como violação; presença do arquivo não prova conformidade. Licenças podem estar em layouts compartilhados, metadados upstream podem não cobrir todos os assets e o inventário não substitui revisão dos textos, firmware, fontes, temas, ícones, marcas e obrigações de redistribuição. Como ainda não há evidência de build ISO bem-sucedido nesta revisão, nenhum resultado de cobertura real foi aprovado e a liberação de distribuição permanece bloqueada.


## Notas de release e registro de limitações — 2026-12-20

**Estado: documentação publicada; validações técnicas listadas continuam pendentes.**

- Criado `docs/KNOWN-ISSUES.md` com estado experimental, limitações do auditor MR9A, limites do inventário de licenças, lacunas de validação e dados mínimos para relatos reproduzíveis.
- Atualizado `CHANGELOG.md` para separar recursos implementados de validações ainda não demonstradas.
- `README.md` e `docs/RELEASE.md` agora apontam para as limitações e para o changelog.
- A checklist de publicação de notas/limitações foi concluída somente no escopo documental.

**Limites:** esta entrega não fecha os portões de build, APT, boot gráfico, hardware físico, licenças, instalador, assinatura ou release. O documento de limitações deve ser atualizado quando evidências vinculadas a commits futuros resolverem ou alterarem qualquer item.
\n\n## Gate estático de rede e armazenamento — 2026-12-20\n\nFoi adicionado `scripts/check-live-system.py`, executado sobre uma extração do filesystem SquashFS durante o build. O gate exige pacotes `live-boot`, `live-config`, `systemd-sysv`, `network-manager`, `udev` e `util-linux`; verifica executáveis do NetworkManager, udev e util-linux; confirma units systemd para NetworkManager/udev; e rejeita entradas de `/etc/fstab` que fixem discos removíveis por nomes instáveis `/dev/sdX`. O `scripts/validate.sh` inclui self-test sintético com cenário válido e falhas negativas.\n\n**Estado:** implementação integrada ao build e à validação; aprovação do gate depende da execução do workflow no commit correspondente. Este teste não inicia serviços, não solicita DHCP, não verifica conectividade, não detecta discos físicos nem monta filesystems. Os testes funcionais em VM/hardware permanecem pendentes.\n