# Processo de release

## Estado

Não há release estável validada. A ISO-base permanece experimental e não deve ser anunciada como pronta para uso geral. Consulte [KNOWN-ISSUES.md](KNOWN-ISSUES.md) para limitações, lacunas de validação e instruções de reporte; o [CHANGELOG.md](../CHANGELOG.md) registra as mudanças implementadas.

## Portões obrigatórios

- [ ] Base e escopo da versão aprovados.
- [ ] Repositórios APT, incluindo segurança, verificados.
- [ ] Build concluído a partir de commit identificado.
- [ ] ISO inicializa em VM UEFI.
- [ ] BIOS legado testado ou explicitamente não suportado.
- [ ] Integridade SHA-256 conferida.
- [ ] Instalação e primeiro boot validados, quando houver instalador.
- [ ] Atualização e recuperação testadas.
- [ ] Testes de hardware aplicáveis concluídos.
- [ ] Vulnerabilidades críticas e regressões bloqueadoras resolvidas.
- [ ] Licença do código próprio aprovada; inventário da ISO final, avisos de terceiros e revisão de marcas concluídos conforme [LICENSING-AND-TRADEMARKS.md](LICENSING-AND-TRADEMARKS.md).
- [ ] Notas de versão, requisitos e problemas conhecidos publicados.
- [ ] Artefato assinado, quando a política de assinatura estiver definida.

## Integridade e política de assinatura

### Checksums

- O build experimental gera `build-output/SHA256SUMS` com SHA-256 da ISO.
- O workflow de inspeção executa `sha256sum --check SHA256SUMS` antes de inspecionar ou inicializar a imagem.
- Publicar o arquivo `SHA256SUMS` junto da ISO; registrar o SHA do commit, execução do workflow e identificador do artefato.
- Após baixar a ISO, o destinatário deve executar `sha256sum --check SHA256SUMS` no mesmo diretório. Um checksum baixado pelo mesmo canal da ISO detecta corrupção acidental, mas sozinho não autentica o publicador.

### Assinatura OpenPGP (política definida; assinatura ainda não habilitada)

- Usar assinatura OpenPGP destacada, `SHA256SUMS.asc`, sobre o arquivo `SHA256SUMS`.
- A chave privada de release deve permanecer offline ou em dispositivo criptográfico sob controle dos mantenedores autorizados. Nunca armazenar chave privada, passphrase ou backup secreto no repositório, workflow, artefato ou issue.
- Publicar a chave pública e seu fingerprint completo por canal independente do download dos artefatos; registrar fingerprint, algoritmo, responsável e data de rotação neste documento antes da primeira release assinada.
- A assinatura só pode ser produzida após aprovação dos portões de release e revisão do commit/tag correspondente. Não assinar builds experimentais ou commits não aprovados.
- Comandos de referência, executados em ambiente seguro pelo mantenedor autorizado:

```bash
gpg --armor --detach-sign --output SHA256SUMS.asc SHA256SUMS
gpg --verify SHA256SUMS.asc SHA256SUMS
sha256sum --check SHA256SUMS
```

- O consumidor deve validar primeiro a assinatura com uma cópia confiável da chave pública e conferir o fingerprint por canal independente; só então confiar no checksum e verificar a ISO.
- Não criar nem inventar uma chave nesta PR. Até que uma chave de release seja criada, revisada e publicada com fingerprint independente, artefatos permanecem **não assinados** e nenhuma release estável pode ser anunciada.

## Publicação

1. Criar tag a partir do commit aprovado.
2. Executar pipeline de release e revisar logs.
3. Gerar checksum e assinatura conforme política aprovada.
4. Publicar artefatos e notas no GitHub Releases.
5. Preservar links de build, commit e evidências.
6. Monitorar problemas reportados e atualizar errata.

Um workflow verde isoladamente não autoriza uma release estável. Os portões aplicáveis da matriz de validação precisam estar aprovados.
