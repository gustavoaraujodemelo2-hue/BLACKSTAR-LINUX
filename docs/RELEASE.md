# Processo de release

## Estado

Não há release estável validada. A ISO-base permanece experimental e não deve ser anunciada como pronta para uso geral.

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
- [ ] Licenças, marcas e avisos de terceiros revisados.
- [ ] Notas de versão, requisitos e problemas conhecidos publicados.
- [ ] Artefato assinado, quando a política de assinatura estiver definida.

## Publicação

1. Criar tag a partir do commit aprovado.
2. Executar pipeline de release e revisar logs.
3. Gerar checksum e assinatura conforme política aprovada.
4. Publicar artefatos e notas no GitHub Releases.
5. Preservar links de build, commit e evidências.
6. Monitorar problemas reportados e atualizar errata.

Um workflow verde isoladamente não autoriza uma release estável. Os portões aplicáveis da matriz de validação precisam estar aprovados.
