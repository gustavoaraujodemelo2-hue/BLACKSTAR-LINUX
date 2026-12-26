# Identidade visual do BRASIL Linux

## Papel de parede padrão do KDE Plasma

O pacote `brasil-wallpaper` fornece a arte oficial 16:9 em SVG, com resolução
nominal de 3840 × 2160. A imagem contém a marca BRASIL Linux enviada pelo
projeto e uma composição nas cores verde, amarelo e azul.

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
