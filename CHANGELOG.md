# Changelog

## Unreleased
- Adiciona usuário live `blackstar`, pt-BR/ABNT2, autologin SDDM e KDE Plasma Welcome Center com atalho próprio.
- Inclui KDE Discover com PackageKit/APT na imagem live; validação interativa da loja permanece pendente.
- Seleciona Calamares como candidato e documenta os portões de segurança do instalador, ainda não integrado.
- Corrige a ordem do teste QEMU para aguardar live-config e SDDM antes de capturar o desktop.
- Melhora a instrumentação do boot gráfico QEMU com Virtio GPU, capturas PNG, OCR por captura, logs de monitor e evidências menores.
- Registra crash do plasmashell e segfaults llvmpipe nos três modos QEMU; aumenta o timeout da etapa VM e acrescenta diagnóstico A/B com AVX2 mascarado, sem mascarar a falha ou alterar a ISO.
- Preserva o modelo de teclado PC105 no live-config após a redução da linha do GRUB.
- Separa boot obrigatório do diagnóstico gráfico QEMU; falhas de llvmpipe/Qt/QML são registradas como inconclusivas, nunca como aprovação do Plasma; main força quatro vCPUs.
- Adiciona pacotes de português brasileiro para Firefox ESR e LibreOffice, incluindo ajuda e dicionários.
- Restringe o build privilegiado da ISO a main; checkout do CI não persiste credenciais Git.
- Aplica política APT estrita às chamadas internas do live-build.
- Inclui microcódigo AMD e firmware Intel/Realtek de rede na imagem live.
- Inclui auditoria geral de hardware na ISO e fortalece criação privada de relatórios.
- Criado planejamento mestre e documentação técnica.
- Adicionado scaffold inicial para Debian Live Build e GitHub Actions.
