# Testes e critérios de aceite

## Princípio

Cada resultado deve ter evidência verificável. Um arquivo de configuração presente não comprova que a funcionalidade funciona. Build concluído não comprova boot; boot em VM não comprova suporte a hardware físico.

## Níveis de teste

1. **Estático:** sintaxe shell, YAML, estrutura e consistência documental.
2. **Build:** geração da ISO e preservação dos logs.
3. **Integridade:** checksum calculado e conferido após download.
4. **VM:** boot, rede, armazenamento, sessão live e instalação quando houver instalador.
5. **Hardware:** GPU, áudio, Wi-Fi/Ethernet, suspensão e dispositivos físicos.
6. **Performance:** benchmarks repetíveis contra baseline equivalente.
7. **Release:** atualização, recuperação, segurança, licenças e documentação.

## Checklist de validação da ISO-base

- [ ] Script de build revisado e sem opção que desabilite segurança.
- [ ] Suite `trixie-security` presente nos sources efetivamente gerados.
- [ ] Atualização APT e verificação de assinaturas concluídas.
- [ ] Workflow `Build base ISO (experimental)` concluído.
- [ ] Log de build revisado.
- [ ] ISO e SHA256SUMS publicados como artefato.
- [ ] SHA-256 conferido após download.
- [ ] Inspeção da estrutura ISO e filesystem SquashFS concluída no workflow.
- [ ] Manifesto dpkg confirma KDE Plasma, SDDM, Discover/PackageKit, Welcome Center, locale, autologin e pacotes pt-BR dos aplicativos.
- [ ] Sessão Plasma Wayland iniciada e testada interativamente; o QEMU só conta como aprovado quando espera live-config + SDDM e captura o atalho BLACKSTAR na tela.
- [ ] X11 avaliado para compatibilidade.
- [ ] Boot BIOS e UEFI smoke-test em QEMU concluído com marcador de userspace/login.
- [ ] Boot UEFI em VM concluído.
- [ ] Boot BIOS testado ou suporte explicitamente delimitado.
- [ ] Rede e armazenamento validados.

## Checklist do desktop

- [ ] SDDM inicia a sessão live `blackstar` automaticamente após `live-config.service` concluir.
- [ ] KDE Plasma instalado e inicia corretamente.
- [ ] Sessão Wayland validada.
- [ ] X11 avaliado para compatibilidade.
- [ ] NetworkManager, áudio e serviços essenciais funcionam.
- [ ] Atualização do sistema funciona.
- [ ] Consumo em idle e sob carga medido.
- [ ] Falhas de sessão e recuperação documentadas.

## Checklist de hardware

- [ ] Microcode e CPU identificados.
- [ ] AMDGPU e firmware carregados na RX 6600.
- [ ] OpenGL/Mesa validados.
- [ ] Vulkan/RADV validados.
- [ ] Aceleração de vídeo testada.
- [ ] Áudio, rede, NVMe/SATA e suspensão testados.
- [ ] Segundo conjunto de hardware avaliado para compatibilidade.

## Checklist de performance

- [ ] Baseline e versão de software registrados.
- [ ] Mesma resolução, preset e cena usados na comparação.
- [ ] Múltiplas execuções realizadas.
- [ ] Média, mediana e dispersão registradas.
- [ ] FPS e frametimes, incluindo 1% low e 0,1% low quando disponíveis.
- [ ] Temperatura, clocks e perfil de energia registrados.
- [ ] Reversão do ajuste documentada.
- [ ] Nenhuma proteção ou atualização de segurança removida.

## Evidências obrigatórias

Para cada item concluído, registrar na matriz:
- Estado: pendente, bloqueado, aprovado ou reprovado.
- Commit/versão testada.
- Ambiente e hardware.
- Data.
- Comando ou procedimento.
- Link para log, artefato ou relatório.
- Observações e limitações.

Não marcar um item como aprovado apenas com base em intenção, configuração escrita ou resultado de outra máquina.
