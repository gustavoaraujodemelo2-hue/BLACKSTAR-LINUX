# Construção do kernel vanilla 6.18 LTS

## Objetivo

O workflow “Build vanilla Linux 6.18 LTS kernel” constrói pacotes Debian amd64 a partir do tarball oficial publicado em kernel.org. A intenção é testar a série Linux 6.18 LTS no ThinkPad T495 sem patches próprios de desempenho ou modificações de código de terceiros.

A versão padrão inicial é 6.18.71. O workflow aceita somente versões 6.18.x informadas manualmente.

## O que significa vanilla neste projeto

- O código-fonte é baixado de https://cdn.kernel.org/pub/linux/kernel/v6.x/.
- O tarball e sua assinatura destacada são verificados antes da extração.
- A chave OpenPGP de Greg Kroah-Hartman é obtida pelo Web Key Directory e comparada com o fingerprint completo 647F28654894E3BD457199BE38DBBDC86092693E, publicado em kernel.org.
- Não são aplicados patches XanMod, Liquorix, T2, Ubuntu ou patches próprios do BRASIL Linux.
- A configuração inicial é obtida do pacote linux-image-amd64 do Debian Trixie. Isso mantém uma configuração abrangente de distribuição, em vez de uma configuração defconfig minimalista.
- O build usa o sufixo -brasil-vanilla e ativa assinatura de módulos e suporte EFI.
- Informações de depuração/BTF são desativadas para reduzir o tempo, o espaço e a memória necessários para compilar. Isso é uma diferença de configuração, não uma alteração no código-fonte do kernel.

O resultado é um kernel upstream sem patches próprios, empacotado localmente. Ele não é um pacote binário oficial assinado pela Debian e não deve ser confundido com o kernel Debian Stable.

## Assinatura e Secure Boot

São necessárias duas assinaturas diferentes:

1. **Imagem EFI do kernel:** assinada com sbsign e verificada com sbverify.
2. **Módulos do kernel:** assinados durante modules_install pelo mecanismo nativo do kernel, com CONFIG_MODULE_SIG_ALL=y e SHA-256.

O certificado dos módulos é incorporado ao conjunto de chaves confiáveis do kernel por CONFIG_SYSTEM_TRUSTED_KEYRING=y. O mesmo certificado público é usado para autenticar a imagem EFI pelo shim/MokManager.

A chave privada nunca é versionada, enviada como artefato ou impressa nos logs. Ela é fornecida ao job somente por GitHub Actions Secrets. O runner é hospedado pelo GitHub e descartado ao final do job.

### 1. Criar uma chave MOK localmente

Execute no computador que utilizará o kernel, como usuário normal:

    bash scripts/create-kernel-mok-key.sh

O script cria, fora do repositório, uma chave RSA de 3072 bits protegida por senha, um certificado X.509 e o certificado público DER. O diretório padrão é:

    ~/.local/share/brasil-linux/kernel-signing/

Guarde a senha em um gerenciador de senhas. Ela será necessária em futuras compilações. Faça uma cópia de segurança criptografada da chave privada em local seguro.

### 2. Cadastrar os GitHub Actions Secrets

No repositório, abra **Settings → Secrets and variables → Actions → New repository secret** e crie:

| Nome do secret | Conteúdo |
|---|---|
| KERNEL_MOK_SIGNING_PEM | Conteúdo completo do arquivo kernel-signing.pem (chave privada criptografada seguida do certificado público) |
| KERNEL_MOK_PASSPHRASE | Senha escolhida ao criar a chave |

Não coloque esses valores em um commit, issue, log, artefato ou conversa. Não use a chave privada de outra máquina. O certificado DER é público; a chave PEM é confidencial.

O workflow de assinatura só pode ser executado na branch main e tem permissões contents: read. Não execute builds com segredos em branches de PR ou código não revisado.

### 3. Executar a compilação

Após integrar o workflow na main e cadastrar os dois secrets:

1. Abra **Actions → Build vanilla Linux 6.18 LTS kernel**.
2. Selecione **Run workflow** na branch main.
3. Informe 6.18.71 ou outra versão estável 6.18.x disponível no kernel.org.
4. Aguarde a conclusão e baixe o artefato brasil-linux-vanilla-kernel-<versão>-amd64.

O workflow falha antes da compilação caso falte qualquer secret, a versão não pertença à série 6.18, o tarball não tenha assinatura válida do mantenedor esperado, a imagem EFI não possa ser verificada ou algum módulo esteja sem assinatura.

## Conteúdo do artefato

O artefato contém:

- Pacote linux-image-*.deb com imagem EFI e módulos assinados.
- Pacote de cabeçalhos do kernel, quando gerado pelo bindeb-pkg.
- Outros pacotes binários auxiliares produzidos pelo build.
- brasil-linux-kernel-mok.der: certificado público para cadastro no MOK.
- Configuração final do kernel.
- Log e resultado da verificação OpenPGP da fonte.
- Manifesto de proveniência e SHA256SUMS.

A chave privada não é incluída no artefato.

O formato .deb não é assinado como um repositório APT Debian: a assinatura Secure Boot está na imagem EFI, e a assinatura de módulos está nos módulos. O checksum protege a transferência do artefato; o usuário deve verificá-lo antes da instalação.

## Cadastrar o certificado no computador

Faça isso **antes de tentar inicializar pelo kernel novo**:

1. Baixe e extraia o artefato no ThinkPad T495.
2. Entre no diretório extraído.
3. Confira os arquivos com:

    sha256sum -c SHA256SUMS

4. Cadastre o certificado público:

    sudo mokutil --import brasil-linux-kernel-mok.der

5. Escolha uma senha temporária de inscrição MOK.
6. Reinicie o computador; no MokManager, escolha **Enroll MOK**, confirme e informe a senha temporária.
7. Depois de iniciar novamente o kernel atual, confira:

    sudo mokutil --test-key brasil-linux-kernel-mok.der

A inscrição MOK é feita uma vez por certificado. A senha temporária do MokManager não é a mesma senha da chave privada.

## Instalar e testar o kernel

Somente depois de a chave estar inscrita, instale o pacote de imagem. Exemplo:

    sudo apt install ./linux-image-6.18.71-brasil-vanilla_*.deb

Instale também o pacote de cabeçalhos somente se for necessário compilar módulos externos. Não remova o kernel 6.12.122+deb13-amd64 nem o metapacote Debian linux-image-amd64 durante o teste.

Reinicie e escolha o kernel 6.18.71-brasil-vanilla no GRUB. Se houver qualquer problema, inicie o kernel 6.12 pela opção **Advanced options** do GRUB.

Depois do primeiro boot, valide pelo menos:

- uname -r e Secure Boot ativo.
- mokutil --sb-state e mokutil --test-key.
- dmesg sem falhas relevantes de assinatura ou inicialização.
- CPUFreq, bios_limit, temperaturas e comportamento sob carga.
- Wi-Fi, Bluetooth, áudio, vídeo, USB, suspensão/retomada e reinicialização.

A existência de um pacote compilado e assinado não certifica compatibilidade. A aprovação exige inicialização e testes no hardware físico.

## Inclusão futura na ISO BRASIL Linux

O artefato é mantido separado da ISO neste primeiro estágio. Depois de passar nos testes físicos do T495, o pacote poderá ser incorporado ao fluxo live-build como pacote local de config/packages.chroot/, preservando o kernel Debian como fallback. A integração deverá validar também o kernel live e o kernel do sistema instalado pelo Calamares. Não incluir o kernel na ISO padrão antes dessa validação.

## Atualizações e manutenção

Cada nova versão 6.18.y exige uma nova execução do workflow. A mesma chave MOK pode ser reutilizada enquanto estiver válida e não tiver sido revogada. O certificado inicial expira em dez anos; planeje substituição e nova inscrição antes do vencimento.

A série Linux 6.18 LTS tem sua própria janela de manutenção upstream. O projeto deve acompanhar os anúncios do kernel.org e gerar builds de segurança atualizados. A retenção de artefatos do GitHub Actions é de 30 dias; publique releases versionadas somente após revisão e validação.
