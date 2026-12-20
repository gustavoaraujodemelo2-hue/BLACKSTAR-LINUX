# Segurança

## Princípios
- Usar repositórios Debian oficiais e fontes adicionais explicitamente aprovadas.
- Manter atualizações de segurança habilitadas na imagem instalada.
- Verificar assinaturas APT e não desabilitar validação de certificados.
- Aplicar privilégio mínimo em GitHub Actions.
- Não armazenar tokens, chaves privadas ou credenciais no repositório.
- Revisar scripts executados como root.
- Relatórios de diagnóstico devem minimizar dados pessoais: não imprimir caminhos de montagem, nomes de usuário ou endereços IP sem necessidade. Redações automáticas não garantem anonimização total; revisar antes de compartilhar.
- Scripts de diagnóstico aplicam `umask 077`, criam relatórios com modo `0600` e usam `scripts/blackstar-redact.py` para mascarar MAC, IPv4/IPv6, UUID e caminhos `/home/<user>`. Alvos de relatório que sejam links simbólicos são rejeitados pelos inventários de hardware. Revisar os relatórios antes de compartilhar.
- Gerar checksums; assinar artefatos antes de releases públicas.

## Repositórios e atualizações
- Não publicar uma imagem de produção com o repositório de segurança desabilitado.
- O script live-build usa `--security true`, `--apt-secure true` e mirrors HTTPS para `deb.debian.org/debian-security` no chroot e na imagem binária.
- O build deve falhar se `trixie-security` não aparecer nas fontes APT do chroot e do filesystem live extraído.
- O workflow constrói em um chroot Debian Trixie sobre runner Ubuntu, para usar a toolchain Debian sem depender da versão live-build do host. As GitHub Actions externas são fixadas em SHAs completos revisados; atualizar uma Action exige conferir o SHA oficial do release.
- O workflow atualiza o bundle de CAs no chroot, registra relógio/resolução DNS/teste HTTPS e usa `https://deb.debian.org/debian-security/`, mantendo TLS e assinaturas APT obrigatórios.
- A atualização APT usa `APT::Update::Error-Mode=any` para impedir que índices incompletos sejam tratados como uma atualização bem-sucedida.
- A presença da suite nos arquivos de configuração não comprova, sozinha, que os índices foram baixados ou que os pacotes foram obtidos com assinaturas válidas.
- A validação automatizada não substitui inspeção dos logs e teste de boot.
- Backports e repositórios externos devem ser seletivos, documentados e testados.
- Não misturar suites Debian indiscriminadamente.
- O processo de build deve falhar se a atualização de índices ou verificação de assinaturas falhar.

## GitHub Actions
- Definir permissões mínimas por workflow.
- Fixar actions por SHA completo nos pipelines de release.
- Evitar executar código não confiável com secrets disponíveis.
- Usar contents: read por padrão; conceder escrita somente a jobs que realmente publiquem releases.
- Preservar logs e proveniência dos artefatos.
- Não armazenar credenciais de assinatura em logs ou artefatos.

## Sistema instalado
Avaliar AppArmor, firewall, serviços ativos, atualizações automáticas, permissões, Secure Boot e política de firmware. Não declarar hardening concluído sem testes.

## Reporte
Até existir canal dedicado, reporte vulnerabilidades ao mantenedor em privado. Não publique detalhes exploráveis antes de correção coordenada.
