# Instalador gráfico BLACKSTAR

## Decisão técnica

**Calamares é o candidato escolhido** para o instalador gráfico do BLACKSTAR sobre Debian 13 Trixie.

O pacote `calamares` do Debian Trixie está na versão 3.3.14-1 e é adequado para mídia live baseada em Debian. O próprio pacote informa que as distribuições precisam fornecer seus próprios arquivos de configuração. O pacote `calamares-settings-debian` (13.0.13-1) fornece configuração, arte e scripts Debian e serve como exemplo para derivados; ele não deve ser copiado sem adaptação, nem deixar a marca Debian na interface final.

Referências:
- [Calamares no Debian Trixie](https://packages.debian.org/trixie/calamares)
- [calamares-settings-debian no Debian Trixie](https://packages.debian.org/trixie/calamares-settings-debian)
- [Configuração oficial do Calamares](https://calamares.euroquis.nl/docs/deploy-configuration/)
- [Opções da etapa de particionamento](https://calamares.io/docs/partitions/)

Esta decisão escolhe o framework, **não declara o instalador implementado ou pronto**.

## Experiência desejada

O usuário deve conseguir instalar o BLACKSTAR a partir do desktop live, em português, com explicações simples e um resumo claro antes de qualquer gravação no disco.

O fluxo da interface deve permitir:
1. Boas-vindas e avisos sobre backup e requisitos.
2. Idioma, fuso horário e teclado.
3. Escolha do disco de destino e layout de instalação.
4. Criação de usuário, senha e nome do computador.
5. Resumo legível de todas as alterações que serão feitas.
6. Confirmação explícita e instalação com progresso visível.
7. Mensagem de conclusão, reinicialização e remoção da mídia.

O instalador deve usar o nome, as cores e os recursos visuais próprios do BLACKSTAR. Não deixar Debian, Calamares genérico ou outra distribuição como marca principal.

## Política de disco e proteção de dados

A etapa de particionamento é a parte de maior risco do instalador. Uma seleção errada pode apagar o sistema operacional e os arquivos existentes.

- Nunca iniciar gravações no disco antes da última confirmação apresentada depois do resumo.
- Mostrar modelo, capacidade e dispositivo físico do disco de destino; não identificar o disco apenas por `/dev/sdX`, que pode variar entre inicializações.
- A opção **usar o disco inteiro** precisa dizer em linguagem inequívoca que apagará todas as partições e os dados daquele disco.
- Não habilitar **instalar ao lado** até testar o redimensionamento em sistemas de arquivos compatíveis e comprovar que os discos/partições não selecionados permanecem intactos.
- Manter particionamento manual como opção avançada e explicar que uma seleção manual incorreta também pode destruir dados.
- Não presumir que um disco USB é descartável; mídia de instalação, discos externos e unidades de backup devem ser tratados como possíveis alvos de dados do usuário.
- Criptografia, swap, hibernação e layout EFI precisam de política própria, compatibilidade testada e explicação ao usuário.
- Cancelar antes da confirmação final não deve modificar tabela de partição nem conteúdo de qualquer disco.
- Falhas durante a instalação devem registrar logs legíveis e evitar informar sucesso parcial como instalação concluída.

Na configuração do Calamares, manter a confirmação explícita imediatamente antes da fase de execução (`prompt-install: true`). A confirmação não substitui testes: o resumo precisa corresponder às operações reais que serão executadas.

## Configuração BLACKSTAR

A distribuição precisa manter seus próprios arquivos em `/etc/calamares`, versionados neste repositório, incluindo:

- `settings.conf`: sequência de módulos e identidade do instalador.
- `branding/blackstar/branding.desc` e recursos: nome, cores, logos e imagens.
- `modules/*.conf`: configuração revisada para particionamento, montagem, cópia do sistema live, usuário, locale, teclado, bootloader, sistema de arquivos e tela final.
- Um lançador gráfico próprio, com elevação de privilégio documentada e sem deixar uma entrada “Install Debian” no menu.
- Uma política de remoção de componentes exclusivos da sessão live após a cópia do sistema: live-boot/live-config, autologin temporário, ferramentas de build/diagnóstico que não pertençam à instalação e o próprio instalador/configuração, quando apropriado.

O pacote de configurações Debian pode ser usado como **fonte de referência para módulos e integrações Debian**. Sua configuração, marca, atalhos e wrappers não devem ser assumidos como adequados para BLACKSTAR sem revisão linha a linha.

## Plano de implementação

### A — pacote e configuração

- Adicionar Calamares e as dependências necessárias à ISO live.
- Criar configuração e branding próprios do BLACKSTAR.
- Usar a configuração de módulos Debian como referência para fontes APT, cópia do filesystem live, geração de fstab, initramfs e bootloader.
- Confirmar que a instalação cria SDDM, sessão Plasma, utilizador, locale pt-BR e teclado escolhido.
- Definir quais pacotes e configurações live são removidos do sistema instalado.
- Não adicionar o atalho final ao desktop até a configuração ser validada em VM.

### B — testes de instalação isolados

Todos os testes abaixo devem usar discos virtuais descartáveis, criados especificamente pelo workflow. Nunca usar o disco do runner ou um dispositivo físico.

- UEFI com disco GPT vazio: instalar, reiniciar e iniciar o sistema instalado.
- BIOS/Legacy, se continuar suportado: instalar e validar o bootloader no layout declarado.
- Disco com partição EFI: verificar que o instalador escolhe e monta a EFI conforme a política, sem formatar partições não selecionadas.
- Disco com dados simulados: confirmar que nenhuma operação ocorre antes da confirmação e que cancelar preserva os dados.
- Seleção de disco incorreta seguida de voltar/cancelar: confirmar ausência de gravação.
- Senha e nome de usuário, locale pt-BR, teclado ABNT2, fuso horário, nome da máquina, rede e SDDM no sistema instalado.
- GRUB/bootloader, initramfs, fstab, repositórios Debian e atualização do primeiro boot.
- Reiniciar a VM e confirmar que o sistema instalado funciona sem a mídia live.
- Confirmar que o desktop não faz autologin para a conta temporária `blackstar` depois da instalação.
- Confirmar que o sistema instalado não mantém a configuração de autologin live nem os atalhos/serviços temporários indevidos.
- Testar Secure Boot no ambiente virtual declarado e, depois, em firmware físico representativo.

### C — usabilidade

Pessoas que usam Windows e não conhecem Linux devem conseguir executar a instalação sem orientação técnica. Registrar onde hesitam, o que não entendem e se conseguem distinguir claramente o disco a ser apagado. Corrigir problemas antes de oferecer o instalador como recurso estável.

## Portões de aceite

O instalador só pode ser anunciado como disponível quando:
- [ ] Configuração e branding próprios do BLACKSTAR estão no repositório e passam por validação de sintaxe.
- [ ] O atalho gráfico abre o instalador com privilégios corretos em Wayland e X11.
- [ ] UEFI instala em disco virtual vazio, reinicia e inicia o sistema instalado.
- [ ] BIOS/Legacy é aprovado ou explicitamente declarado não suportado.
- [ ] A confirmação final mostra o disco e todas as ações destrutivas.
- [ ] Cancelamento anterior à confirmação não altera os discos.
- [ ] Instalação ao lado e criptografia permanecem desabilitadas até testes próprios serem aprovados.
- [ ] Usuário, senha, locale, teclado, fuso horário, SDDM, rede, APT e bootloader são verificados após a instalação.
- [ ] Nenhuma configuração de sessão live (autologin, usuário temporário, mídia ou atalhos de diagnóstico exclusivos do live) fica indevidamente ativa no sistema instalado.
- [ ] CodeQL, Validate, inspeção da ISO e testes de instalação em disco virtual passam.
- [ ] Testes de usabilidade com pessoas sem experiência em Linux foram concluídos e os bloqueios críticos corrigidos.

## Estado atual

O BLACKSTAR ainda é uma ISO live experimental. KDE Plasma, SDDM, Discover, Welcome Center, usuário live e autologin foram integrados em etapas anteriores, mas **Calamares ainda não foi integrado e nenhuma instalação em disco foi validada**. Não anunciar instalador como concluído até cumprir todos os portões acima.
