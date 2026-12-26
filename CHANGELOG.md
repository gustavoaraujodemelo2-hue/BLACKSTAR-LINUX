# Changelog

## Unreleased
- Rebatiza a distribuição como BRASIL Linux; adiciona identidade `brasil-release` preservando a base Debian.
- Atualiza os rótulos da ISO, nomes dos aplicativos e textos de diagnóstico para BRASIL.
- Restringe o build privilegiado da ISO a main; checkout do CI não persiste credenciais Git.
- Aplica política APT estrita às chamadas internas do live-build.
- Inclui microcódigo AMD e firmware Intel/Realtek de rede na imagem live.
- Inclui auditoria geral de hardware na ISO e fortalece criação privada de relatórios.
- Criado planejamento mestre e documentação técnica.
- Adicionado scaffold inicial para Debian Live Build e GitHub Actions.
