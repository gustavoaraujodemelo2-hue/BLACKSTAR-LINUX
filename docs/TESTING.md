# Testes e critérios de aceite

## Escopo da automação

A automação da ISO foi intencionalmente reduzida para evitar testes virtuais que não representam seu computador:

- **Validate repository:** continua verificando sintaxe, formatação, estrutura e testes dos scripts do repositório.
- **CodeQL:** continua analisando o código e os workflows.
- **Build ISO:** continua construindo a imagem, exigindo APT com TLS/verificação de assinaturas e o repositório Debian `trixie-security`, gerando SHA-256 e registrando proveniência.
- **Único teste funcional automático da ISO:** iniciar a imagem no QEMU até alcançar o marcador Debian de userspace/login, nos modos BIOS, UEFI e UEFI Secure Boot.

O teste QEMU não valida Plasma, instalador, rede real, áudio, GPU física, suspensão, periféricos nem desempenho. Essas verificações serão feitas pelo responsável no computador físico. Não confundir um boot bem-sucedido com a aprovação completa da ISO.

A verificação de APT durante o build é uma proteção de segurança da construção, não um teste funcional adicional da ISO. O arquivo SHA256SUMS é gerado automaticamente, mas a conferência após o download passa a ser manual.

## Procedimento de teste no computador físico

1. Baixe o artefato `blackstar-linux-base-amd64-experimental` e extraia a ISO e o arquivo `SHA256SUMS`.
2. No Windows PowerShell, calcule o hash:
   ```powershell
   (Get-FileHash .\blackstar-linux-base-amd64-experimental.iso -Algorithm SHA256).Hash
   Get-Content .\SHA256SUMS
   ```
   Compare os 64 caracteres do hash calculado com o valor listado no arquivo. Não teste uma ISO cujo hash não corresponda.
3. Grave a ISO em um pendrive usando uma ferramenta de gravação de imagens e inicialize o computador pelo USB. Não escolha instalação em disco; a imagem atual é live e não inclui instalador gráfico.
4. Teste primeiro o modo de firmware que você usa normalmente. Registre se iniciou em UEFI, BIOS/Legacy (se disponível) e com Secure Boot ativado (se aplicável).
5. Aguarde a tela de login/desktop e teste a sessão live. Não considere apenas o menu de boot como inicialização concluída.
6. Faça os testes da lista abaixo e registre falhas, mensagens e comportamento observado.

## Checklist físico da ISO

- [ ] Hash SHA-256 da ISO confere com `SHA256SUMS`.
- [ ] Inicializa pelo pendrive em UEFI no computador de referência.
- [ ] Inicializa em BIOS/Legacy, caso o computador ofereça esse modo.
- [ ] Inicializa com Secure Boot ativado, caso seja compatível e esteja habilitado no firmware.
- [ ] SDDM aparece sem tela preta ou ciclo de login.
- [ ] KDE Plasma abre e permanece estável durante uso normal.
- [ ] Resolução, monitor e aceleração gráfica funcionam.
- [ ] Teclado, mouse, USB e dispositivos de armazenamento são reconhecidos.
- [ ] Ethernet e Wi-Fi conectam à rede.
- [ ] Áudio de saída e microfone funcionam.
- [ ] Navegador e aplicativos incluídos abrem normalmente.
- [ ] Reinicialização e desligamento funcionam.
- [ ] Suspensão/retomada testadas, se aplicável.
- [ ] Ferramentas de diagnóstico incluídas executadas e relatórios revisados.

Não execute instalação em disco: o instalador ainda não faz parte desta ISO. Não marque itens como aprovados por causa de um teste em VM ou em outro computador.

## Diagnóstico disponível na sessão live

A ISO inclui os comandos `blackstar-test`, `blackstar-hw-audit` e `blackstar-mr9a-audit`. Eles auxiliam na coleta de informações, mas os relatórios precisam ser revisados antes de compartilhar para evitar divulgar dados pessoais ou identificadores do hardware.

O menu KDE também inclui **BLACKSTAR — Relatar um problema**. Ele pergunta onde/quando ocorreu a falha, coleta journal do sistema/kernel/sessão, serviços com falha, metadados de coredumps e inventário limitado de hardware/pacotes. O resultado é um `.tar.gz` em `~/.local/share/blackstar/bug-reports/`. O pacote usa o redator de privacidade e permissões restritas; revise-o antes de anexar manualmente à issue do GitHub. O aplicativo não envia relatórios automaticamente. Consulte [BUG-REPORTING.md](BUG-REPORTING.md).

## Evidências obrigatórias

Para cada ISO testada, registrar:
- Commit, número/link da execução do GitHub Actions e versão/hash da ISO.
- Data, modelo de CPU/GPU, placa-mãe e versão do firmware.
- Modo de inicialização (UEFI/BIOS) e estado do Secure Boot.
- Estado: pendente, aprovado, reprovado ou não aplicável.
- Procedimento, resultado e observações.
- Logs ou relatórios relevantes, com dados pessoais removidos.

## Testes posteriores à fase live

Instalação, atualização do sistema instalado, recuperação, estabilidade prolongada, benchmarks, Steam/Proton e compatibilidade com outros computadores continuam pendentes até existir o escopo correspondente e evidência física. A ausência de teste não deve ser descrita como aprovação.
