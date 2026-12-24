# ADR 0003: Base e arquitetura provisórias

- **Estado:** Aceito provisoriamente
- **Data:** 2026-12-18
- **Decisão:** Debian 13 Trixie amd64 como base inicial de prototipagem; decisão final condicionada a validação.

## Contexto

O projeto precisa equilibrar desempenho, compatibilidade, segurança, automação de ISO e capacidade de manutenção por uma equipe pequena. A escolha de base não pode depender apenas da versão mais recente do kernel ou de benchmarks isolados.

## Decisão

1. Continuar o protótipo principal em Debian 13.
2. Usar repositórios oficiais Debian como padrão.
3. Avaliar backports apenas para componentes selecionados, com testes de integração.
4. Construir protótipos Ubuntu LTS e Fedora KDE para comparação, sem criar duas linhas de produção.
5. Tratar openSUSE Tumbleweed e Fedora Atomic/Bazzite como referências técnicas.
6. Manter uma base comum para Universal e Performance.
7. Após a ISO mínima passar pelos portões de build, checksum e boot em BIOS/UEFI, avançar com KDE Plasma em um manifesto de pacotes separado.
8. Não declarar desempenho superior sem benchmarks reproduzíveis.

## Motivos

Debian oferece uma combinação adequada de APT, ciclo previsível, ferramentas de imagem e flexibilidade para selecionar componentes. Backports podem atualizar componentes específicos, mas não substituem testes nem garantem integração equivalente à suite Stable.

Ubuntu LTS merece protótipo por seu ciclo de suporte e ecossistema. Fedora KDE merece protótipo por sua stack mais recente. Nenhuma dessas características, isoladamente, prova superioridade global.

## Consequências

- O pipeline e a documentação devem identificar claramente a ISO como experimental.
- Será necessária uma matriz de versões para kernel, Mesa, firmware e desktop.
- A equipe assume a responsabilidade de validar atualizações selecionadas.
- A decisão pode ser substituída se os protótipos demonstrarem vantagem material e sustentável.

## Condições para revisão

Revisar esta ADR após:
- ISO Debian iniciar em VM UEFI.
- Protótipos comparáveis Ubuntu e Fedora serem construídos.
- Testes de instalação e atualização serem executados.
- Testes físicos de RX 6600 serem registrados.
- Custos de manutenção e segurança serem avaliados.
