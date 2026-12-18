# Primeira ISO experimental

## Escopo
A primeira imagem é uma ISO live base amd64 baseada em Debian 13 Trixie. Ela valida o pipeline de build e boot; ainda não é a edição final com KDE Plasma ou instalador gráfico.

## Build pelo GitHub Actions
1. Abra Actions.
2. Selecione **Build base ISO (experimental)**.
3. Clique em **Run workflow** na branch main.
4. Aguarde a conclusão.
5. Baixe o artefato `blackstar-linux-base-amd64-experimental`.
6. Confira o SHA-256 com `SHA256SUMS`.

## Conteúdo previsto
Debian Live, live-boot/live-config, NetworkManager, utilitários básicos, firmware AMD e componentes Mesa/RADV para iniciar a validação da RX 6600.

## Ainda não incluído
KDE Plasma, instalador gráfico, perfil Performance ou ajustes de kernel específicos.

## Critérios de aceite
- [ ] Workflow termina com sucesso.
- [ ] ISO e SHA256SUMS são publicados.
- [ ] Hash confere após download.
- [ ] ISO inicia em VM UEFI.
- [ ] Rede e armazenamento são detectados.
- [ ] Logs são revisados antes da próxima etapa.

## Build manual
Instale live-build, debootstrap, xorriso e squashfs-tools em Debian compatível e execute:

```bash
sudo bash scripts/build-base-iso.sh
```
