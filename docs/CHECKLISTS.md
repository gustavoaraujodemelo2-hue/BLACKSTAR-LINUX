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
- [ ] Confirmar atualização APT e validação de assinaturas.
- [ ] Executar workflow de ISO-base.
- [ ] Revisar logs e artefato.
- [ ] Conferir SHA-256 após download.
- [x] Validar boot BIOS e UEFI em QEMU até userspace/login.
- [ ] Validar rede e armazenamento.
- [ ] Executar e aprovar o novo gate estático de rede/armazenamento no workflow; testes funcionais DHCP, conectividade, detecção de discos e montagem continuam separados.

**Estado atual:** o script agora solicita `--security true`, mantém a verificação APT habilitada e falha se `trixie-security` não aparecer nas fontes do chroot e do filesystem live. A validação real depende da execução do workflow; não promover a ISO até o job passar e o artefato ser testado em VM.

## C. Desktop e instalação

- [x] Selecionar KDE Plasma como desktop do protótipo Debian.
- [x] Criar manifesto separado para KDE Plasma, SDDM, Wayland e Xorg.
- [x] Incluir o manifesto no build automatizado.
- [ ] Confirmar os pacotes instalados no SquashFS no novo build.
- [ ] Validar login e sessão Wayland.
- [ ] Avaliar X11 para compatibilidade.
- [ ] Selecionar e integrar o instalador após validar as sessões Wayland/X11.
- [ ] Validar rede, áudio e serviços.
- [ ] Instalar em disco virtual descartável.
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

- [x] Revisar estaticamente fontes APT, keyring Debian e opções que poderiam desabilitar autenticação (ver matriz; atualização APT real permanece pendente).
- [x] Revisar permissões dos workflows (3 workflows; somente `contents: read`, sem permissões de escrita).
- [x] Fixar actions externas por SHA completo nos três workflows e impor a regra no validador.
- [x] Concluir revisão estática do escopo, lacunas e riscos de licenças/marcas; seleção da licença e liberação para distribuição permanecem pendentes (ver matriz).
- [x] Definir geração/verificação SHA-256 e política OpenPGP destacada; criação/publicação da chave e assinatura real permanecem portões de release pendentes.
- [x] Implementar inventário automático dos pacotes instalados e cobertura de arquivos `copyright` a partir do SquashFS; revisão humana das licenças e resolução das lacunas permanecem pendentes (ver matriz).
- [ ] Aprovar todos os portões de release aplicáveis.
- [x] Publicar notas, limitações e problemas conhecidos em `docs/KNOWN-ISSUES.md` e `CHANGELOG.md`; validações técnicas ainda pendentes permanecem explicitamente identificadas.

## Fonte de verdade

- [ROADMAP.md](../ROADMAP.md): sequência e escopo.
- [VALIDATION-MATRIX.md](VALIDATION-MATRIX.md): execução e evidências.
- [BUILDING.md](BUILDING.md): processo de build.
- [RELEASE.md](RELEASE.md): critérios de publicação.
