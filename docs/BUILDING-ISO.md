# ISO live experimental

## Escopo
A imagem live amd64 é baseada em Debian 13 Trixie e integra KDE Plasma pelo pacote de tarefas oficial `task-kde-desktop`, com SDDM, Plasma Workspace/Desktop, KWin Wayland e Xorg. A sessão live configura o usuário temporário `blackstar`, pt-BR, teclado brasileiro ABNT2, autologin SDDM para a sessão Wayland `plasma.desktop` e o KDE Plasma Welcome Center. A imagem continua experimental; Calamares ainda não foi integrado e não há instalador gráfico disponível.

## Build pelo GitHub Actions
1. Abra Actions.
2. Selecione **Build base ISO (experimental)**.
3. Clique em **Run workflow** na branch principal, ou aguarde o push de alterações relevantes em `main`.
4. Baixe o artefato blackstar-linux-base-amd64-experimental.
5. Confira o SHA-256 com SHA256SUMS.

O job que constrói a ISO executa `live-build`, `debootstrap` e um chroot com privilégios; por isso ele é restrito à branch `main`. Uma execução manual em uma branch de PR não constrói nada. Para testar alterações no inspetor/QEMU antes do merge, informe o ID de uma execução anterior que já tenha produzido o artefato ISO no campo `source_run_id`. Nesse caso, somente o job de inspeção/boot baixa e testa a ISO existente, sem executar o script de build da branch nem montar um chroot privilegiado. O campo `qemu_smp` controla os processadores virtuais em execuções manuais de diagnóstico nas branches: `1` é o padrão para isolar diferenças de paralelismo e `4` permite comparação. Em `main`, o workflow força quatro vCPUs, independentemente da entrada, para impedir que um teste reduzido seja confundido com a validação normal. Um resultado com uma vCPU é apenas diagnóstico.

O workflow também verifica a configuração de autologin do SDDM para `blackstar`/`plasma.desktop`, bem como no manifesto dpkg do SquashFS a presença de `task-kde-desktop`, `sddm`, `plasma-workspace`, `plasma-desktop`, `plasma-discover`, `plasma-welcome`, `packagekit`, `user-setup`, `locales`, `keyboard-configuration`, `console-setup`, os pacotes de interface/ajuda/dicionários pt-BR do Firefox e LibreOffice, Firefox ESR, LibreOffice Writer/Calc/Impress, Dolphin, Okular, Ark, Gwenview, Spectacle, VLC, firmware AMD/rede e os comandos de auditoria incluídos. A inspeção confirma a sessão Wayland `plasma.desktop` e o atalho `BLACKSTAR - INICIAR AQUI` no perfil do usuário live. A inclusão dos pacotes de localização não substitui o teste visual dos aplicativos numa sessão Plasma. O Discover é o centro gráfico inicial para o catálogo Debian via PackageKit/APT; nenhuma origem Flatpak de terceiros é ativada automaticamente.

Os padrões do usuário live, idioma pt-BR e teclado ABNT2/PC105 são definidos em `build/includes.chroot/etc/live/config.conf.d/blackstar.conf`, lidos pelo `live-config`; por isso não precisam ser repetidos na linha do GRUB. A linha padrão mantém apenas `boot=live components console=tty0 console=ttyS0,115200n8`: o console local preserva mensagens de recuperação e o serial alimenta os logs dos testes QEMU. Foram retirados os parâmetros de diagnóstico e os ajustes de usuário/locale/teclado da linha do kernel. O workflow verifica os cinco valores no SquashFS antes do boot. A validação obrigatória no QEMU cobre firmware, boot, `live-config` e inicialização do SDDM; as capturas do Plasma são um diagnóstico adicional separado. Três capturas consecutivas podem indicar que a tela virtual permaneceu estável, mas um erro de `llvmpipe`, `QSGRenderThread` ou Qt/QML torna o resultado **inconclusivo**, nunca aprovado. A sessão Plasma da ISO atual precisa de validação em hardware físico; o QEMU não substitui esse teste.

O teste QEMU usa o adaptador VGA padrão, em vez do adaptador virtio. Existe um problema reportado na combinação KWin/Wayland, llvmpipe e vídeo virtio em QEMU (https://bugs.kde.org/show_bug.cgi?id=519914). Mesmo com VGA padrão, os resultados gráficos não são prova de falha ou de sucesso em hardware físico: se houver falha de llvmpipe/Qt/QML, o workflow marca o diagnóstico como inconclusivo e preserva logs/capturas. Falha de boot ou ausência do SDDM continua bloqueando a validação; falha gráfica sem erro conhecido do renderizador também permanece registrada como falha. A sessão atual só será considerada validada após teste interativo em PC físico.

A inspeção automatizada também extrai a imagem EFI El Torito, verifica a presença de assinaturas Authenticode nos carregadores `BOOTX64.EFI` e `GRUBX64.EFI` com `sbverify`, e tenta iniciar a ISO em QEMU/OVMF com Secure Boot ativo (firmware `OVMF_CODE_4M.ms.fd` e variáveis `OVMF_VARS_4M.ms.fd` com chaves Microsoft provisionadas). O teste usa Q35 com SMM e pflash protegido. Quando aprovado, o resultado comprova a cadeia de boot no ambiente virtual configurado; não substitui teste de Secure Boot em firmware físico.

## Diagnóstico de rede e APT
O workflow registra a configuração DNS do runner e do chroot e testa por HTTPS o caminho exato do índice `trixie-security`. O arquivo principal usa `https://deb.debian.org/debian/`; o índice de segurança usa `https://cloudfront.debian.net/debian-security/`, o CDN Debian via CloudFront que publica conteúdo de segurança originado em `security.debian.org`. Essa rota alternativa é documentada pelo Debian e mantém HTTPS. O APT recebe explicitamente `Acquire::https::CAInfo=/etc/ssl/certs/ca-certificates.crt` no bootstrap e nas chamadas internas do live-build. O script executa `lb bootstrap` primeiro, copia o bundle atualizado para o chroot gerado e para `cache/bootstrap` quando disponível, confere os arquivos e só então inicia `lb chroot`, `lb installer`, `lb binary` e `lb source`. Isso prepara tanto o primeiro APT interno quanto o chroot externo recriado na fase binary. A validação do certificado do servidor (peer e hostname) e as assinaturas dos metadados/pacotes continuam obrigatórias; nenhuma opção de TLS ou assinatura é relaxada. A atualização APT usa tentativas adicionais, timeout explícito, IPv4 forçado e `APT::Update::Error-Mode=any`; índices incompletos reprovam o build. O hostname CloudFront e o uso de HTTPS são conferidos na configuração live-build e nas fontes APT geradas no chroot e no SquashFS. Em caso de falha, consulte `bootstrap-and-build.log` e `build-base.log` no artefato de diagnóstico. Referência: [Debian Mirrors via CloudFront](https://cloudfront.debian.net/), que documenta o caminho HTTPS `/debian-security/` como cache de `security.debian.org`.

Mensagens `Ign:` isoladas não identificam a causa. O diagnóstico deve considerar a mensagem final `Err:` ou `Failed to fetch`. Não desabilite a verificação de assinaturas nem substitua o repositório oficial de segurança como workaround.

## Conteúdo
Debian Live, live-boot/live-config, NetworkManager, utilitários básicos, firmware AMD, Mesa/RADV, KDE Plasma com SDDM, Wayland e Xorg, e KDE Discover para gerenciamento gráfico de software.

## Segurança
O repositório de segurança Debian permanece habilitado por `--security true`, com verificação de assinaturas APT. O script confere a configuração gerada e exige tanto `trixie-security` quanto o hostname `cloudfront.debian.net/debian-security` no chroot e nas fontes APT extraídas do filesystem live. Se a suite estiver ausente, o build falha e nenhum artefato ISO é publicado. A validação real depende do resultado do workflow. A existência de um checksum não prova que a imagem seja segura nem inicializável.

## Perfis e auditoria de hardware
Consulte `docs/HARDWARE-OPTIMIZATION.md` para auditar CPU/GPU/RAM e executar os perfis Universal ou Performance. O perfil Performance é opt-in e não força overclock, undervolt ou parâmetros de kernel. Os benchmarks precisam ser executados no hardware de referência; runners GitHub não representam o Xeon/RX 6600.

## Teste automático no sistema live
A ISO inclui os comandos `blackstar-test`, `blackstar-hw-audit` e `blackstar-mr9a-audit`, além do atalho **BLACKSTAR Hardware Test** no menu de aplicativos. Execute o comando no terminal ou abra o atalho; o relatório será salvo no diretório pessoal. Consulte `docs/HARDWARE-OPTIMIZATION.md` para a lista de verificações e limitações. A suíte é não destrutiva e não substitui testes físicos de áudio, suspensão/retomada, estabilidade prolongada ou desempenho em jogos.

## Ainda não incluído ou não validado
Instalador gráfico e instalação em disco, testes físicos de GPU/áudio/suspensão e perfil Performance. O boot gráfico passa a ser verificado separadamente na etapa QEMU por meio de captura de tela e OCR do atalho de boas-vindas; isso não substitui um teste físico.

## Critérios de aceite
- [ ] Workflow termina com sucesso.
- [ ] Atualização dos índices Debian e repositório de segurança funciona.
- [ ] ISO e SHA256SUMS são publicados.
- [ ] Hash confere após download.
- [ ] Pacotes KDE obrigatórios estão instalados no SquashFS.
- [ ] ISO inicia em VM BIOS e UEFI e alcança userspace.
- [ ] Sessão Plasma Wayland inicia e permite interação.
- [ ] Sessão X11 é avaliada para compatibilidade.
- [ ] Boot BIOS legado é testado ou explicitamente declarado não suportado.
- [ ] Rede e armazenamento são detectados.
- [ ] Logs são revisados antes da próxima etapa.

## Build manual
Instale live-build, debootstrap, xorriso e squashfs-tools em Debian compatível e execute:

    sudo bash scripts/build-base-iso.sh

A imagem é experimental até passar por todos os testes aplicáveis da matriz de validação (docs/VALIDATION-MATRIX.md).
