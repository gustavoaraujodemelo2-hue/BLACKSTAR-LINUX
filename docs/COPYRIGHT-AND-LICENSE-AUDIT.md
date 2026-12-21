# Auditoria de copyright e licenciamento

**Data da revisão original:** 20 de dezembro de 2026  
**Commit examinado originalmente:** `26c1d199ddced7343dd3b32a6101d4997da54037`  
**Escopo original:** árvore versionada no commit acima. Em 21 de dezembro de 2026, a auditoria estrutural da branch principal contou 61 arquivos versionados; portanto, este inventário de 48 arquivos é um snapshot histórico e não cobre toda a árvore atual.

## Resultado executivo

A decisão publicada pelo projeto declara `GPL-3.0-or-later` para materiais originais sob controle do projeto. O arquivo raiz `LICENSE` contém o texto integral da GNU GPL versão 3. A exceção "or later" é a escolha de licenciamento do material do projeto, documentada em `LICENSE-DECISION.md` e no README; ela não é inferida apenas pelo texto padronizado da licença.

O GitHub atualmente retorna `GPL-3.0` no campo automático de licença do repositório. Isso ocorre porque o GitHub usa o Licensee para comparar o conteúdo do arquivo `LICENSE` com textos de licenças conhecidas. A documentação da API explica que essa detecção não considera declarações em outros documentos. Portanto, o campo é um resultado automatizado de reconhecimento do texto, não um seletor de licença que substitui a decisão expressa do projeto. A escolha declarada para os materiais abrangidos continua sendo `GPL-3.0-or-later`.

Referências:
- [GitHub REST API — Licenses](https://docs.github.com/en/rest/licenses/licenses)
- [SPDX — GPL-3.0-or-later](https://spdx.org/licenses/GPL-3.0-or-later.html)
- [SPDX — como declarar licenças GNU](https://spdx.dev/learn/handling-license-info/)

## Verificação de avisos no repositório

A árvore examinada originalmente continha 48 arquivos versionados no commit histórico indicado acima. A busca por avisos explícitos de copyright e identificadores SPDX foi aplicada aos scripts, workflows, lançadores de desktop e manifests de pacotes. Nesses grupos examinados, não foram encontrados cabeçalhos `SPDX-License-Identifier` nem avisos de copyright próprios.

Isso é uma observação sobre os avisos encontrados, não uma conclusão de que todos os arquivos foram escritos exclusivamente pelo mantenedor ou de que não existem trechos derivados de terceiros. A busca textual não substitui análise de proveniência, histórico completo, dependências e conteúdo de cada arquivo.

| Grupo | Caminhos examinados | Situação |
|---|---|---|
| Scripts e testes | `scripts/**` | Sem cabeçalhos de copyright/SPDX detectados na varredura; confirmar autoria, origem e titulares antes de adicionar avisos. |
| Workflows | `.github/workflows/**` | Sem cabeçalhos de copyright/SPDX detectados; conferir ações externas e trechos adaptados. |
| Build e pacotes | `build/**`, `Makefile` | Separar configuração original de nomes/listas e conteúdo proveniente de projetos terceiros. |
| Documentação e templates | `README.md`, `docs/**`, `.github/**`, `ROADMAP.md`, `CHANGELOG.md` | Fazer revisão de autoria, citações, imagens e material adaptado; não atribuir titularidade por inferência. |
| Licença | `LICENSE` | O texto padrão identifica a Free Software Foundation como titular do copyright do documento da licença; isso não a torna titular do código do BLACKSTAR-LINUX. |

## Titularidade: o que ainda precisa de confirmação

O histórico do Git registra autores e committer de mudanças, mas esses metadados, por si só, não demonstram quem detém os direitos autorais, se houve cessão, contribuição sob contrato, adaptação de código ou autorização de terceiros. O nome da conta GitHub e a administração do repositório também não são prova suficiente de titularidade.

Por essa razão, este documento **não inventa nomes, anos ou titulares** e não adiciona avisos de copyright em massa. Antes de declarar a revisão de titularidade concluída, o responsável pelo projeto deve verificar, por arquivo ou grupo homogêneo:

1. quem criou o material e em que período;
2. se houve cópia ou adaptação de código, texto, imagem, tema, ícone ou configuração de terceiros;
3. quem detém os direitos e se existe autorização para publicar sob `GPL-3.0-or-later`;
4. se o arquivo precisa preservar aviso, licença ou atribuição própria;
5. qual aviso de copyright e identificador SPDX devem ser incluídos, quando aplicável.

## Regras para contribuições futuras

- Toda contribuição deve indicar origem e licença de qualquer material de terceiros incluído ou adaptado.
- O projeto não deve presumir que uma contribuição pode ser relicenciada apenas porque foi enviada por pull request.
- Quando a titularidade e a autorização estiverem confirmadas, adicionar avisos por arquivo adequados, por exemplo `SPDX-License-Identifier: GPL-3.0-or-later`, juntamente com a informação de copyright correta.
- Não colocar um aviso de copyright do projeto em arquivos do Debian, Linux, firmware, drivers, pacotes, fontes, temas, ícones, imagens ou outros componentes upstream.
- Manter avisos e textos de licenças de terceiros na árvore e na ISO distribuída.

## Critério para liberar uma ISO

Antes de uma distribuição pública, repetir o inventário sobre a árvore atual (61 arquivos na auditoria de 21/12/2026), concluir a proveniência/titularidade, verificar licenças dos componentes realmente empacotados, preparar os fontes correspondentes exigidos para material GPL coberto e preservar avisos de terceiros. A decisão de licenciamento do repositório não constitui auditoria jurídica nem prova, por si só, de conformidade da ISO final.
