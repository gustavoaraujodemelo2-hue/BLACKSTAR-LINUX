# Primeira ISO experimental

## Escopo
A primeira imagem é uma ISO live base amd64 baseada em Debian 13 Trixie. Ela valida a cadeia de construção e ainda não é a edição final com KDE Plasma ou instalador gráfico.

## Build pelo GitHub Actions
1. Abra Actions.
2. Selecione **Build base ISO (experimental)**.
3. Clique em **Run workflow** na branch principal.
4. Aguarde a conclusão.
5. Baixe o artefato blackstar-linux-base-amd64-experimental.
6. Confira o SHA-256 com SHA256SUMS.

## Diagnóstico de rede e APT
O workflow registra a configuração DNS do runner e do chroot, tenta resolver os hosts Debian e executa uma sondagem HTTPS. A atualização APT usa tentativas adicionais, timeout explícito e IPv4 forçado para reduzir falhas transitórias de conectividade. Em caso de falha, consulte `bootstrap-and-build.log` e `build-base.log` no artefato de diagnóstico.

Mensagens `Ign:` isoladas não identificam a causa. O diagnóstico deve considerar a mensagem final `Err:` ou `Failed to fetch`. Não desabilite a verificação de assinaturas nem substitua o repositório oficial de segurança como workaround.

## Conteúdo previsto
Debian Live, live-boot/live-config, NetworkManager, utilitários básicos, firmware AMD e componentes Mesa/RADV para iniciar a validação da RX 6600.

## Segurança
O repositório de segurança Debian permanece habilitado por `--security true`, com verificação de assinaturas APT. O script confere a configuração gerada e procura `trixie-security` tanto no chroot quanto nas fontes APT extraídas do filesystem live. Se a suite estiver ausente, o build falha e nenhum artefato ISO é publicado. A validação real depende do resultado do workflow. A existência de um checksum não prova que a imagem seja segura nem inicializável.

## Ainda não incluído
KDE Plasma, instalador gráfico, perfil Performance ou ajustes de kernel específicos.

## Critérios de aceite
- [ ] Workflow termina com sucesso.
- [ ] Atualização dos índices Debian e repositório de segurança funciona.
- [ ] ISO e SHA256SUMS são publicados.
- [ ] Hash confere após download.
- [ ] ISO inicia em VM UEFI.
- [ ] Boot BIOS legado é testado ou explicitamente declarado não suportado.
- [ ] Rede e armazenamento são detectados.
- [ ] Logs são revisados antes da próxima etapa.

## Build manual
Instale live-build, debootstrap, xorriso e squashfs-tools em Debian compatível e execute:

    sudo bash scripts/build-base-iso.sh

A imagem é experimental até passar por todos os testes aplicáveis da matriz de validação (docs/VALIDATION-MATRIX.md).
