# Relatar problemas no BRASIL Linux

## Aplicativo gráfico

Na sessão KDE, abra **BRASIL — Relatar um problema** no menu de aplicativos.

O assistente pergunta o componente afetado, o aplicativo/pacote, o que aconteceu, os passos para reproduzir e o período aproximado do problema. Em seguida, cria um pacote `brasil-bug-report-*.tar.gz` em:

`~/.local/share/blackstar/bug-reports/` (caminho legado mantido para preservar compatibilidade com dados existentes)

O pacote contém apenas uma lista limitada de dados de diagnóstico: identidade e versão Debian, versão do kernel, arquitetura, inventário de CPU/PCI/USB/armazenamento, versões de pacotes instalados, serviços systemd em falha, metadados de coredumps e mensagens warning/error do journal do sistema, kernel e sessão do usuário. A coleta de journal é limitada ao período selecionado e a 1.200 linhas por fonte. Se o journal global estiver protegido, o aplicativo oferece uma solicitação administrativa opcional para ler somente esses logs.

Não são coletados arquivos pessoais, histórico do navegador, conteúdo de diretórios pessoais, variáveis de ambiente, senhas, chaves privadas, números de série do hardware, coredumps ou o conteúdo completo de `/var/log`. Apenas os logs Xorg/boot explicitamente permitidos são incluídos quando existem e respeitam o limite de tamanho.

## Privacidade e envio

Antes de gravar, o coletor passa o conteúdo pelo redator do BRASIL. Ele mascara MAC, IPv4/IPv6, UUID, machine-id, hostname local quando identificável, caminhos de usuário e root, e-mail, SSID, credenciais em URLs, valores identificados como senha/token/chave/segredo/cookie/PSK e números de série. Os arquivos ficam com permissão `0600`, no diretório `0700`, e o pacote é compactado como tar.gz com limite de 20 MiB para facilitar o anexo no GitHub.

O aplicativo mostra o resumo, permite abrir a pasta para revisão e oferece abrir o formulário de bugs no GitHub, que possui um campo de upload para o pacote de diagnóstico. **Não existe envio automático.** Este canal é para defeitos funcionais não sensíveis; vulnerabilidades de segurança devem ser comunicadas em privado, nunca em uma issue pública. O usuário deve revisar o pacote, preencher os dados restantes e selecionar o `.tar.gz` no campo de upload da issue antes de publicar. Há também um campo opcional para captura de tela, selecionada manualmente. Como o repositório é público, issues e anexos publicados podem ser acessados por qualquer pessoa; não envie dados pessoais, notificações, credenciais nem telas privadas. Nunca compartilhe relatórios sem revisá-los.

O link do formulário usa o issue form `.github/ISSUE_TEMPLATE/bug_report.yml`. Os campos básicos são pré-preenchidos na URL, conforme os parâmetros suportados pelo GitHub. A criação/publicação da issue exige ação e autenticação do usuário no GitHub.

## Linha de comando

Para coletar sem abrir o navegador (uso de testes e diagnóstico avançado):

```bash
blackstar-bug-report --batch \\
  --category graphics \\
  --title "Falha de vídeo" \\
  --description "A tela fica preta ao abrir o menu." \\
  --timeframe day
```

Opções de período: `hour`, `day`, `boot` e `previous`. O modo batch só cria o arquivo local e imprime seu caminho; não publica nem envia nada.

## Limites

O relatório é um auxílio de triagem, não uma garantia de que a causa será identificada. A janela de logs escolhida deve incluir o evento; para falhas ocorridas em inicialização anterior, selecione **Inicialização anterior**. Falhas de hardware/interrupções abruptas podem não deixar registros. Para problemas de travamento total, anote também o horário aproximado e o que estava sendo executado.
