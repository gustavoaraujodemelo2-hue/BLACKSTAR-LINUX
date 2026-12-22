# Construção do BLACKSTAR LINUX

## Estado atual

O único fluxo de construção tratado como referência para a ISO-base experimental é `.github/workflows/iso-base.yml`, que executa `scripts/build-base-iso.sh`. O fluxo legado foi removido para evitar builds concorrentes com opções diferentes. Use somente o workflow `.github/workflows/iso-base.yml`.

O script-base solicita o repositório de segurança e exige a verificação APT. **Não considerar a imagem apta para distribuição** até a suite `trixie-security` ser confirmada nos sources gerados e o build ser executado com atualização e verificação APT bem-sucedidas.

## Build automatizada

1. Abra a aba **Actions** do repositório.
2. Selecione **Build base ISO (experimental)**.
3. Execute **Run workflow** na branch `main`.
4. Inspecione o log completo, especialmente configuração de fontes APT, atualização de índices e etapa de geração da ISO.
5. Baixe o artefato `blackstar-linux-base-amd64-experimental` apenas se o job concluir.
6. Verifique o SHA-256 usando o arquivo `SHA256SUMS`.
7. Registre o link da execução, commit, resultado e evidências em `docs/VALIDATION-MATRIX.md`.

O upload de um artefato não comprova boot, integridade após download, segurança ou compatibilidade física.

## Build manual

Em ambiente Debian compatível, instale as ferramentas necessárias (`live-build`, `debootstrap`, `xorriso` e `squashfs-tools`) e execute:

```bash
sudo bash scripts/build-base-iso.sh
```

O script cria `build-output/` no repositório. Não execute em diretório com dados importantes sem revisar o script e seus comandos de limpeza.

## Reprodutibilidade

Para cada execução, registrar:
- SHA do commit e branch.
- Data e identificador do workflow.
- Suite e arquitetura.
- Versões de live-build, debootstrap e ferramentas relevantes.
- Fontes APT efetivamente geradas, incluindo a suite de segurança.
- Logs completos, tamanho da ISO e SHA-256.

O artefato registra o inventário exato de pacotes e fontes usados naquela execução. Builds futuras continuam podendo receber atualizações de segurança e, por isso, podem produzir inventários diferentes. Para reproduzir uma execução antiga, use o Debian Snapshot com timestamp e dependências registrados. Não alegar reprodutibilidade binária sem comparação de hashes em builds independentes.

## Critérios de aceite

- [ ] A configuração não desabilita o repositório de segurança.
- [ ] Sources gerados incluem a suite correta `trixie-security`.
- [ ] Atualização dos índices e verificação de assinaturas APT passam.
- [ ] Build termina sem erro.
- [ ] ISO e SHA256SUMS são gerados.
- [ ] SHA-256 confere após download.
- [ ] Boot UEFI é validado em VM.
- [ ] Suporte BIOS é validado ou declarado fora do escopo.
- [ ] Rede e armazenamento são testados.
- [ ] Logs e evidências são registrados na matriz de validação.

Consulte também [STABILITY-POLICY.md](STABILITY-POLICY.md), [TESTING.md](TESTING.md), [VALIDATION-MATRIX.md](VALIDATION-MATRIX.md) e [SECURITY.md](SECURITY.md).
