# Segurança

## Princípios
- Usar repositórios Debian oficiais e fontes adicionais explicitamente aprovadas.
- Manter atualizações de segurança habilitadas na imagem instalada.
- Habilitar `systemd-timesyncd` para sincronização automática do relógio via NTP, sem impor um fuso horário global.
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
- O build deve falhar se `trixie-security` ou o hostname `cloudfront.debian.net/debian-security` (CDN Debian via CloudFront) não aparecerem nas fontes APT geradas para o chroot. A configuração do live-build também precisa manter o mirror de segurança da imagem binária. A ISO final não é extraída nem inspecionada pelo CI; a conferência do conteúdo live é manual no computador físico.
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
- O workflow do kernel vanilla 6.18 só pode ser executado manualmente na main; não roda em pull_request. A chave privada MOK fica exclusivamente nos GitHub Actions Secrets KERNEL_MOK_SIGNING_PEM e KERNEL_MOK_PASSPHRASE, nunca no Git, logs ou artefatos. O workflow baixa o tarball oficial do kernel.org, valida a assinatura PGP com o fingerprint completo fixado de Greg Kroah-Hartman, assina a imagem EFI com sbsign e os módulos com CONFIG_MODULE_SIG_ALL. O certificado público DER é publicado para inscrição MOK no equipamento de destino. Os pacotes .deb gerados não são pacotes binários assinados pela Debian nem um repositório APT; a assinatura Secure Boot cobre a imagem EFI e os módulos, e SHA256SUMS cobre os arquivos distribuídos.
- O único teste funcional automatizado da ISO é a inicialização QEMU em BIOS, UEFI e UEFI Secure Boot, usando OVMF, chaves provisionadas, SMM e pflash protegido. Não há mais inspeção automatizada de SquashFS, pacotes ou assinaturas EFI isoladas. A aprovação do boot demonstra inicialização virtual com a configuração indicada; não comprova que Secure Boot esteja habilitado em todo firmware físico.

## Sistema instalado
Avaliar AppArmor, firewall, serviços ativos, atualizações automáticas, permissões, Secure Boot e política de firmware. Não declarar hardening concluído sem testes.

## Reporte
O aplicativo **BRASIL — Relatar um problema** destina-se a defeitos funcionais e de compatibilidade não sensíveis. Ele gera um pacote de diagnóstico local; o usuário revisa e anexa manualmente a uma issue pública. Não informe vulnerabilidades, credenciais, dados pessoais ou detalhes sensíveis nesse fluxo público. Até existir canal dedicado, reporte vulnerabilidades ao mantenedor em privado. Não publique detalhes exploráveis antes de correção coordenada.

## Configuração administrativa do GitHub

A proteção de `main` é uma configuração do repositório, não um arquivo versionado. A ruleset ativa consultada para `main` exige PR, resolução de conversas, bloqueia exclusão/force-push e mantém CodeQL/Code Quality; ela não exige aprovações humanas. A configuração atual não lista checks obrigatórios. Em **Settings → Rules → main**, acrescente o check `Validate repository / validate` como required status check, sem adicionar aprovação humana, e confirme:
- exigir pull request para alterações;
- exigir o check **Validate repository / validate** (a regra atualmente consultada não lista required status checks; essa exigência ainda precisa ser configurada no GitHub Settings);
- exigir resolução das conversas de revisão;
- bloquear force-push e exclusão da branch;
- permitir bypass somente quando estritamente necessário.

O build ISO privilegiado foi deliberadamente removido do evento `pull_request`: não deve ser exigido como status check de PR enquanto executa código da alteração em um ambiente de build privilegiado. O build pós-merge em `main` deve ser revisado antes de distribuir a imagem. A configuração de proteção precisa ser aplicada e verificada na interface administrativa do GitHub.
