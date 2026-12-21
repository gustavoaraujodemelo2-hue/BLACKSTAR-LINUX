# Segurança

## Princípios
- Usar repositórios Debian oficiais e fontes adicionais explicitamente aprovadas.
- Manter atualizações de segurança habilitadas na imagem instalada.
- Verificar assinaturas APT e não desabilitar validação de certificados.
- Aplicar privilégio mínimo em GitHub Actions. A validação de PR usa somente leitura; o build privilegiado da ISO roda apenas em push/execução manual na main, nunca em código de PR não confiável.
- Não armazenar tokens, chaves privadas ou credenciais no repositório.
- Revisar scripts executados como root. O checkout desabilita persist-credentials; chroot não deve ser tratado como sandbox para código não confiável.
- Relatórios de diagnóstico devem minimizar dados pessoais: não imprimir caminhos de montagem, nomes de usuário ou endereços IP sem necessidade. Redações automáticas não garantem anonimização total; revisar antes de compartilhar.
- Scripts de diagnóstico aplicam `umask 077`, criam relatórios com modo `0600` e usam `scripts/blackstar-redact.py` para mascarar MAC, IPv4/IPv6, UUID e caminhos `/home/<user>`. Alvos de relatório que sejam links simbólicos são rejeitados pelos inventários de hardware. Revisar os relatórios antes de compartilhar.
- Gerar checksums; assinar artefatos antes de releases públicas.

## Repositórios e atualizações
- Não publicar uma imagem de produção com o repositório de segurança desabilitado.
- O script live-build usa `--security true`, `--apt-secure true` e mirrors HTTPS oficiais separados: `deb.debian.org/debian` para o arquivo principal e `cloudfront.debian.net/debian-security` (CDN Debian via CloudFront) para atualizações de segurança no chroot e na imagem binária.
- O build deve falhar se `trixie-security` ou o hostname `cloudfront.debian.net/debian-security` (CDN Debian via CloudFront) não aparecerem nas fontes APT do chroot e do filesystem live extraído.
- O workflow constrói em um chroot Debian Trixie sobre runner Ubuntu, para usar a toolchain Debian sem depender da versão live-build do host. As GitHub Actions externas são fixadas em SHAs completos revisados; atualizar uma Action exige conferir o SHA oficial do release.
- O workflow atualiza o bundle de CAs no chroot, registra relógio/resolução DNS/teste HTTPS e usa `https://cloudfront.debian.net/debian-security/` para `trixie-security`, como endpoint HTTPS do CDN Debian via CloudFront, documentado pelo Debian como cache do conteúdo de segurança originado em `security.debian.org`. A sondagem TLS verifica o hostname CloudFront e o caminho do `InRelease`, mantendo TLS e assinaturas APT obrigatórios. Não usar HTTP, `Verify-Peer=false`, `Verify-Host=false` ou `trusted=yes`. `live-build` recebe opções APT estritas por `--apt-options`, inclusive `APT::Update::Error-Mode=any`, retries, timeout e `Acquire::https::CAInfo=/etc/ssl/certs/ca-certificates.crt`; o bootstrap define o mesmo bundle de CAs explicitamente. Isso seleciona o bundle de confiança do sistema atualizado por `ca-certificates`. Antes de executar a etapa chroot, o build copia o bundle para o rootfs criado no bootstrap e para `cache/bootstrap` quando presente; a cópia é conferida. A mesma proteção cobre a fase binary, que pode reconstruir o chroot a partir do cache bootstrap. A verificação do peer/hostname e as assinaturas APT não são desabilitadas.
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
- O job de inspeção da ISO verifica a presença de assinaturas Authenticode nos carregadores da partição EFI e executa um boot QEMU adicional com OVMF Secure Boot, chaves provisionadas, SMM e pflash protegido. A aprovação desse teste demonstra inicialização virtual com a configuração indicada; não comprova que Secure Boot esteja habilitado em todo firmware físico.

## Sistema instalado
Avaliar AppArmor, firewall, serviços ativos, atualizações automáticas, permissões, Secure Boot e política de firmware. Não declarar hardening concluído sem testes.

## Reporte
Até existir canal dedicado, reporte vulnerabilidades ao mantenedor em privado. Não publique detalhes exploráveis antes de correção coordenada.

## Configuração administrativa do GitHub

A auditoria do ruleset ativo de `main` em 21 de dezembro de 2026 encontrou proteções úteis (PR obrigatório, bloqueio de force-push/exclusão, resolução de conversas e CodeQL), mas também lacunas administrativas que precisam ser corrigidas no GitHub:

- **Aprovação humana:** o ruleset permanece com `required_approving_review_count: 0`, conforme a política operacional escolhida para o projeto. Não é exigida aprovação de outro mantenedor; os checks automatizados continuam sendo a principal barreira de validação.
- **Status check:** o ruleset não exige o check do workflow **Validate repository**. Tornar obrigatório o check `validate` (apresentado no GitHub como **Validate repository / validate**).
- **Cobertura:** há uma regra de cobertura mínima de 100%, mas o workflow atual não gera nem envia relatório de cobertura. Não tratar esse número como cobertura comprovada; remover temporariamente a regra de cobertura ou implementar instrumentação/relatório real e exigir o respectivo check antes de restabelecê-la.
- **Code Quality:** confirmar na interface que o recurso está habilitado e que o check correspondente é exigido; a existência de uma regra no ruleset não comprova, sozinha, que houve análise.
- **CodeQL:** manter a análise Actions e Python e seus limites atuais. Não remover nem desabilitar o CodeQL.

Caminho: **Settings → Rules → Rulesets → main** (ou a seção de regras de branches, conforme a interface do GitHub). Os ajustes administrativos restantes são tornar `Validate repository / validate` um status check obrigatório, remover temporariamente a regra de cobertura de 100% ou implementar uma medição real e confirmar a habilitação do Code Quality. A política de zero aprovações humanas é intencional. A conexão GitHub utilizada nesta revisão permite ler o ruleset, mas não editar suas regras administrativas; portanto, essas alterações não foram aplicadas automaticamente.

O build ISO privilegiado deve continuar fora do evento `pull_request`: não o exigir como status check de PR enquanto executa código da alteração em um ambiente de build privilegiado. O build pós-merge em `main` deve ser revisado antes de distribuir a imagem.
