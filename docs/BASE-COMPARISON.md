# Comparação de bases Linux

## Objetivo

Comparar bases candidatas para a primeira geração do BLACKSTAR LINUX. Esta análise é arquitetural, não um benchmark. Nenhuma distribuição é declarada mais rápida sem testes no mesmo hardware, software e cenário.

## Candidatas

| Base | Pontos fortes para o projeto | Custos e riscos | Papel proposto |
|---|---|---|---|
| Debian Stable | Ciclo previsível, APT, live-build, backports seletivos e amplo ecossistema | Componentes podem exigir backports cuidadosamente integrados; projeto precisa manter testes próprios | Base provisória principal |
| Ubuntu LTS | Ciclo LTS, documentação ampla, HWE e ecossistema de desktop | É necessário acompanhar políticas de suporte por componente/sabor e diferenças de empacotamento | Protótipo comparativo |
| Fedora KDE | Stack recente, integração de desktop e tecnologias Linux atuais | Ciclo de versões mais frequente e maior cadência de migração | Protótipo comparativo |
| openSUSE Tumbleweed | Rolling release testada, snapshots e ferramentas de recuperação | Mudanças frequentes; integração e manutenção contínuas | Referência experimental |
| Fedora Atomic/Bazzite | Atualizações baseadas em imagem, rollback e experiência focada em jogos | Modelo operacional diferente; exige replanejar instalação, extensões e atualização | Referência de arquitetura, não base da primeira versão |

## Critérios ponderados

Pontuar cada protótipo de 1 a 5, anexando evidência. Não atribuir notas apenas por reputação.

| Critério | Peso |
|---|---:|
| Segurança e atualizações previsíveis | 20% |
| Manutenção da derivada e automação de build | 20% |
| Compatibilidade de hardware e drivers | 15% |
| Desempenho medido em aplicações/jogos | 15% |
| Recuperação e atualização | 10% |
| Facilidade de instalação e uso | 10% |
| Tamanho da imagem e consumo de recursos | 5% |
| Qualidade da documentação e ferramentas | 5% |

## Regras para comparação justa

1. Usar o mesmo computador ou VM equivalente.
2. Registrar ISO, commit, data, kernel, Mesa, firmware, desktop e versão do benchmark.
3. Manter resolução, jogo, cena, configurações, Proton e driver iguais sempre que possível.
4. Fazer aquecimento e múltiplas execuções; registrar média, mediana e dispersão.
5. Medir FPS e frametimes (1% low e 0,1% low quando disponíveis), não apenas FPS médio.
6. Registrar temperatura, clocks, consumo e perfil de energia.
7. Não comparar resultados obtidos em versões diferentes de jogos ou benchmarks sem identificar a diferença.
8. Repetir testes após atualizações relevantes.

## Critério de decisão

Debian permanece como base provisória até que uma candidata alternativa demonstre vantagem relevante e repetível sem elevar excessivamente o custo de manutenção. Uma pequena diferença de FPS não justifica, sozinha, uma migração de base.

A decisão final deve ser registrada em docs/decisions/ com resultados e riscos. Até lá, não anunciar o sistema como otimizado ou superior a outra distribuição.
