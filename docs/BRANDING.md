# Identidade visual do BRASIL Linux

## Papel de parede padrão do KDE Plasma

O pacote `brasil-wallpaper` fornece variantes SVG identificadas pela resolução
e proporção, seguindo o formato de pacote de imagem do KDE Plasma. O seletor
do Plasma pode escolher a variante mais adequada à resolução de cada tela,
sem esticar o logotipo nem depender de recorte genérico.

Variantes incluídas:
- 16:9: 1920 × 1080, 2560 × 1440, 3840 × 2160 e 7680 × 4320;
- 16:10: 3840 × 2400;
- 3:2: 3840 × 2560;
- 4:3: 3840 × 2880;
- ultrawide 21:9: 5120 × 2160;
- super ultrawide 32:9: 7680 × 2160;
- retrato 9:16: 2160 × 3840.

Cada variante mantém o emblema e as inscrições centralizados, com fundo
vetorial adaptado à proporção. Novas resoluções podem ser acrescentadas
seguindo o padrão de nome `<largura>x<altura>.svg` em
`contents/images/`.

A integração usa o mecanismo do Debian Trixie, não uma configuração paralela
do Plasma:

- o arquivo do tema é instalado em
  `/usr/share/desktop-base/brasil-theme/wallpaper`;
- o pacote registra essa pasta na alternativa
  `desktop-plasma5-wallpaper`, usada pelo caminho padrão
  `/usr/share/wallpapers/DebianTheme`;
- a prioridade 60 supera a prioridade 50 do tema ativo do `desktop-base`
  quando a alternativa está em modo automático;
- uma seleção manual feita pelo administrador ou usuário por meio de
  `update-alternatives` não é substituída;
- ao remover o pacote, a alternativa BRASIL é retirada e o Debian volta a
  selecionar uma alternativa ainda instalada.

O pacote não cria um segundo link para a mesma pasta em
`/usr/share/wallpapers`. Isso evita entradas duplicadas no seletor de
papel de parede do Plasma 6, que indexa caminhos distintos mesmo quando
apontam para a mesma pasta.

O pacote depende de `desktop-base` e `plasma-workspace`, é incluído na imagem
live por `config/packages.chroot` e acompanha a instalação quando o
instalador preserva os pacotes instalados da sessão live. A validação do
build verifica a criação do pacote e o teste automatizado cobre registro,
prioridade, preferência manual e reversão.

## Alterações pelo usuário

A imagem é o padrão inicial, não um bloqueio. O usuário pode escolher outro
papel de parede nas Configurações do Sistema do KDE Plasma. O pacote não grava
preferências em `~/.config`, não substitui o tema Breeze e não instala um
segundo centro de programas.

## Licença da arte

A arte é fornecida pelo projeto BRASIL Linux. O pacote não presume nem
concede uma licença pública independente para a marca; os direitos e as
autorizações de redistribuição/modificação devem ser definidos pelo titular.
O restante do sistema, incluindo Debian, KDE, firmware, drivers e outros
componentes, mantém suas próprias licenças.
