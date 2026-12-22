# ISO live experimental

## Escopo

A imagem live amd64 é baseada em Debian 13 Trixie e integra KDE Plasma pelo pacote oficial `task-kde-desktop`, com SDDM, Plasma Workspace/Desktop, KWin Wayland e Xorg. A imagem continua experimental e não inclui instalador gráfico.

## Build pelo GitHub Actions

1. Abra Actions.
2. Selecione **Build base ISO (experimental)**.
3. Clique em **Run workflow** na branch `main`.
4. Aguarde o job de build e o teste de inicialização terminarem.
5. Baixe o artefato `blackstar-linux-base-amd64-experimental`, que contém a ISO, `SHA256SUMS`, logs, configuração live-build e proveniência.

O CI foi deliberadamente reduzido a **um único teste funcional da ISO**: iniciar em QEMU até alcançar userspace/login nos modos BIOS, UEFI e UEFI Secure Boot. O teste usa firmware OVMF, chaves Microsoft provisionadas e Q35/SMM na modalidade Secure Boot. Ele verifica somente a capacidade básica de inicialização virtual; não comprova sessão Plasma funcional nem compatibilidade com o firmware/hardware do seu computador.

Não são mais executados automaticamente testes de conteúdo SquashFS, lista de pacotes KDE/firmware, atalhos, estrutura El Torito, assinaturas EFI isoladas, rede, sessão gráfica ou dispositivos. Faça essas verificações no seu computador usando [TESTING.md](TESTING.md) e registre os resultados em [VALIDATION-MATRIX.md](VALIDATION-MATRIX.md).

## Conferir o SHA-256 no computador

O build gera `SHA256SUMS`, mas a conferência após baixar é manual.

No Windows PowerShell, na pasta onde estão os dois arquivos:

```powershell
(Get-FileHash .\blackstar-linux-base-amd64-experimental.iso -Algorithm SHA256).Hash
Get-Content .\SHA256SUMS
```

Compare o hash calculado com a linha correspondente em `SHA256SUMS`. No Linux, use `sha256sum --check SHA256SUMS`. Não inicialize nem distribua uma ISO cujo hash seja divergente.

## Diagnóstico de rede e APT durante o build

O job de build registra a configuração DNS do runner e do chroot e testa por HTTPS o caminho do índice `trixie-security`. O arquivo principal usa `https://deb.debian.org/debian/`; o índice de segurança usa `https://cloudfront.debian.net/debian-security/`, CDN Debian via CloudFront. O APT recebe explicitamente `Acquire::https::CAInfo=/etc/ssl/certs/ca-certificates.crt` no bootstrap e nas chamadas internas do live-build.

O script executa `lb bootstrap`, prepara e confere o bundle de CAs e só então inicia `lb chroot`, `lb installer`, `lb binary` e `lb source`. A validação de certificado (peer e hostname) e as assinaturas dos metadados/pacotes permanecem obrigatórias. A atualização APT usa retries, timeout explícito, IPv4 forçado e `APT::Update::Error-Mode=any`; índices incompletos reprovam o build.

O script mantém a suite `trixie-security` e o endpoint oficial de segurança na configuração do live-build e verifica as fontes APT geradas para o chroot. O conteúdo final da ISO não é extraído nem inspecionado automaticamente; sua conferência será feita no computador físico. As verificações APT são salvaguardas de segurança do processo de construção, não uma bateria de testes funcionais da ISO. Em caso de falha de APT/build, consulte `bootstrap-and-build.log` e `build-base.log` no artefato de diagnóstico.

Mensagens `Ign:` isoladas não identificam a causa. O diagnóstico deve considerar a mensagem final `Err:` ou `Failed to fetch`. Não desabilite verificação de assinaturas nem substitua o repositório oficial de segurança como workaround.

## Conteúdo e ferramentas da sessão live

A imagem inclui Debian Live, live-boot/live-config, NetworkManager, utilitários básicos, firmware AMD, Mesa/RADV e KDE Plasma com SDDM, Wayland e Xorg.

A ISO inclui `blackstar-test`, `blackstar-hw-audit` e `blackstar-mr9a-audit`, além do atalho **BLACKSTAR Hardware Test** no menu de aplicativos. Esses recursos devem ser executados e avaliados no computador físico; não são validados automaticamente pelo workflow. Os relatórios são auxiliares e devem ser revisados antes de compartilhar.

## O que ainda não está incluído ou validado

Instalador gráfico, validação física de sessão Plasma, GPU, áudio, suspensão, rede, armazenamento e perfil Performance ainda dependem de testes no hardware. A ISO permanece experimental até os critérios aplicáveis da matriz de validação serem concluídos.

## Build manual

Instale `live-build`, `debootstrap`, `xorriso` e `squashfs-tools` em Debian compatível e execute:

```bash
sudo bash scripts/build-base-iso.sh
```

Consulte [BUILDING.md](BUILDING.md), [TESTING.md](TESTING.md), [VALIDATION-MATRIX.md](VALIDATION-MATRIX.md) e [SECURITY.md](SECURITY.md).
