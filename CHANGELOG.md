# Changelog

## Unreleased

### Adicionado
- Auditor somente leitura para diagnóstico da plataforma Machinist MR9A PRO V1.2 e documentação dos limites de hardware.
- Inventário de pacotes instalados e cobertura dos arquivos Debian `copyright`, com relatórios JSON/CSV e integração ao artefato de build.
- Política documentada de licenças, marcas, checksums e assinatura OpenPGP.

### Validação e limitações
- Os verificadores estáticos e testes sintéticos cobrem partes da configuração e dos scripts; não substituem execução do workflow, inspeção de uma ISO recém-gerada nem testes físicos.
- Consulte [limitações e problemas conhecidos](docs/KNOWN-ISSUES.md) antes de testar ou redistribuir o protótipo.
- A licença do código próprio, inventário real da ISO, revisão humana de licenças, chave/assinatura de release e validação física permanecem pendentes.
