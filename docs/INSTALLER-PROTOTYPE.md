# Protótipo do instalador gráfico BLACKSTAR

## Estado

Esta é uma avaliação experimental, não um instalador aprovado para uso geral. A ISO padrão continua sem instalador e continua usando o mesmo fluxo de boot. O perfil `calamares` só é ativado manualmente no workflow **Build base ISO (experimental)**.

## Primeira geração e validação manual — 23/12/2026

A execução manual [#216](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51362310650) da branch `main` construiu com sucesso o perfil `calamares` no commit `0f44d7d1cae90d1c3e0e01f0e3d7b842a728de7c`.

- Artefato: [blackstar-linux-calamares-installer-prototype-amd64](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51362310650/artifacts/17675627829) (ID `17675627829`).
- SHA-256 da ISO: `729a3d852e6dfc566d1313ede42a90e361b3831374fedd8418bedb96047d6648`.
- Digest SHA-256 do ZIP do artefato GitHub: `785424a73626d5a29d6e2c0fcb4c4964375f10d9ffd05bacf0dd42f8c319ad06` (é o hash do arquivo compactado, não da ISO).
- O usuário confirmou três resultados manuais positivos: geração da ISO, inicialização no computador real e instalação pelo Calamares.

**Evidência adicional de hardware real:** uma captura de tela compartilhada em 23/12/2026 mostra o sistema em execução no Lenovo ThinkPad T495 com Debian GNU/Linux 13 (Trixie) x86_64, kernel `6.12.12+deb13-amd64`, AMD Ryzen 7 PRO 3700U, Radeon Vega 10 integrada, KDE Plasma 6.3.6 sob KWin/Wayland, locale `pt_BR.UTF-8` e interface Wi-Fi conectada. Nome da conta e endereço IP visíveis na captura não foram reproduzidos aqui. Em conjunto com a confirmação do usuário, isso registra o primeiro boot do sistema instalado em hardware real e a sessão Plasma funcional. O usuário confirmou também, em 23/12/2026, que o APT funciona normalmente e que data/hora são sincronizadas automaticamente no sistema instalado. Essas confirmações são relatos manuais, sem saídas de comandos anexadas. Ainda não há evidência registrada da inspeção das fontes Deb822/duplicidade, `timedatectl timesync-status`, GRUB/Secure Boot pós-instalação, recuperação ou estabilidade prolongada; os logs detalhados da instalação também não foram anexados.

O job automatizado de boot QEMU desse mesmo run terminou reprovado porque não encontrou o marcador textual Debian de userspace/login em BIOS, UEFI ou UEFI Secure Boot. A inspeção das capturas mostra tela preta nos modos BIOS e UEFI; no modo UEFI Secure Boot, aparece o painel inferior do KDE, mas o OCR não reconhece o marcador. O serial confirma Secure Boot ativo e initrd carregado, sem logs de userspace porque a linha padrão não habilita console serial. Portanto, o critério automatizado falhou, porém não prova por si só que os três boots falharam; a evidência UEFI Secure Boot é compatível com a sessão gráfica iniciada. Refinar o teste de detecção e investigar os dois modos de tela preta, preservando a configuração já confirmada pelo usuário no hardware real. A ISO ainda não deve ser anunciada como release estável.

## Nova candidata Calamares — execução #240 (24/12/2026)

A execução [#240](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51682691831) construiu a imagem do perfil `calamares` no commit `53806b86e4ef3c1eed050026090586fe0776c15b`, com `qemu_diagnostic=false`.

- Artefato: [blackstar-linux-calamares-installer-prototype-amd64](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51682691831/artifacts/17808666729), ID `17808666729`.
- SHA-256 da ISO: `7445ccfcc9dfe921d21a2137da7068afa0cd30eb485b4e25b8c96418d48aec70`.
- Digest SHA-256 do ZIP do artefato: `sha256:6edaacdb856cda5c300f8716531c8836ea59544039f7968c40f4daf049ad11b7` (não confundir com o hash da ISO).
- Build aprovado e pacote de artefato gerado; as fontes de segurança `trixie-security` foram acessadas por HTTPS no build.

O teste QEMU normal produziu capturas que mostram visualmente a área de trabalho KDE completa em BIOS, UEFI e UEFI Secure Boot. Os JSONs confirmam `global_visible=true` e `center_visible=true` nos três modos. Entretanto, como essa ISO não recebeu a instrumentação de prontidão, os três resultados formais são `INCONCLUSIVE_NO_READINESS_MARKER`. No modo Secure Boot, o serial informa explicitamente que Secure Boot está habilitado e que o EFI stub carregou o initrd. Isso é evidência gráfica favorável, mas não equivale ao gate estrito serial instrumentado nem a uma instalação em disco.

**Boot físico reportado — 24/12/2026:** o usuário confirmou que a ISO identificada como candidata #240 iniciou normalmente no Lenovo ThinkPad T495 e no computador Machinist. O registro identifica o run #240 pelo número informado pelo usuário, mas não confirma a conferência local do SHA-256 nem os modos BIOS/UEFI/Secure Boot usados.

**Status:** candidata experimental construída e com boot live reportado nos dois computadores. A conferência local do SHA-256, a instalação Calamares desta geração e o primeiro boot instalado ainda não foram confirmados. Os testes da instalação #216 não são transferidos automaticamente para a #240.

## Por que começar pelo Calamares

O Debian Stable/Trixie publica o pacote `calamares` e o pacote oficial `calamares-settings-debian`. O primeiro fornece a infraestrutura do instalador; o segundo fornece configurações, integração de mídia live e scripts Debian para instalações EFI. A própria documentação do Debian descreve suas imagens live de instalação KDE como imagens que incluem Calamares, e o pacote de configurações diz explicitamente que também serve de exemplo para distribuições derivadas.

Fontes oficiais consultadas:
- [Debian — Live install images](https://www.debian.org/CD/live/index.html)
- [Debian Trixie — pacote calamares](https://packages.debian.org/trixie/amd64/calamares)
- [Debian Trixie — pacote calamares-settings-debian](https://packages.debian.org/trixie/utils/calamares-settings-debian)
- [Calamares — documentação de particionamento](https://calamares.io/docs/partitions/)
- [Calamares — recomendações de configuração da distribuição](https://calamares.euroquis.nl/docs/deploy-configuration/)

A versão dos pacotes não é fixada manualmente: o APT usa somente os repositórios Debian Trixie já configurados, com TLS e verificação de assinaturas ativos. A proveniência registra as versões exatas resolvidas em cada build.

## Implementação isolada

- `BLACKSTAR_INSTALLER_PROFILE=none` permanece o padrão para builds automáticos e manuais.
- `BLACKSTAR_INSTALLER_PROFILE=calamares` adiciona somente o manifesto opcional `build/packages/installer-calamares.list.chroot`.
- O perfil usa `calamares`, `calamares-settings-debian` e `x11-xserver-utils`, sem repositórios de terceiros. O último pacote fornece o `xhost` invocado pelo helper oficial Debian; ele fica restrito ao perfil experimental e não é adicionado à ISO padrão.
- A opção live-build `--debian-installer false` permanece inalterada; Calamares é uma aplicação da sessão live, não o Debian Installer.
- O protótipo usa workspace, diretório de saída, nome de ISO e proveniência próprios. A ISO base não é sobrescrita.
- O helper Debian `calamares-sources-final` é localmente desviado com `dpkg-divert` apenas no protótipo e substituído por uma implementação BLACKSTAR que deixa uma única fonte Deb822 assinada, alinhada aos espelhos HTTPS oficiais já usados na mídia. Isso evita que o hook final crie uma segunda lista APT.
- O atalho exibe o nome BLACKSTAR, mas o conjunto de configurações, módulos e branding ainda é o fornecido pelo Debian. Não apresentar o protótipo como instalador final da distribuição.

A documentação do Calamares recomenda manter as configurações específicas de cada distribuição separadas do próprio programa. Por isso, esta primeira etapa não altera os arquivos de configuração fornecidos pelo Debian; primeiro precisamos testar o fluxo instalado e auditar todos os módulos. O branding BLACKSTAR será uma etapa posterior, depois da validação funcional.

## Como gerar

Depois que a PR for integrada à `main`, abra **Actions → Build base ISO (experimental) → Run workflow** e selecione `calamares` em **Perfil experimental do instalador**. O build automático por push continua selecionando `none`.

O artefato separado terá o nome `blackstar-linux-calamares-installer-prototype-amd64`. Ele inclui ISO, SHA-256, manifesto, fontes APT, logs e proveniência. O build e o teste QEMU existente verificam a construção e a inicialização BIOS/UEFI/Secure Boot; ainda não executam uma instalação automática.

## Segurança e critérios de aprovação

A validação de instalação desta candidata deve seguir o plano de testes físicos do projeto. O QEMU permanece responsável pelo smoke test de inicialização da mídia live; ele não substitui a avaliação do instalador em hardware real.

**Não instalar no disco de uso diário do T495.** Usar um SSD/HDD separado, dedicado ao teste, com pelo menos 40 GiB e sem dados importantes. Fazer backup de qualquer dado que exista no disco de teste e, sempre que possível, desconectar temporariamente o disco de uso diário antes de iniciar a mídia. Conferir modelo e capacidade do disco de destino dentro do Calamares; se houver dúvida sobre qual disco será alterado, cancelar. A primeira rodada deve usar UEFI/GPT e particionamento automático apenas no disco de teste. Não testar coexistência com Windows, criptografia ou particionamento manual nesta fase.

Uma VM com disco virtual descartável de pelo menos 40 GiB e sem acesso a discos físicos do host pode servir como pré-verificação opcional, mas não é o critério final de validação física da distribuição.

A primeira aprovação exige instalação completa no disco físico de teste GPT/UEFI, primeiro boot, login Plasma, rede, Discover, atualização APT sem alvos duplicados nem erro de assinatura e sincronização automática do relógio por NTP. Testes separados devem cobrir BIOS/Legacy e Secure Boot após a instalação, em hardware compatível, sem inferir esses resultados a partir do boot da mídia live.

Antes de qualquer adoção final, revisar:
- particionamento automático, manual e detecção de outros sistemas;
- instalação do GRUB em UEFI e BIOS;
- Secure Boot e chaves/assinaturas do bootloader instalado;
- fontes APT: apenas `/etc/apt/sources.list.d/debian.sources`, sem `/etc/apt/sources.list` nem entradas duplicadas; atualização do sistema instalado com assinaturas válidas;
- remoção de componentes exclusivos da sessão live;
- logs e comportamento após cancelamento/falha;
- criptografia, somente em etapa posterior e com novos testes dedicados.

Não habilitar instalação lado a lado com Windows nem criptografia para distribuição pública antes dos testes dedicados. Só depois de todos os itens aprovados escolheremos entre Calamares, Debian Installer ou outra alternativa. A ISO padrão e o boot existente ficam preservados até essa decisão.

## Auditoria adicional da configuração Debian Calamares — 26/12/2026

A inspeção da configuração publicada pelo pacote Debian Trixie `calamares-settings-debian` (13.0.13-1) confirmou:

- O módulo `sources-final` é um módulo de execução cuja definição chama `/usr/share/calamares/helpers/calamares-sources-final`. Portanto, a substituição local desse helper na imagem live é executada pelo Calamares durante a instalação e escreve no chroot de destino identificado pelo ponto de montagem `/proc`. A implementação BLACKSTAR em `build/installer/calamares-sources-final` é coerente com esse fluxo; não é necessário copiar esse helper para o sistema instalado como se ele fosse um serviço pós-instalação.
- A configuração Debian inclui as etapas `partition`, `summary`, `unpackfs`, `bootloader`, `packages`, `sources-final` e `finished`. O pacote instala também o wrapper `calamares-install-debian` e os módulos/helpers usados por essas etapas.
- A configuração Debian padrão define explicitamente `prompt-install: false`. A documentação do Calamares descreve essa opção como o diálogo “Are you sure?” antes da fase de execução, em pontos sem retorno. Assim, a presença da página `summary` não deve ser confundida com essa confirmação adicional.
- O pacote Debian mantém branding e textos de Debian. O branding BLACKSTAR e as configurações próprias ainda precisam ser implementados em uma configuração de distribuição separada.

**Decisão de segurança:** não promover esta configuração diretamente para instalação geral. Antes disso, criar e revisar uma configuração BLACKSTAR própria em `/etc/calamares`, seguindo a recomendação do projeto Calamares de manter a configuração da distribuição separada do próprio instalador. Nessa configuração, avaliar e testar `prompt-install: true`, textos claros sobre o disco selecionado e a irreversibilidade do particionamento, além de navegação/cancelamento durante a execução. Não alterar a configuração Debian em produção por substituição improvisada de arquivos.

Fontes consultadas:
- Debian Trixie, lista de arquivos do pacote: https://packages.debian.org/trixie/all/calamares-settings-debian/filelist
- Debian Trixie, pacote e versão: https://packages.debian.org/trixie/calamares-settings-debian
- Código-fonte Debian, configuração e módulos: https://browse.dgit.debian.org/calamares-settings-debian.git/commit/?h=archive%2Fdebian%2F14.0.2-1&id=438cb1938e7b831b2e2c9dd24384ff30dfbea8db
- Calamares, recomendações de configuração: https://calamares.codeberg.page/docs/deploy-configuration/


## Decisão de arquitetura — pacote de configurações da distribuição (26/12/2026)

A auditoria dos arquivos do pacote Debian Trixie `calamares-settings-debian` 13.0.13-1 confirmou que ele instala arquivos próprios em `/etc/calamares`, incluindo `settings.conf`, configurações de módulos e branding. Portanto, não se deve copiar arquivos BLACKSTAR diretamente sobre esses caminhos enquanto o pacote Debian continuar instalado: isso criaria disputa de propriedade no `dpkg` e poderia causar sobrescritas em atualizações.

O manual do Calamares documenta a opção `-c/--config`, mas a descreve como opção para testes. A documentação de implantação recomenda configurações da distribuição instaladas no caminho de configuração do sistema. Assim, não usar `calamares -c` como atalho de produção nem editar os arquivos do pacote Debian em `/etc`.

### Direção técnica escolhida para investigação

- Criar um pacote binário próprio `blackstar-calamares-settings`, seguindo o modelo de pacote de configurações de distribuição descrito pelo próprio Debian.
- O pacote deverá declarar corretamente a relação de substituição com `calamares-settings-debian` (incluindo `Provides: calamares-settings` e relações `Conflicts/Replaces` somente após revisão da migração), para que o APT/dpkg nunca mantenha dois pacotes donos dos mesmos caminhos.
- Basear os arquivos e scripts necessários na versão Debian Trixie efetivamente utilizada, preservando os ajustes essenciais de EFI, montagem, instalação de pacotes, fontes APT e remoção de componentes live. Não copiar cegamente a configuração inteira: revisar módulo por módulo e registrar a origem/licença de cada arquivo.
- O pacote próprio deverá fornecer `/etc/calamares/settings.conf`, configurações de módulos e branding BLACKSTAR. O helper APT específico da distribuição deve ser integrado de forma declarativa pelo pacote, eliminando a necessidade de substituir arquivos de `/usr/share` por comandos improvisados durante o build.
- Manter a integração fora da ISO padrão enquanto o perfil Calamares continuar experimental.

### Requisitos antes de implementar

1. Extrair e auditar o conteúdo exato do pacote binário Trixie 13.0.13-1 e do código-fonte correspondente, incluindo `debian/control`, arquivos de instalação, scripts auxiliares, unidades e regras de manutenção.
2. Comparar todos os caminhos instalados e dependências com o protótipo atual; documentar explicitamente quais componentes Debian serão mantidos, adaptados ou substituídos.
3. Testar instalação, atualização e remoção do pacote em uma raiz Debian Trixie descartável, verificando `dpkg -S`, `dpkg --audit`, `apt -f install` e ausência de arquivos órfãos ou conflitos.
4. Validar o fluxo Calamares em VM/disco virtual descartável antes de qualquer teste físico; depois repetir em SSD dedicado, nunca no disco diário do T495.
5. Só habilitar `prompt-install: true` após confirmar que o diálogo aparece no ponto correto, identifica claramente o destino e não é confundido com a página de resumo. Testar também falhas, cancelamento e recuperação.
6. Não habilitar instalação lado a lado com Windows, criptografia ou particionamento manual até que esses fluxos tenham testes dedicados.

**Decisão:** esta etapa é uma definição de arquitetura e plano de embalagem, não uma implementação do instalador. Nenhum pacote, helper, configuração de boot ou conteúdo da ISO foi alterado. A ISO padrão continua intacta; nenhuma rebuild é necessária.


## Inventário confirmado do pacote Debian Trixie — 26/12/2026

A lista oficial de arquivos do binário Trixie 13.0.13-1 permite separar os componentes por responsabilidade. Ela é uma fonte do conteúdo instalado do pacote, mas não substitui a inspeção integral dos scripts e do conteúdo binário em ambiente descartável.

| Grupo | Caminhos instalados confirmados | Tratamento no pacote BLACKSTAR |
|---|---|---|
| Configuração e branding | `/etc/calamares/branding/debian/*`, `/etc/calamares/modules/*.conf`, `/etc/calamares/settings.conf` | Fornecer configuração e branding próprios, sem compartilhar propriedade dpkg com o pacote Debian. |
| Inicialização gráfica | `/usr/bin/calamares-install-debian`, `/usr/share/applications/calamares-install-debian.desktop`, `/usr/share/pixmaps/install-debian.png`, `/etc/xdg/autostart/calamares-desktop-icon.desktop`, `/usr/bin/add-calamares-desktop-icon` | Revisar wrapper e integração KDE; criar launcher BLACKSTAR com nome/ícone coerentes e sem ações inesperadas no desktop. |
| Módulos adicionais | `/usr/lib/calamares/modules/{bootloader-config,dpkg-unsafe-io-undo,dpkg-unsafe-io,sources-final,sources-media-unmount,sources-media}/module.desc` | Comparar com módulos disponíveis no pacote `calamares` e preservar apenas o que for realmente necessário. |
| Helpers | `/usr/share/calamares/helpers/calamares-bootloader-config`, `calamares-dpkg-unsafe-io`, `calamares-sources-final`, `calamares-sources-media` | Auditar cada helper e suas operações no live/chroot; adaptar apenas após teste. |
| Integração GSettings | `/usr/share/glib-2.0/schemas/96_calamares-settings-debian.gschema.override` | Verificar se é necessário para o launcher/ambiente BLACKSTAR e atualizar cache de schemas no pacote, se aplicável. |
| Documentação/licenças | `/usr/share/doc/calamares-settings-debian/*` | Manter avisos, atribuições e licenças de qualquer material reutilizado. |
| Lintian | `/usr/share/lintian/overrides/calamares-settings-debian` | Não copiar o override com nome Debian; criar somente se houver justificativa para o pacote BLACKSTAR. |

O `debian/control` da versão 13.0.13-1 declara como dependências `calamares`, `rsync`, `cryptsetup`, `libglib2.0-bin`, `keyutils`, `pkexec`, `qml-module-qtquick-window2`, `qml-module-qtquick2` e `${misc:Depends}`. Embora o índice de pacotes liste também backends GSettings entre os pacotes relacionados, eles não aparecem no campo `Depends` desse controle; não os adicionar automaticamente. A lista final de dependências do pacote BLACKSTAR deverá ser derivada dos módulos e helpers que ele efetivamente mantiver, não copiada sem análise.

O controle de empacotamento Debian da versão 13.0.13-1 declara `Provides: calamares-settings`. Isso é uma pista útil para a relação de substituição, mas **não basta**: o pacote BLACKSTAR ainda precisará definir e testar cuidadosamente `Conflicts` e `Replaces`, scripts de migração e a remoção/upgrade. A presença de `debian/preinst` e `debian/postrm` no pacote-fonte reforça que o comportamento de transição precisa ser lido antes de projetar o pacote substituto.

### Licenças e proveniência

O controle de copyright do pacote Debian distingue pelo menos:
- arquivos gerais sob ISC;
- imagens PNG do branding Debian sob CC-BY-SA-3.0;
- `show.qml` sob GPL-2.

Não reutilizar arte Debian como se fosse material BLACKSTAR nem remover atribuições. Preferir arte original BLACKSTAR; se qualquer arquivo for adaptado, preservar e cumprir a licença correspondente. A licença de cada arquivo efetivamente incorporado deve ser registrada no `debian/copyright` do novo pacote.

### Limite desta auditoria

Esta etapa confirma o inventário publicado, as dependências listadas e metadados de empacotamento da versão exata Trixie. Ela **não declara concluída** a auditoria dos conteúdos internos de todos os helpers, scripts `preinst/postrm`, arquivos de configuração, nem a migração dpkg. Esses itens exigem leitura do pacote-fonte/binário 13.0.13-1 e testes em raiz Debian Trixie descartável. Até lá, não implementar substituição nem habilitar Calamares na ISO padrão.

Fontes:
- Lista oficial de arquivos do binário Trixie: https://packages.debian.org/trixie/all/calamares-settings-debian/filelist
- Metadados/dependências do pacote Trixie: https://packages.debian.org/trixie/calamares-settings-debian
- Registro dgit do pacote-fonte 13.0.13-1 (controle, copyright, install, preinst e postrm): https://browse.dgit.debian.org/calamares-settings-debian.git/commit/?id=5ac2abe528e723263b9491b4c4963a8adf21d218


### Scripts de manutenção Debian — leitura do pacote-fonte 13.0.13-1

A leitura dos arquivos de empacotamento confirma que a migração não envolve somente arquivos em `/etc`:

- `debian/preinst`: em instalação/atualização, registra um `dpkg-divert` para mover `/usr/share/applications/calamares.desktop` para `calamares.desktop.orig`, ocultando o launcher genérico do Calamares.
- `debian/postrm`: na remoção, desfaz esse `dpkg-divert` e restaura o launcher original.
- `debian/install`: instala o diretório `calamares` em `/etc`, módulos adicionais, helpers, launchers, imagem, override GSettings e autostart.

**Implicação:** o pacote BLACKSTAR não deve simplesmente copiar os arquivos do pacote Debian e declarar `Conflicts/Replaces`. A transição precisa prever o estado do desvio existente em `/usr/share/applications/calamares.desktop`, upgrades a partir de instalações já existentes e remoção do pacote substituto. A ordem de scripts e a propriedade dpkg devem ser testadas em ambos os sentidos (Debian → BLACKSTAR e BLACKSTAR → remoção/retorno), em snapshots descartáveis.

O inventário de caminhos do binário também mostra que o launcher principal é `calamares-install-debian.desktop`, enquanto o wrapper chama `pkexec calamares` e aplica permissões temporárias ao X server. Esse wrapper precisa de revisão de segurança e compatibilidade com a sessão KDE/Wayland usada pela BLACKSTAR; não o renomear cegamente nem manter comandos de elevação/acesso X sem necessidade demonstrada.

Fontes de implementação:
- `debian/preinst`: https://browse.dgit.debian.org/calamares-settings-debian.git/diff/debian/preinst?id=5ac2abe528e723263b9491b4c4963a8adf21d218
- `debian/postrm`: https://browse.dgit.debian.org/calamares-settings-debian.git/diff/debian/postrm?id=5ac2abe528e723263b9491b4c4963a8adf21d218
- `debian/install`: https://browse.dgit.debian.org/calamares-settings-debian.git/diff/debian/install?id=5ac2abe528e723263b9491b4c4963a8adf21d218
- `debian/control`: https://browse.dgit.debian.org/calamares-settings-debian.git/tree/debian/control?id=5ac2abe528e723263b9491b4c4963a8adf21d218



### Auditoria dos helpers e wrapper — fonte Debian Trixie 13.0.13-1

A leitura direta dos arquivos do pacote-fonte correspondente ao commit dgit `5ac2abe528e723263b9491b4c4963a8adf21d218` confirmou comportamentos que precisam ser considerados no desenho BLACKSTAR:

- **Wrapper `calamares-install-debian`:** move `/etc/fstab` para um nome temporário, exporta `QT_AUTO_SCREEN_SCALE_FACTOR=1`, concede acesso temporário ao usuário root via `xhost`, executa `pkexec calamares`, revoga a ACL X e move o arquivo de volta. O script não instala um `trap` para garantir a restauração de `fstab` e a revogação de `xhost` se for interrompido ou se uma etapa falhar abruptamente. A adaptação BLACKSTAR deve tratar limpeza em todos os caminhos de saída, validar a existência/estado de `fstab` antes de movê-lo e comprovar compatibilidade com Plasma/Wayland; não copiar o wrapper sem essa revisão.
- **`calamares-bootloader-config`:** detecta o ambiente UEFI pela presença de `/sys/firmware/efi/efivars`, instala `grub-efi` ou `grub-pc` no chroot e executa `update-grub`. Também reabilita `os-prober` no `/etc/default/grub`. A seleção do pacote de bootloader e a reativação de detecção de outros sistemas exigem testes próprios em UEFI, BIOS e cenários com outros sistemas; não habilitar coexistência com Windows só porque o helper padrão faz essa alteração.
- **`calamares-sources-media`:** identifica a mídia em `/run/live/medium` ou `/run/initramfs/live`, faz bind mount no destino e cria temporariamente uma fonte APT local com `[trusted=yes]` para instalar pacotes a partir da mídia. Na etapa de desmontagem remove a fonte, desmonta o bind mount e executa `apt-get update`. Essa confiança é restrita à mídia local do instalador e não deve ser copiada para repositórios de rede; o caminho de limpeza precisa ser testado também em falha/cancelamento.
- **`calamares-sources-final`:** escreve `/etc/apt/sources.list` com entradas HTTP para Trixie, updates, security e backports, incluindo `deb-src`. Portanto, ele substitui o arquivo tradicional no sistema-alvo e não preserva automaticamente uma fonte Deb822 previamente criada. O helper próprio BLACKSTAR deve produzir uma configuração coerente com a política APT da distribuição, sem fontes duplicadas, mantendo verificação de assinatura e sem habilitar backports ou código-fonte sem decisão explícita.
- **`calamares-dpkg-unsafe-io`:** ativa temporariamente `force-unsafe-io` no chroot e o helper de undo remove o arquivo e executa `sync`. A otimização afeta garantias de sincronização durante operações dpkg; preservar o pareamento ativar/desativar e comprovar que a limpeza acontece mesmo após falha é requisito de segurança de dados.

### Sequência de instalação e riscos de integração

O `settings.conf` Debian 13.0.13-1 organiza três fases: páginas de preparação (`welcome`, `locale`, `keyboard`, `partition`, `users`, `summary`); execução que inclui montagem, extração, configuração de bootloader/GRUB, pacotes, initramfs, fontes APT e desmontagem; e página final. A sequência inclui explicitamente `sources-media` antes de `packages`, `sources-media-unmount` antes de `sources-final`, e `umount` ao final. Alterar a ordem pode quebrar a disponibilidade de pacotes da mídia ou deixar mounts ativos. O arquivo Debian define `prompt-install: false`, logo a configuração BLACKSTAR deve avaliar confirmação explícita antes da fase irreversível e validar o comportamento real da interface.

**Conclusão desta rodada:** não há justificativa para copiar os helpers Debian integralmente sem adaptação. O caminho mais seguro é manter os módulos upstream necessários, escrever wrappers/helpers BLACKSTAR pequenos e auditáveis apenas onde a política da distribuição difere, preservar a sequência funcional e testar falhas/cancelamento em ambiente descartável. Permanecem bloqueados a substituição do pacote, a ativação na ISO padrão e qualquer teste no disco diário do T495.

Fontes exatas:
- [Wrapper Trixie 13.0.13-1](https://browse.dgit.debian.org/calamares-settings-debian.git/tree/calamares-install-debian?id=5ac2abe528e723263b9491b4c4963a8adf21d218)
- [settings.conf Trixie 13.0.13-1](https://browse.dgit.debian.org/calamares-settings-debian.git/tree/calamares/settings.conf?id=5ac2abe528e723263b9491b4c4963a8adf21d218)
- [calamares-bootloader-config](https://browse.dgit.debian.org/calamares-settings-debian.git/plain/helpers/calamares-bootloader-config?id=5ac2abe528e723263b9491b4c4963a8adf21d218)
- [calamares-sources-media](https://browse.dgit.debian.org/calamares-settings-debian.git/plain/helpers/calamares-sources-media?id=5ac2abe528e723263b9491b4c4963a8adf21d218)
- [calamares-sources-final](https://browse.dgit.debian.org/calamares-settings-debian.git/plain/helpers/calamares-sources-final?id=5ac2abe528e723263b9491b4c4963a8adf21d218)
- [calamares-dpkg-unsafe-io](https://browse.dgit.debian.org/calamares-settings-debian.git/plain/helpers/calamares-dpkg-unsafe-io?id=5ac2abe528e723263b9491b4c4963a8adf21d218)


### Revisão do helper APT atualmente usado pelo protótipo BLACKSTAR

Também foi lido `build/installer/calamares-sources-final` na branch do protótipo. A implementação atual melhora pontos importantes em relação ao helper Debian: usa `set -eu`, valida o alvo montado e a presença do chaveiro Debian, grava fontes Deb822 com HTTPS e `Signed-By`, cria o arquivo temporário no próprio diretório de destino e faz a troca por `mv`.

Há, porém, duas decisões que precisam ficar explícitas nos testes e na política do produto:

1. O helper remove `/etc/apt/sources.list` e todos os arquivos/symlinks `*.list` e `*.sources` diretamente em `/etc/apt/sources.list.d` antes de escrever `debian.sources`. Isso garante uma configuração Debian única em uma instalação limpa, mas também descarta quaisquer fontes adicionais presentes no alvo. Confirmar em teste que o módulo só executa em uma instalação nova/partição de sistema que será substituída, e que a interface deixa claro o efeito de formatar o destino. Não ampliar essa limpeza para subdiretórios nem para outros caminhos APT.
2. A fonte Deb822 inclui `deb-src` junto com `deb`. Isso é válido e segue um padrão usado em configurações Debian, mas o uso de fontes de código-fonte não é necessário para o funcionamento cotidiano do usuário final. Manter apenas se houver uma razão de suporte/manutenção do projeto; caso contrário, avaliar `Types: deb` para reduzir metadados e manter a configuração mais simples.

A configuração atual é deliberadamente Debian-only: não inclui backports, e usa o chaveiro do arquivo Debian. Não alterar esse comportamento para adicionar repositórios externos sem uma decisão de produto, revisão de assinatura/proveniência e testes de atualização.

**Status da revisão:** nenhum código foi modificado nesta rodada. O helper existente é mais cuidadoso que o helper Debian em transporte e escrita atômica, mas a limpeza ampla das fontes APT e a inclusão de `deb-src` devem ser validadas/documentadas antes de aprovar o instalador para uso geral.


### Cobertura do CI para o helper APT e o desvio local do Calamares

O teste-base `scripts/tests/test-installer-apt-sources.sh` já existia antes desta auditoria e era executado por `scripts/validate.sh`. Naquele estágio, ele cobria o caminho de sucesso, validava o arquivo Deb822 final e executava `sh -n` no helper.

A PR #76 (`c6d2533c9140038b66d0e4a5b18df75795a8c47a` na `main`) ampliou a implementação e a cobertura automatizada. O helper agora prepara o arquivo temporário antes de modificar as fontes atuais, faz a troca no mesmo diretório e somente depois remove as entradas antigas. Os cenários de falha verificam:
- chaveiro Debian ausente;
- alvo de montagem do Calamares não reconhecido;
- falha ao criar o arquivo temporário;
- falha durante a gravação do conteúdo;
- falha na substituição atômica;
- preservação de `sources.list`, arquivos `.list` e `.sources` antigos e limpeza de temporários quando a preparação/substituição falha.

A checagem de formatação `shfmt` também inclui o helper POSIX em `build/installer/calamares-sources-final` e todos os scripts em `scripts/`. O job `validate-calamares-apt-debian` executa os testes em contêiner `debian:trixie-slim`, usando ferramentas do próprio Debian Trixie e `dash` como `/bin/sh`.

**Limitações que continuam abertas:**
- Não há teste específico de interrupção por HUP/INT/TERM; os testes exercitam erros de gravação e substituição, não sinais.
- O caminho de sucesso remove todos os arquivos e links `.list` e `.sources` diretamente em `/etc/apt/sources.list.d`, além de `/etc/apt/sources.list`. O teste confirma que sobra somente `debian.sources`, mas ainda é necessário validar e documentar esse efeito no fluxo real de instalação, sobretudo em um alvo que contenha repositórios adicionais intencionalmente configurados.
- O chaveiro usado no teste é fictício e `mount` é simulado. Portanto, o teste não comprova a validação criptográfica de um repositório remoto nem a conectividade TLS/APT.
- O teste `scripts/tests/test-calamares-helper-diversion.sh` constrói dois pacotes Debian sintéticos em uma raiz temporária e exercita o mesmo `dpkg-divert --local --add --rename` usado pelo build: a atualização do pacote substitui somente o helper desviado (`.debian`), preserva o helper BLACKSTAR ativo e uma tentativa de remover o desvio enquanto o caminho original contém o override falha sem sobrescrevê-lo. O teste também demonstra a restauração segura quando o override é movido para backup.
- Esse teste cobre a semântica de `dpkg-divert` no Debian Trixie, mas não instala nem atualiza o pacote real `calamares-settings-debian`, não executa seus scripts maintainer e não substitui uma instalação completa pelo Calamares em uma VM descartável.

**Conclusão:** agora há cobertura automatizada tanto para as falhas do helper APT quanto para o comportamento essencial do desvio local no `dpkg-divert` do Debian Trixie. A cobertura continua sendo isolada/sintética: não comprova o ciclo de vida dos scripts do pacote Debian real nem uma instalação completa em VM descartável. O Calamares permanece experimental e não está habilitado na ISO padrão.
