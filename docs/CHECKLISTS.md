# Checklists mestres do BLACKSTAR LINUX

Este documento consolida os portões de trabalho. O roadmap organiza as fases; a matriz de validação guarda resultados e evidências. Não duplicar resultados como concluídos em vários documentos sem apontar para a evidência principal.

## Convenção de estado

- **Pendente:** ainda não executado.
- **Bloqueado:** depende de correção ou decisão anterior.
- **Aprovado:** executado com evidência registrada.
- **Reprovado:** executado e falhou; abrir correção.

Checkboxes só devem ser marcados quando o resultado estiver aprovado e a evidência constar em [VALIDATION-MATRIX.md](VALIDATION-MATRIX.md).

## A. Fundação e arquitetura

- [x] Documentação inicial e scaffold registrados no repositório.
- [x] Debian 13 Trixie amd64 documentado como base provisória.
- [x] Perfis Universal e Performance definidos sobre base comum.
- [ ] Comparar protótipos Debian, Ubuntu LTS e Fedora KDE.
- [ ] Aprovar base definitiva por ADR com evidências.
- [ ] Definir licença, marcas, versionamento e política de suporte.

## B. ISO-base

- [x] Remover configuração que desabilitava segurança no script de build.
- [x] Confirmar `trixie-security` nos sources realmente gerados.
- [ ] Confirmar atualização APT e validação de assinaturas no build pós-merge atual.
- [x] Executar workflow de ISO-base em commit anterior, com build e checksum aprovados.
- [x] Revisar logs e artefato do commit anterior.
- [x] Conferir checksum dentro do job de inspeção da ISO.
- [ ] Confirmar build e evidências no commit pós-merge atual (run 50677452760).
- [x] Validar boot BIOS e UEFI em QEMU até userspace/login.
- [ ] Validar rede e armazenamento.

**Estado atual:** o script agora solicita `--security true`, mantém a verificação APT habilitada e falha se `trixie-security` não aparecer nas fontes do chroot e do filesystem live. A validação real depende da execução do workflow; não promover a ISO até o job passar e o artefato ser testado em VM.

## C. Desktop e instalação

- [x] Selecionar KDE Plasma como desktop do protótipo Debian.
- [x] Criar manifesto separado para KDE Plasma, SDDM, Wayland e Xorg.
- [x] Incluir o manifesto no build automatizado.
- [ ] Confirmar os pacotes instalados no SquashFS no novo build.
- [ ] Validar login e sessão Wayland.
- [ ] Avaliar X11 para compatibilidade.
- [ ] Integrar e validar sessão Wayland; avaliar X11.
- [ ] Validar rede, áudio e serviços.
- [ ] Selecionar instalador e instalar em disco virtual descartável.
- [ ] Validar boot instalado, atualização e recuperação.

## D. Hardware e jogos

- [ ] Validar AMDGPU, firmware, Mesa e RADV na RX 6600.
- [ ] Validar bibliotecas 32-bit necessárias.
- [ ] Validar áudio, rede, armazenamento e suspensão.
- [ ] Validar Steam/Proton em cenários definidos.
- [ ] Testar hardware adicional.

## E. Otimização

- [ ] Definir baseline reproduzível.
- [ ] Medir perfil Universal.
- [ ] Implementar um ajuste Performance por vez.
- [ ] Medir impacto e regressões.
- [ ] Documentar reversão.
- [ ] Confirmar que segurança e atualizações permanecem habilitadas.

## F. Segurança e release

- [x] Implementar redação, modo 0600 e rejeição segura de destinos existentes/symlinks nos relatórios.
- [ ] Confirmar regressões dos escritores reais de relatórios na CI da PR de hardening.
- [ ] Revisar fontes e assinaturas APT.
- [x] Restringir o build privilegiado da ISO a main e desabilitar credenciais persistidas no checkout.
- [ ] Configurar proteção administrativa da branch main e check obrigatório Validate repository / validate.
- [ ] Fixar actions por SHA nos pipelines de release.
- [ ] Revisar licenças e marcas.
- [ ] Gerar checksums e definir assinatura.
- [ ] Aprovar todos os portões de release aplicáveis.
- [ ] Publicar notas, limitações e problemas conhecidos.

## Fonte de verdade

- [ROADMAP.md](../ROADMAP.md): sequência e escopo.
- [VALIDATION-MATRIX.md](VALIDATION-MATRIX.md): execução e evidências.
- [BUILDING.md](BUILDING.md): processo de build.
- [RELEASE.md](RELEASE.md): critérios de publicação.
