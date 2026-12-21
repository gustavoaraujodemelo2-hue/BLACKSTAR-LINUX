# Experiência de uso do BLACKSTAR LINUX

## Objetivo

O BLACKSTAR deve ser fácil de aprender e usar para quem está acostumado ao Windows. A pessoa deve conseguir iniciar o sistema, conectar-se à internet, instalar aplicativos, atualizar o computador, organizar arquivos e configurar dispositivos usando a interface gráfica, sem precisar aprender comandos Linux.

A referência ao Windows descreve **familiaridade e simplicidade**, não uma cópia visual ou técnica. O projeto deve usar componentes livres, identidade própria e padrões de interface conhecidos.

## Princípios que não podem ser negociados

1. **Interface gráfica primeiro.** Instalação, rede, áudio, vídeo, impressoras, Bluetooth, aplicativos e atualizações devem ter caminhos gráficos claros. O terminal fica disponível para usuários avançados, mas não pode ser requisito para tarefas comuns.
2. **Desktop familiar e consistente.** Usar KDE Plasma com painel inferior, lançador de aplicativos fácil de encontrar, favoritos, bandeja do sistema, relógio, calendário e notificações. Manter um desktop limpo, com poucos ícones e aplicativos duplicados.
3. **Uma central de configurações.** Preferências de tela, energia, rede, Bluetooth, som, teclado, mouse/touchpad, idioma, usuários e acessibilidade devem ser fáceis de localizar.
4. **Aplicativos sem caça a comandos.** Oferecer uma loja gráfica. Priorizar repositórios Debian assinados; avaliar Flatpak/Flathub com política de origem, permissões e atualizações transparente. Não incentivar scripts aleatórios da internet nem adicionar repositórios sem revisão.
5. **Atualizações previsíveis.** Mostrar o que será atualizado, origem e tamanho quando possível; avisar quando uma reinicialização for necessária; não interromper tarefas sem aviso. Falhas devem explicar como tentar novamente e onde obter ajuda.
6. **Hardware funcionando por padrão.** Wi-Fi, Ethernet, Bluetooth, áudio, vídeo, touchpad, impressoras, webcam, USB e armazenamento devem ser detectados e configuráveis pela interface sempre que o hardware e o firmware permitirem.
7. **Linguagem humana.** Usar português do Brasil como idioma de primeira classe, oferecer seleção de idioma/teclado/fuso horário na instalação e evitar mensagens que culpem o usuário ou exijam conhecer nomes de pacotes e serviços.
8. **Segurança sem sustos.** Manter atualizações e verificação de assinaturas; explicar permissões e origem dos aplicativos. Não desativar proteções para fazer a experiência parecer mais simples.
9. **Acessibilidade desde o início.** Suportar escala de tela, alto contraste, navegação por teclado, leitor de tela e tamanhos de fonte ajustáveis.
10. **Ajuda e recuperação.** Disponibilizar boas-vindas, ajuda contextual, solução guiada de problemas e procedimento de recuperação compreensível.

## Experiência esperada

### 1. Primeiro contato e instalação

- A ISO deve iniciar em uma sessão gráfica utilizável, sem cair diretamente em um prompt de terminal. A configuração já prevê autologin SDDM com a conta live `blackstar`, idioma pt-BR e teclado ABNT2; o teste QEMU mostrou desktop e painel, mas também crash do plasmashell; a sessão só será aprovada depois de permanecer estável e exibir o atalho.
- A área de trabalho apresenta um painel inferior familiar, menu de aplicativos, favoritos e bandeja de sistema.
- A pessoa consegue experimentar o sistema antes de instalar.
- O instalador deve explicar claramente disco de destino, particionamento, apagamento, criptografia quando disponível, criação de usuário, idioma, teclado e fuso horário. Ações destrutivas precisam de confirmação explícita.
- O fluxo deve funcionar em UEFI e, se o projeto mantiver esse suporte, BIOS legado. Secure Boot deve ser testado nos ambientes declarados.
- No primeiro início, o KDE Plasma Welcome Center deve estar disponível para explicar a área de trabalho, conexão, aplicativos e personalização. Um atalho `BLACKSTAR - INICIAR AQUI` deve permanecer acessível no desktop para reabrir a orientação.

### 2. Desktop diário

- Um painel inferior com lançador de aplicativos, aplicativos fixados, tarefas abertas, bandeja do sistema e relógio.
- A busca do menu encontra aplicativos e configurações por nomes simples.
- O gerenciador de arquivos abre pastas pessoais, unidades USB e compartilhamentos com ações comuns visíveis.
- Configurações de rede, som, brilho, monitores, energia, Bluetooth, impressoras e periféricos não exigem terminal.
- Atalhos conhecidos, como copiar, colar, recortar, selecionar tudo, alternar janelas e capturar tela, devem funcionar de forma previsível.
- O sistema informa o que está acontecendo e oferece uma próxima ação clara quando algo falha.

### 3. Aplicativos e atualizações

- A loja gráfica deve permitir pesquisar, instalar, atualizar e remover aplicativos sem terminal.
- O primeiro centro de software será o KDE Discover com PackageKit/APT e repositórios Debian assinados. A presença dos pacotes no SquashFS não comprova instalação, atualização e remoção funcionais; esses fluxos precisam ser testados numa sessão Plasma. Veja [plasma-discover](https://packages.debian.org/trixie/plasma-discover) e o [backend PackageKit do Discover](https://appstream.debian.org/trixie/main/metainfo/plasma-discover.html).
- Cada aplicativo deve informar sua origem. Repositórios Debian assinados são a base; fontes adicionais só entram após revisão de segurança, manutenção e permissões.
- Flatpak/Flathub não será habilitado automaticamente na primeira etapa. Só será adicionado após política documentada de origem, permissões, atualização e suporte; o backend Flatpak é um pacote separado no Debian ([plasma-discover-backend-flatpak](https://packages.debian.org/trixie/plasma-discover-backend-flatpak)).
- Deve haver um conjunto enxuto de aplicativos comuns para navegador, arquivos, PDF, documentos, mídia, compactação e capturas de tela. Firefox ESR e LibreOffice devem incluir português do Brasil, ajuda e dicionários correspondentes, para que o locale do sistema se reflita nos aplicativos mais usados.
- Atualizações do sistema e dos aplicativos devem ser visíveis e centralizadas. Não criar dois mecanismos concorrentes sem uma razão documentada.
- Compatibilidade com programas Windows deve ser descrita por aplicativo e por versão testada. Wine/Bottles e Proton podem ser opções adicionais; não prometer que todo arquivo `.exe` funcionará.

### 4. Ajuda e resolução de problemas

- Criar um centro de boas-vindas/ajuda com tarefas comuns e links para suporte.
- Mensagens de erro devem dizer o que aconteceu, o que a pessoa pode fazer e quando deve procurar ajuda.
- Oferecer diagnósticos gráficos para rede, áudio, vídeo e armazenamento; qualquer coleta de relatório deve explicar os dados e permitir revisão antes de compartilhar.
- Fornecer um caminho claro para recuperar o sistema após uma atualização ou configuração malsucedida. A estratégia precisa ser testada antes de ser anunciada.

## Plano de entrega

### Etapa A — tornar a sessão live utilizável

- Validar uma sessão Plasma Wayland real em VM e hardware; testar X11 como alternativa de compatibilidade. O teste automatizado de VM deve verificar o atalho `BLACKSTAR`, a continuidade do painel e a ausência de crash do plasmashell, não só o prompt do sistema.
- Configurar e validar painel, menu, favoritos, bandeja, notificações, relógio e atalhos.
- Testar resolução, escala, áudio, rede, Bluetooth, USB e suspensão/retomada nos equipamentos disponíveis.
- Eliminar mensagens de erro e aplicativos duplicados no primeiro uso.

### Etapa B — instalar e configurar sem terminal

- Integrar Calamares com configuração e branding próprios do BLACKSTAR, seguindo [INSTALLER.md](INSTALLER.md); testar idioma, particionamento seguro, usuários, UEFI, Secure Boot e instalação em disco virtual.
- Integrar e validar KDE Discover com o backend PackageKit/APT e fontes Debian assinadas.
- Integrar um fluxo gráfico de atualização e reinicialização.
- Entregar assistente de boas-vindas simples e reabrível.

### Etapa C — experiência completa de uso diário

- Validar impressoras, webcam, microfone, monitores externos, áudio Bluetooth e mídias removíveis.
- Definir aplicativos padrão e associações de arquivos para os formatos comuns.
- Documentar alternativas a aplicativos Windows e validar Wine/Bottles/Proton somente para títulos selecionados.
- Criar ajuda, recuperação e procedimento de suporte.

### Etapa D — teste com pessoas

Convidar pessoas que usam Windows e não conhecem Linux para executar tarefas reais, sem tutorial técnico e sem usar terminal:

- iniciar a ISO, entrar no desktop e encontrar o navegador;
- conectar-se a uma rede Wi-Fi;
- ajustar volume, brilho e resolução;
- abrir, salvar, localizar e copiar arquivos;
- instalar e remover um aplicativo pela loja;
- instalar atualizações e identificar quando reiniciar;
- conectar um dispositivo USB ou Bluetooth;
- abrir um PDF e um documento comum;
- encontrar ajuda e executar um diagnóstico simples.

Registrar onde as pessoas hesitam, que mensagens não entendem e quais tarefas exigem ajuda. Corrigir os problemas antes de declarar a experiência pronta para uma primeira release.

## Critérios de aceite para a primeira versão utilizável

- [ ] Instalação gráfica concluída em VM UEFI e testada com confirmação de disco e criação de usuário.
- [ ] Primeira inicialização chega ao desktop gráfico e apresenta uma orientação curta.
- [ ] Tarefas comuns de rede, som, tela, arquivos, Bluetooth e impressoras têm caminhos gráficos documentados e testados.
- [ ] Loja gráfica instala, atualiza e remove aplicativos de fontes confiáveis.
- [ ] Atualizações do sistema podem ser feitas sem terminal, com aviso de reinicialização.
- [ ] Navegador, PDF, documentos, arquivos compactados, mídia e capturas de tela funcionam com padrões sensatos.
- [ ] Nenhuma tarefa básica desta lista exige abrir o terminal.
- [ ] Sessão, instalador e fluxos essenciais foram testados em VM e em hardware físico representativo.
- [ ] Testes de usabilidade com pessoas sem experiência em Linux foram registrados e os bloqueios críticos corrigidos.
- [ ] Segurança, privacidade, acessibilidade, limitações e procedimentos de recuperação estão documentados.

## Estado atual e honestidade do projeto

Neste momento o BLACKSTAR ainda é um protótipo experimental. A ISO chega ao desktop Plasma e desenha o painel após o autologin, mas as capturas de BIOS, UEFI e Secure Boot mostram o diálogo de falha do plasmashell; os logs também registam segfaults em threads llvmpipe. O atalho de boas-vindas não foi detectado na tela. Isso não é uma sessão estável nem uma experiência diária aprovada. A loja não foi validada em busca, instalação, atualização e remoção reais. O instalador Calamares continua apenas planejado, sem instalação em disco validada. Não anunciar a experiência descrita acima como entregue até que os critérios de aceite sejam testados e registrados na matriz de validação.

## Identidade

Usar conceitos familiares de desktop, mas manter nome, ícones, temas, sons, wallpapers e identidade próprios. Não reutilizar marcas, logos, arquivos proprietários ou recursos visuais do Windows.
