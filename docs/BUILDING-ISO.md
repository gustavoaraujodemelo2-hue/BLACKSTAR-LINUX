# ISO live experimental

## Escopo

A avaliação opt-in do instalador gráfico está documentada em [INSTALLER-PROTOTYPE.md](INSTALLER-PROTOTYPE.md). O perfil Calamares é experimental e não altera a ISO padrão.

A imagem live amd64 é baseada em Debian 13 Trixie e integra KDE Plasma pelo pacote oficial `task-kde-desktop`, com SDDM, Plasma Workspace/Desktop, KWin Wayland e Xorg. A imagem continua experimental e não inclui instalador gráfico.

O projeto acompanha a série Debian Stable Trixie, sem fixar uma atualização pontual. Em 22 de dezembro de 2026, o Debian Project lista a versão 13.8, publicada em 21 de novembro de 2026, como atualização estável mais recente. Builds posteriores continuam usando as suites oficiais `trixie`, `trixie-updates` e `trixie-security`, recebendo as atualizações publicadas nos repositórios.

## Parâmetros padrão de inicialização Live

A linha de kernel padrão é intencionalmente mínima:

```text
boot=live components
```

`boot=live` ativa o `live-boot`; `components` solicita os componentes normais do `live-config`. Não fixamos console serial, endereço UART, console de depuração antecipada ou nível de log no boot de todos os computadores. Essas opções são específicas para diagnóstico e não fazem parte do perfil desktop padrão. Sem `quiet`, as mensagens de inicialização permanecem disponíveis conforme os padrões do kernel e do systemd.

A linha é definida por `--bootappend-live` do live-build, que propaga os parâmetros às entradas de boot geradas para a mídia. A configuração padrão de GRUB/UEFI não é editada manualmente e os parâmetros do kernel instalado não são alterados por essa opção.

## Build pelo GitHub Actions

1. Abra Actions.
2. Selecione **Build base ISO (experimental)**.
3. Clique em **Run workflow** na branch `main`.
4. Escolha `none` em **Perfil experimental do instalador** para gerar a ISO normal (padrão). Escolha `calamares` somente para gerar a imagem separada de protótipo.
5. Aguarde o job de build e o teste de inicialização terminarem.
6. Baixe o artefato correspondente. A opção `none` gera `blackstar-linux-base-amd64-experimental`; a opção `calamares` gera `blackstar-linux-calamares-installer-prototype-amd64`. Ambos contêm ISO, `SHA256SUMS`, logs, configuração live-build e proveniência.

O gatilho automático por push na `main` sempre usa o perfil `none`. O protótipo Calamares nunca é incluído por acidente na ISO normal.

O CI mantém **um único smoke test funcional recorrente da ISO**: inicializar a mídia padrão em UEFI/QEMU e exigir o marcador `BLACKSTAR_QEMU_PLASMA_SESSION_READY`, emitido somente depois que o Plasma estiver ativo e registrado no D-Bus; também exige uma captura VGA não vazia. Um bootloader visível, uma tela capturada sem marcador ou um resultado inconclusivo nunca são aceitos como sucesso.

A instrumentação de prontidão é incorporada ao sistema live, mas só atua dentro de uma máquina virtual com `/dev/ttyS0`: usa `ConditionVirtualization=vm`, verifica `systemd-detect-virt --vm` e a presença do dispositivo serial. Em computadores físicos, o helper oculto encerra imediatamente sem coletar dados nem alterar a sessão. O boot padrão continua sem parâmetros serial/de depuração. BIOS e UEFI Secure Boot permanecem disponíveis como matriz adicional somente em execuções manuais de diagnóstico, quando alterações de bootloader/firmware justificarem o custo. QEMU confirma a sessão virtual, não compatibilidade com firmware ou periféricos do computador físico.

Não são mais executados automaticamente testes de conteúdo SquashFS, lista de pacotes KDE/firmware, atalhos, estrutura El Torito, assinaturas EFI isoladas, rede, sessão gráfica ou dispositivos. Faça essas verificações no seu computador usando [TESTING.md](TESTING.md) e registre os resultados em [VALIDATION-MATRIX.md](VALIDATION-MATRIX.md).

## Conferir o SHA-256 no computador

O build gera `SHA256SUMS`, mas a conferência após baixar é manual.

No Windows PowerShell, na pasta onde estão os dois arquivos:

```powershell
(Get-FileHash .\blackstar-linux-base-amd64-experimental.iso -Algorithm SHA256).Hash
Get-Content .\SHA256SUMS
```

Compare o hash calculado com a linha correspondente em `SHA256SUMS`. No Linux, use `sha256sum --check SHA256SUMS`. Não inicialize nem distribua uma ISO cujo hash seja divergente.

## Diagnóstico de rede e APT durante o build

O job de build registra a configuração DNS do runner e do chroot e testa por HTTPS o caminho do índice `trixie-security`. O arquivo principal usa `https://deb.debian.org/debian/`; o índice de segurança usa `https://cloudfront.debian.net/debian-security/`, CDN Debian via CloudFront. O APT recebe explicitamente `Acquire::https::CAInfo=/etc/ssl/certs/ca-certificates.crt` no bootstrap e nas chamadas internas do live-build.

O script executa `lb bootstrap`, prepara e confere o bundle de CAs e só então inicia `lb chroot` e `lb installer`. Em seguida, `lb binary_chroot` cria a cópia do sistema que será usada como raiz live; somente nessa cópia final o script grava `debian.sources` em Deb822, valida a identidade Debian 13 Trixie e registra a proveniência. As etapas `lb binary` e `lb source` geram então a mídia. Separar a configuração final do chroot temporário evita que fontes Deb822 e as fontes transitórias recriadas pelo live-build sejam lidas juntas durante tarefas internas do build. A validação de certificado (peer e hostname) e as assinaturas dos metadados/pacotes permanecem obrigatórias. A atualização APT usa retries, timeout explícito, IPv4 forçado e `APT::Update::Error-Mode=any`; índices incompletos reprovam o build.

O script mantém a suite `trixie-security` e o endpoint oficial de segurança na configuração do live-build. O conteúdo final da ISO não é extraído nem inspecionado automaticamente; sua conferência será feita no computador físico. As verificações APT são salvaguardas de segurança do processo de construção, não uma bateria de testes funcionais da ISO. Em caso de falha de APT/build, consulte `bootstrap-and-build.log` e `build-base.log` no artefato de diagnóstico.

Mensagens `Ign:` isoladas não identificam a causa. O diagnóstico deve considerar a mensagem final `Err:` ou `Failed to fetch`. Não desabilite verificação de assinaturas nem substitua o repositório oficial de segurança como workaround.

## Sincronização automática de data e hora

A imagem inclui o pacote oficial Debian `systemd-timesyncd`, cliente NTP integrado ao systemd. O build habilita explicitamente `systemd-timesyncd.service` na raiz final do sistema antes de gerar a ISO, executando o `systemctl` incluído no próprio snapshot com `--root=/` em modo offline. Isso evita depender de `systemctl` no ambiente Debian mínimo usado apenas para compilar a imagem. O mesmo estado habilitado é copiado pelo fluxo de instalação do protótipo Calamares.

O fuso horário não é fixado na imagem: deve ser escolhido no instalador ou nas configurações do sistema, conforme a localização do usuário. A sincronização NTP corrige o relógio do sistema pela rede e não substitui a seleção do fuso.

Depois de instalar e conectar à rede, confira:

```bash
timedatectl status
timedatectl timesync-status
```

O resultado esperado, após a primeira sincronização, é `NTP service: active` e `System clock synchronized: yes`.

## Fontes APT no formato recomendado pelo Debian 13

Depois que o live-build termina de instalar os pacotes no chroot, o script grava as fontes APT finais em `/etc/apt/sources.list.d/debian.sources`, usando o formato deb822 recomendado nas notas de lançamento do Debian 13. O arquivo separa o arquivo principal (`trixie` e `trixie-updates`) do repositório de segurança (`trixie-security`) e declara explicitamente `Signed-By: /usr/share/keyrings/debian-archive-keyring.pgp`. As entradas incluem `deb` e `deb-src`, mantendo o suporte a fontes de pacotes já habilitado no live-build.

O caminho `.pgp` é o nome canônico do chaveiro de arquivos Debian em Trixie. As notas de lançamento alertam que os caminhos `.gpg` são links de compatibilidade retroativa e serão removidos; por isso, a imagem live e o perfil Calamares usam explicitamente `debian-archive-keyring.pgp`.

Depois de `lb binary_chroot`, o script grava o arquivo no caminho `/etc/apt/sources.list.d/debian.sources` dentro da raiz copiada `$WORK/chroot/chroot`. Essa é a árvore usada para gerar a imagem live. O chroot temporário continua com as fontes transitórias que o live-build administra, sem carregar uma segunda configuração Deb822 e sem emitir avisos de índices duplicados.

O build registra `debian_version` (por exemplo, `13.8`), `ID=debian`, `VERSION_ID=13`, `VERSION_CODENAME=trixie` e a versão instalada de `base-files` em `provenance/build-environment.txt`. O script interrompe a geração se a raiz live não identificar Debian 13 Trixie; isso não fixa a atualização pontual e permite receber versões de correção posteriores dentro da série 13.

No perfil Calamares, o pacote Debian inclui o módulo `sources-final` e o helper `calamares-sources-final`. O build registra uma diversion local com `dpkg-divert` para substituir somente esse helper no protótipo; assim, ao final da instalação ele grava no alvo a mesma configuração Deb822 canônica da imagem live. O helper remove `/etc/apt/sources.list` e entradas antigas `.list`/`.sources` antes de escrever um único `/etc/apt/sources.list.d/debian.sources`. Backports não são habilitados automaticamente. Essa substituição fica restrita ao perfil Calamares.

O repositório de segurança permanece no CDN oficial Debian via CloudFront. A documentação do próprio Debian informa que esse serviço entrega o conteúdo de segurança de `security.debian.org`; a conexão continua em HTTPS e a validação de assinaturas APT permanece ativa. O manifesto base inclui explicitamente `debian-archive-keyring` para disponibilizar a chave usada por `Signed-By`.

Referências oficiais:
- [Debian 13 — notas de lançamento, configuração de fontes APT](https://www.debian.org/releases/trixie/release-notes).
- [Debian Reference — gerenciamento de pacotes e fontes APT](https://www.debian.org/doc/manuals/debian-reference/ch02).
- [Debian SourcesList — formato deb822](https://wiki.debian.org/SourcesList).
- [Debian Live Manual — parâmetros padrão e `--bootappend-live`](https://live-team.pages.debian.net/live-manual/html/live-manual.en.html).
- [Debian Trixie `live-boot(7)` — requisito `boot=live`](https://manpages.debian.org/trixie/live-boot-doc/live-boot.7.en.html).
- [Linux kernel — parâmetros de linha de comando](https://docs.kernel.org/admin-guide/kernel-parameters.html).
- [Debian Trixie — pacote `systemd-timesyncd`](https://packages.debian.org/trixie/amd64/systemd-timesyncd).
- [Debian — opções oficiais do lb config no Trixie](https://manpages.debian.org/trixie/live-build/lb_config.1.en.html).
- [Debian CloudFront — espelho HTTPS do arquivo principal e de segurança](https://cloudfront.debian.net/).

## Conteúdo e ferramentas da sessão live

A imagem inclui Debian Live, live-boot/live-config, NetworkManager, utilitários básicos, firmware AMD, Mesa/RADV e KDE Plasma com SDDM, Wayland e Xorg.

A ISO inclui `blackstar-test`, `blackstar-hw-audit` e `blackstar-mr9a-audit`, além do atalho **BLACKSTAR Hardware Test** no menu de aplicativos. Esses recursos devem ser executados e avaliados no computador físico; não são validados automaticamente pelo workflow. Os relatórios são auxiliares e devem ser revisados antes de compartilhar.

## O que ainda não está incluído ou validado

Instalador gráfico, validação física de sessão Plasma, GPU, áudio, suspensão, rede, armazenamento e perfil Performance ainda dependem de testes no hardware. A ISO permanece experimental até os critérios aplicáveis da matriz de validação serem concluídos.

## Build manual

Instale `live-build`, `debootstrap`, `xorriso` e `squashfs-tools` em Debian compatível e execute:

```bash
sudo bash scripts/build-base-iso.sh
```

Consulte [BUILDING.md](BUILDING.md), [TESTING.md](TESTING.md), [VALIDATION-MATRIX.md](VALIDATION-MATRIX.md) e [SECURITY.md](SECURITY.md).
