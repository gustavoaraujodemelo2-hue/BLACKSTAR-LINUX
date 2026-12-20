# Revisão de licenças e marcas

**Estado: revisão de escopo concluída; decisão de licença do projeto ainda pendente.**

Esta revisão é documental e estática, baseada nos arquivos versionados e nos manifestos de pacotes desta branch. Ela não é parecer jurídico, auditoria completa de dependências transitivas nem autorização para redistribuir conteúdo de terceiros.

## 1. Código e documentação próprios

- O repositório não contém atualmente uma licença raiz aprovada que conceda direitos de uso, cópia, modificação ou redistribuição do projeto.
- `LICENSE-DECISION.md` registra que a licença do projeto ainda não foi escolhida.
- Não presumir que ausência de arquivo LICENSE significa domínio público ou licença permissiva.
- Antes de uma distribuição pública, o titular dos direitos deve aprovar a licença do código próprio e esclarecer separadamente a licença de documentação, artwork, temas, ícones e outros assets.
- Não adicionar cabeçalhos SPDX ou arquivos LICENSE com uma licença presumida sem decisão explícita do titular.

## 2. Componentes Debian e terceiros

Os manifestos atualmente versionados incluem componentes Debian, KDE Plasma, systemd, NetworkManager, Mesa/AMDGPU userspace, firmware e utilitários. Cada pacote e dependência transitiva mantém seus próprios termos e avisos.

- A base Debian não transfere uma licença única para a distribuição BLACKSTAR LINUX.
- Antes de cada release, gerar inventário a partir do estado efetivamente instalado na ISO (por exemplo, `dpkg-query`) e coletar os arquivos `copyright` disponibilizados em `/usr/share/doc/*/copyright`.
- Preservar avisos de copyright, textos de licença e obrigações de redistribuição correspondentes aos pacotes efetivamente incluídos.
- Identificar separadamente firmware não livre, fontes, codecs, temas, ícones e assets adicionados fora dos pacotes Debian.
- Esta revisão não afirma que todos os pacotes ou arquivos de copyright foram inspecionados: a ISO final ainda precisa ser construída e inventariada.

## 3. Marcas e nomes

- `BLACKSTAR LINUX` é usado como nome do projeto; esta revisão não confirma disponibilidade, registro, titularidade ou autorização de marca.
- Debian, Debian 13/Trixie, KDE Plasma, GitHub Actions, AMD, Radeon, Machinist e outros nomes de fabricantes/projetos são referências nominativas a produtos, plataformas ou tecnologias.
- Não usar logotipos, marcas gráficas, trade dress ou linguagem que sugira endosso, certificação ou afiliação oficial sem autorização.
- Não afirmar que BLACKSTAR LINUX é uma edição oficial Debian, KDE, AMD ou Machinist.
- Antes da primeira distribuição pública, o mantenedor deve pesquisar conflitos de nome e obter revisão apropriada para o uso do nome BLACKSTAR LINUX nos territórios de distribuição pretendidos.

## 4. Portões obrigatórios antes de distribuição pública

- [ ] Titular aprova a licença do código próprio e, se necessário, licença separada da documentação/assets.
- [ ] Inventário de pacotes da ISO final e avisos de copyright/licenças são gerados e revisados.
- [ ] Firmware, fontes, temas, ícones, imagens e assets adicionais têm origem e termos documentados.
- [ ] Avisos obrigatórios e textos de licença são incluídos na imagem e no pacote de release.
- [ ] Uso do nome e identidade visual BLACKSTAR LINUX passa por busca de conflitos e aprovação do mantenedor.
- [ ] Materiais de divulgação deixam claro que o projeto é independente e não endossado pelos projetos/fabricantes citados, quando aplicável.

## 5. Critério desta revisão

A checklist de revisão estática de licenças e marcas pode ser considerada concluída porque o escopo, as lacunas e os bloqueios foram identificados e documentados. Isso **não** significa que a licença foi escolhida, que todas as licenças de dependências foram auditadas ou que o nome foi liberado para uso comercial. Os portões acima continuam bloqueando a primeira distribuição pública.


## Inventário automatizado da imagem

O build experimental extrai do SquashFS o banco de pacotes `/var/lib/dpkg/status` e os diretórios de documentação, então executa `scripts/generate-license-inventory.py`. O relatório JSON/CSV/resumo em `build-output/license-inventory/` cobre pacotes instalados (inclusive dependências transitivas) e indica se o caminho convencional `/usr/share/doc/<pacote>/copyright` está presente. Arquivos regulares recebem hash SHA-256 para rastreabilidade.

O relatório é uma ferramenta de descoberta e cobertura, não uma classificação jurídica. Arquivos ausentes exigem investigação manual; arquivos presentes ainda precisam ser lidos e relacionados aos componentes efetivamente redistribuídos. A revisão deve considerar também firmware, fontes, temas, ícones, assets incorporados, avisos e licenças de componentes. Só uma execução sobre a ISO final, seguida de revisão humana e resolução documentada das pendências, pode satisfazer o portão de licenças da release.
