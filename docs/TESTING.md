# Testes e critérios de aceite

## Escopo da automação

A automação da ISO foi intencionalmente reduzida para evitar testes virtuais que não representam seu computador:

- **Validate repository:** continua verificando sintaxe, formatação, estrutura e testes dos scripts do repositório.
- **CodeQL:** continua analisando o código e os workflows.
- **Build ISO:** continua construindo a imagem, exigindo APT com TLS/verificação de assinaturas e o repositório Debian `trixie-security`, gerando SHA-256 e registrando proveniência.
- **Smoke test QEMU da ISO padrão:** iniciar a imagem e guardar capturas/logs em BIOS, UEFI e UEFI Secure Boot. Como a imagem de produção não inclui instrumentação de teste, ausência do marcador não é aprovada nem tratada como falha conclusiva quando a VM permanece ativa; o resultado fica explicitamente inconclusivo e observacional.

Os perfis normais `none` e `calamares` preservam a linha de boot `boot=live components` e não habilitam console serial nem arquivos de instrumentação. O teste de menu só envia `Enter` depois que OCR confirma visualmente a entrada `Live system`; sem confirmação, nenhuma tecla é enviada. No QEMU padrão, o workflow conserva as capturas e classifica a ausência de marcador como inconclusiva, sem converter isso em aprovação. Um QEMU que encerra antes da observação ou a ausência dos firmwares OVMF continua sendo falha.

A validação estrita de sessão gráfica usa a variante opt-in `qemu_diagnostic=true`. Somente essa imagem recebe `console=ttyS0,115200 console=tty0`, o timeout ISOLINUX de cinco segundos no BIOS e a instrumentação temporária de prontidão. Um autostart invisível do KDE, usando a [especificação XDG Autostart](https://specifications.freedesktop.org/autostart/latest/) e o mecanismo de [Autostart do Plasma](https://docs.kde.org/stable_kf6/en/plasma-workspace/kcontrol/autostart/), grava um marcador quando a sessão Plasma inicia. Uma unidade [systemd.path](https://www.freedesktop.org/software/systemd/man/latest/systemd.path.html) observa esse arquivo e dispara o serviço de sinalização somente após a sessão existir; o serviço usa `RemainAfterExit=yes` para não ser disparado repetidamente. O path unit permanece ativo sem tornar o serviço serial uma dependência de ordenação de `graphical.target`. O serviço da mesma imagem transmite `BLACKSTAR_QEMU_PLASMA_SESSION_READY` pela serial. O CI exige esse marcador em BIOS, UEFI e UEFI Secure Boot. A instrumentação não é incluída na ISO normal nem no sistema gerado pelo perfil de produção; a variante diagnóstica deve permanecer restrita ao CI/QEMU e não deve ser distribuída nem instalada em hardware real. Mesmo esse marcador confirma a sessão gráfica da VM, não valida o Calamares, rede real, áudio, GPU física, suspensão, periféricos ou desempenho. Essas verificações continuam exigindo testes próprios no computador físico.

A verificação de APT durante o build é uma proteção de segurança da construção, não um teste funcional adicional da ISO. O arquivo SHA256SUMS é gerado automaticamente, mas a conferência após o download passa a ser manual.

## Variante diagnóstica QEMU (opt-in)

Na execução manual do workflow **Build base ISO (experimental)** na branch `main`, marque `qemu_diagnostic=true`. Escolha `installer_profile=none` para a imagem-base ou `installer_profile=calamares` para a imagem com instalador. Cada combinação gera artefato, diretório de saída e workspace independentes. A variante diagnóstica acrescenta `console=ttyS0,115200 console=tty0`, instala a instrumentação de prontidão exclusiva para o teste e, somente no BIOS, aplica `timeout 50` (cinco segundos) ao menu ISOLINUX. A ISO normal não recebe esses parâmetros, serviço, autostart ou timeout.

Use os artefatos diagnósticos exclusivamente na VM de CI/QEMU. Não grave a variante diagnóstica em pendrive nem a confunda com a ISO normal. O autostart diagnóstico só grava o marcador depois que o processo `plasmashell` existe, o nome D-Bus `org.kde.plasmashell` responde e há mais dez segundos para o primeiro desenho da área de trabalho. Depois do marcador, o CI exige pelo menos 1% de pixels visíveis no quadro inteiro e também na região central (80% da largura e 80% da altura), fora do painel inferior típico; isso evita aprovar uma tela preta que mostre apenas o painel KDE. O teste faz até seis tentativas, com limites por chamada. Os arquivos `qemu-<modo>.final-screen.ppm`, `qemu-<modo>.final-screen.txt` e `qemu-<modo>.screen-check.json` são preservados no artefato. Assim, um marcador serial isolado ou uma tela preta com apenas o cursor não aprova o teste. Essa verificação ainda não comprova estabilidade prolongada, instalação em disco ou funcionamento de hardware físico. A matriz diagnóstica completa (perfis `none` e `calamares` × BIOS, UEFI e UEFI Secure Boot) é uma ferramenta de investigação sob demanda, não uma etapa que precise ser repetida apenas para comprovar boots físicos já realizados. Execute somente o perfil e os modos necessários para investigar uma regressão concreta, uma mudança relevante na pilha gráfica/boot ou um requisito específico de uma candidata. Preserve todos os critérios de aprovação quando o diagnóstico for executado; não reduza o limiar VGA.

## Registro de validação manual da ISO Calamares — 23/12/2026

A execução manual [#216](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51362310650) construiu com sucesso o perfil `calamares` no commit `0f44d7d1cae90d1c3e0e01f0e3d7b842a728de7c`. O artefato é [blackstar-linux-calamares-installer-prototype-amd64](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51362310650/artifacts/17675627829).

- SHA-256 da ISO: `729a3d852e6dfc566d1313ede42a90e361b3831374fedd8418bedb96047d6648`.
- O usuário confirmou que a ISO foi gerada, iniciou no computador real e concluiu a instalação pelo Calamares.
- Uma captura de tela compartilhada em 23/12/2026 mostra o sistema iniciado no Lenovo ThinkPad T495: Debian 13 Trixie x86_64, kernel `6.12.12+deb13-amd64`, Ryzen 7 PRO 3700U, Radeon Vega 10 integrada, KDE Plasma 6.3.6 / KWin Wayland, locale `pt_BR.UTF-8` e interface Wi-Fi conectada. Nome da conta e endereço IP foram omitidos.
- A captura sustenta o primeiro boot real e a sessão Plasma. O usuário também confirmou em 23/12/2026 que o APT funciona normalmente e que a hora/data são sincronizadas automaticamente no sistema instalado.
- Essas duas confirmações são relatos manuais; não foram anexados logs nem saídas de `apt update`, `timedatectl` ou `timedatectl timesync-status`. A inspeção formal das fontes APT Deb822/duplicidade, do GRUB/Secure Boot instalado e da recuperação permanece pendente.
- O job QEMU do mesmo workflow terminou reprovado por não encontrar o marcador textual Debian userspace/login nos três modos. A inspeção dos artefatos mostra capturas VGA pretas em BIOS e UEFI; em UEFI Secure Boot, a captura mostra o painel KDE, embora o OCR não reconheça texto de login. O serial confirma Secure Boot ativo e initrd carregado, mas não registra userspace porque a linha padrão não inclui console serial. Portanto, o gate de detecção falhou e precisa ser refinado; não é correto concluir, com essa evidência isolada, que os três boots falharam. Preservar o boot confirmado no hardware real.

A aprovação manual relatada é um marco funcional importante. O usuário confirmou que o APT funciona e a sincronização automática da hora está ativa. Ainda falta guardar saídas verificáveis de `apt update`, inspecionar a ausência de fontes duplicadas, registrar o estado NTP com `timedatectl`, e verificar GRUB/Secure Boot pós-instalação e recuperação. O perfil continua experimental.

## Resultado QEMU da ISO padrão #217 — 23/12/2026

A execução [#217](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51385036817) construiu com sucesso o perfil padrão `none` no commit `1f3c7466b826c1aa7aff9f7c1bcfbc2c75d93c14`. A ISO está no artefato [blackstar-linux-base-amd64-experimental](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51385036817/artifacts/17685387503), SHA-256 `1d0fa6a9f7a105afb7e33044c2a75b2807bcb054f2992ca5a70760f5ab95d199`.

O job QEMU falhou no critério de prontidão e gerou o artefato [blackstar-linux-iso-boot-test](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51385036817/artifacts/17686757751). O arquivo `vm-logs/boot-outcomes.txt` classificou BIOS, UEFI e UEFI Secure Boot como `INCONCLUSIVE_NO_READINESS_MARKER`:

- BIOS: captura VGA final preta e log serial vazio.
- UEFI: captura mostra painel inferior/lançadores e relógio sobre fundo preto; OCR não reconheceu texto de login.
- UEFI Secure Boot: captura VGA final preta; log serial confirma Secure Boot habilitado e initrd carregado, sem marcador de userspace.

Não marcar os modos como aprovados nem declarar falha conclusiva do Linux com base somente nesses resultados. É necessário um marcador de prontidão determinístico aplicado exclusivamente ao boot QEMU de teste, sem persistir parâmetros de diagnóstico na mídia ou no sistema instalado. A linha de boot de produção permanece `boot=live components`. A ISO #217 é perfil `none`, não Calamares, e não tem validação física reportada.

## Observação sobre a validação QEMU do perfil Calamares

Uma execução diagnóstica Calamares que não produza o marcador dentro do prazo, ou seja interrompida antes de completar BIOS/UEFI/Secure Boot, permanece inconclusiva e não deve ser contabilizada como aprovação. A ausência do marcador precisa ser acompanhada dos logs e capturas de cada modo; o job possui um timeout separado para que a etapa de upload dos diagnósticos ainda possa executar.

## Procedimento de teste no computador físico

1. Baixe o artefato `blackstar-linux-base-amd64-experimental` e extraia a ISO e o arquivo `SHA256SUMS`.
2. No Windows PowerShell, calcule o hash:
   ```powershell
   (Get-FileHash .\blackstar-linux-base-amd64-experimental.iso -Algorithm SHA256).Hash
   Get-Content .\SHA256SUMS
   ```
   Compare os 64 caracteres do hash calculado com o valor listado no arquivo. Não teste uma ISO cujo hash não corresponda.
3. Grave a ISO em um pendrive usando uma ferramenta de gravação de imagens e inicialize o computador pelo USB. Não escolha instalação em disco; a imagem atual é live e não inclui instalador gráfico.
4. Teste primeiro o modo de firmware que você usa normalmente. Registre se iniciou em UEFI, BIOS/Legacy (se disponível) e com Secure Boot ativado (se aplicável).
5. Aguarde a tela de login/desktop e teste a sessão live. Não considere apenas o menu de boot como inicialização concluída.
6. Faça os testes da lista abaixo e registre falhas, mensagens e comportamento observado.

## Checklist físico da ISO

- [ ] Hash SHA-256 da ISO confere com `SHA256SUMS`.
- [ ] Inicializa pelo pendrive em UEFI no computador de referência.
- [ ] Inicializa em BIOS/Legacy, caso o computador ofereça esse modo.
- [ ] Inicializa com Secure Boot ativado, caso seja compatível e esteja habilitado no firmware.
- [ ] SDDM aparece sem tela preta ou ciclo de login.
- [ ] KDE Plasma abre e permanece estável durante uso normal.
- [ ] Resolução, monitor e aceleração gráfica funcionam.
- [ ] Teclado, mouse, USB e dispositivos de armazenamento são reconhecidos.
- [ ] Ethernet e Wi-Fi conectam à rede.
- [ ] Áudio de saída e microfone funcionam.
- [ ] Navegador e aplicativos incluídos abrem normalmente.
- [ ] Reinicialização e desligamento funcionam.
- [ ] Suspensão/retomada testadas, se aplicável.
- [ ] Ferramentas de diagnóstico incluídas executadas e relatórios revisados.

Não execute instalação em disco com o artefato base de perfil `none`: ele não inclui o instalador. O perfil Calamares é um artefato separado e experimental, descrito em `INSTALLER-PROTOTYPE.md`. Não marque itens como aprovados por causa de um teste em VM ou em outro computador.

## Testar o protótipo do instalador

O perfil `calamares` é opcional e experimental. Ele não está presente na ISO normal. Para gerar a imagem separada, execute manualmente **Build base ISO (experimental)** na branch `main` e escolha `calamares`. O CI verifica somente o boot BIOS/UEFI/Secure Boot; isso **não** comprova que o instalador consegue concluir uma instalação.

A validação funcional e a instalação desta ISO devem ser feitas manualmente no hardware físico de teste, conforme o plano do projeto. O QEMU/CI continua limitado ao smoke test de inicialização da mídia live; não é necessário criar testes virtuais adicionais de instalação.

**Proteção obrigatória dos dados:** não instale no disco que contém o sistema de uso diário do ThinkPad T495 nem em qualquer disco com dados que devam ser preservados. Use um SSD/HDD separado, dedicado ao teste, com pelo menos 40 GiB e sem dados importantes. Faça backup dos dados que existirem nele. Sempre que possível, desligue o computador e desconecte temporariamente o disco do sistema diário antes de iniciar o instalador. Se não for possível isolar o disco de uso diário, não prossiga com a instalação até conseguir um alvo de teste inequivocamente separado.

Antes de confirmar o particionamento, confira no Calamares o modelo e a capacidade do disco selecionado. Se aparecer mais de um disco e houver qualquer dúvida sobre o destino, cancele sem aplicar alterações. Nesta primeira rodada, use UEFI/GPT e o particionamento automático somente no disco de teste. Não testar instalação ao lado do Windows, criptografia ou particionamento manual nesta etapa. Uma VM com disco virtual descartável de pelo menos 40 GiB pode ser usada como pré-verificação opcional, sem discos físicos do host conectados, mas não substitui a validação física prevista para o projeto.

Checklist exclusivo do protótipo:
- [ ] O atalho **Instalar BLACKSTAR (protótipo)** aparece no menu KDE.
- [ ] O Calamares abre e identifica o disco físico dedicado ao teste.
- [ ] O idioma, teclado, fuso horário e criação de usuário podem ser configurados.
- [ ] O instalador apresenta como destino somente o disco de teste previamente identificado.
- [ ] A instalação em disco de teste GPT/UEFI termina sem erro.
- [ ] O sistema instalado inicia novamente em UEFI.
- [ ] O KDE Plasma e o login funcionam no sistema instalado.
- [ ] Discover, rede, áudio e atualização APT funcionam no sistema instalado.
- [ ] Não há fontes APT duplicadas nem erros de assinatura.
- [ ] `systemd-timesyncd` fica ativo após conectar à rede e `timedatectl` informa `System clock synchronized: yes`.
- [ ] Os logs do Calamares e os erros do primeiro boot são revisados.
- [ ] BIOS/Legacy e Secure Boot pós-instalação são avaliados separadamente somente se fizerem parte do escopo e houver hardware apropriado.

Ainda não testar instalação ao lado do Windows nem criptografia até o primeiro ciclo simples de instalação/boot ser aprovado. Para qualquer teste posterior de coexistência, use uma VM exclusiva com snapshot e um Windows virtual descartável. A configuração/branding atual do Calamares vem do pacote oficial Debian; a identidade gráfica final do BLACKSTAR e a revisão de todos os módulos continuam pendentes.

## Diagnóstico disponível na sessão live

O procedimento separado para o protótipo opcional do instalador está em [INSTALLER-PROTOTYPE.md](INSTALLER-PROTOTYPE.md). A validação do boot da ISO não equivale à validação da instalação em disco virtual.

A ISO inclui os comandos `blackstar-test`, `blackstar-hw-audit` e `blackstar-mr9a-audit`. Eles auxiliam na coleta de informações, mas os relatórios precisam ser revisados antes de compartilhar para evitar divulgar dados pessoais ou identificadores do hardware.

O menu KDE também inclui **BLACKSTAR — Relatar um problema**. Ele pergunta onde/quando ocorreu a falha, coleta journal do sistema/kernel/sessão, serviços com falha, metadados de coredumps e inventário limitado de hardware/pacotes. O resultado é um `.tar.gz` em `~/.local/share/blackstar/bug-reports/`. O pacote usa o redator de privacidade e permissões restritas; revise-o antes de anexar manualmente à issue do GitHub. O aplicativo não envia relatórios automaticamente. Consulte [BUG-REPORTING.md](BUG-REPORTING.md).

## Evidências obrigatórias

Para cada ISO testada, registrar:
- Commit, número/link da execução do GitHub Actions e versão/hash da ISO.
- Data, modelo de CPU/GPU, placa-mãe e versão do firmware.
- Modo de inicialização (UEFI/BIOS) e estado do Secure Boot.
- Estado: pendente, aprovado, reprovado ou não aplicável.
- Procedimento, resultado e observações.
- Logs ou relatórios relevantes, com dados pessoais removidos.

## Testes posteriores à fase live

Instalação, atualização do sistema instalado, recuperação, estabilidade prolongada, benchmarks, Steam/Proton e compatibilidade com outros computadores continuam pendentes até existir o escopo correspondente e evidência física. A ausência de teste não deve ser descrita como aprovação.
