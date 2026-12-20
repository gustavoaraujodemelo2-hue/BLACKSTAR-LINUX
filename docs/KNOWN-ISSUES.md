# BLACKSTAR LINUX — limitações e problemas conhecidos

**Estado do projeto:** protótipo experimental, não indicado para distribuição ou uso como sistema de produção.
**Data desta revisão:** 2026-12-20.
**Escopo:** branch `feat/machinist-mr9a-pro-profile`, PR #8.

Este documento separa implementação existente de validação ainda não demonstrada. A ausência de um problema reproduzido não significa que o componente esteja validado.

## Limitações bloqueadoras

| Área | Estado conhecido | Evidência necessária para fechar |
|---|---|---|
| Build ISO e APT | O script contém verificações de fontes, keyring e opções APT; não há execução CI confirmada para o HEAD atual nesta revisão. | Workflow concluído, logs de atualização APT/assinaturas, ISO e artefatos revisados. |
| Boot e desktop | A configuração e os testes de boot em QEMU descritos historicamente não substituem a validação do HEAD atual; sessão gráfica completa não está comprovada nesta revisão. | Testes BIOS/UEFI aplicáveis, login KDE, Wayland e X11 quando suportado, com logs. |
| Hardware MR9A PRO V1.2 | O auditor é somente leitura e coleta informações disponíveis no sistema. Não comprova funcionamento de todos os sensores, controladores, DIMMs ou recursos da placa. | Execução física na placa, relatório integral e revisão dos avisos/ausências. |
| Rede, áudio, armazenamento e suspensão | Foi implementado um gate estático para pacotes, executáveis, units systemd e fstab de rede/armazenamento no rootfs; sua execução CI ainda não foi confirmada. DHCP, conectividade, detecção física, montagem, áudio e suspensão não foram testados por esse gate. | Workflow aprovado e testes funcionais em VM/hardware representativo, com registros reproduzíveis. |
| Licenças e marcas | O inventário automatizado foi implementado, mas ainda não foi executado sobre uma ISO validada. A licença do código próprio não foi escolhida. | Inventário real, revisão humana de cada lacuna e componente, avisos de terceiros, decisão de licença e revisão de marcas. |
| Assinatura de release | A política OpenPGP está documentada; não há chave/fingerprint de release nem assinatura real. | Chave aprovada e protegida, fingerprint publicado por canal independente e assinatura verificada. |
| Instalador e recuperação | Não considerados aprovados nesta PR. | Instalação em disco descartável, primeiro boot, atualização e recuperação documentados. |
| Secure Boot e firmware | Não existe promessa de compatibilidade universal. O projeto não altera firmware, CMOS, Secure Boot ou parâmetros de baixo nível automaticamente. | Matriz de hardware/firmware e testes específicos antes de qualquer declaração de suporte. |

## Limitações do auditor MR9A

- A coleta depende dos dados expostos pelo kernel, sysfs, DMI/SMBIOS e ferramentas disponíveis no ambiente.
- Ausência de um sensor, atributo ou interface não prova defeito físico; pode refletir falta de driver, suporte do kernel ou exposição pelo firmware.
- Identificação de família de Super I/O ou controlador não equivale a validar telemetria, calibração ou controle de ventoinhas.
- O auditor não deve forçar módulos, executar `sensors-detect`, escrever em registradores, alterar curvas de fan, MSRs, tensões, clocks, timings, PCIe ou CMOS.
- QEMU valida aspectos de boot e integração virtual, não a placa Machinist física.

## Limitações do inventário de licenças

- O relatório identifica pacotes instalados no banco dpkg e a presença do caminho convencional de copyright.
- Arquivo ausente é uma pendência de investigação, não uma conclusão automática de infração.
- Arquivo presente não prova que todos os binários, fontes, firmware, fontes tipográficas, temas, ícones ou assets estejam corretamente licenciados.
- O inventário não é SBOM SPDX/CycloneDX completo, parecer jurídico nem autorização de distribuição.

## Gate estático de rede e armazenamento — 2026-12-20

Foi implementado `scripts/check-live-system.py` para inspecionar pacotes, executáveis, units systemd e entradas de `/etc/fstab` no rootfs extraído do SquashFS. O gate está integrado ao build e possui self-test sintético no validador geral. A execução no workflow ainda precisa ser confirmada.

**Limite:** essa inspeção não inicia serviços, não solicita DHCP, não verifica conectividade, não detecta discos físicos e não monta filesystems. Os testes funcionais em VM/hardware permanecem pendentes.

## Como reportar um problema

Inclua, quando possível:
1. SHA do commit e nome da branch.
2. Modelo/revisão da placa, CPU, GPU e versão de BIOS/UEFI.
3. Configuração de Secure Boot e modo de boot (UEFI/BIOS).
4. Comando executado e saída integral, removendo dados pessoais.
5. Logs relevantes e passos mínimos para reproduzir.
6. Resultado esperado e resultado observado.

Não publique números de série, UUIDs, endereços MAC, chaves, tokens ou dados pessoais.

## Critério de atualização

Cada item só deve ser removido ou marcado como resolvido após evidência vinculada à versão/commit correspondente na `docs/VALIDATION-MATRIX.md`. Mudanças de escopo devem atualizar este documento e o changelog.
