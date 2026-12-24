# Plano de estabilização e prontidão para release

**Revisão:** 24/12/2026  
**Estado:** estabilização em andamento; nenhuma release estável aprovada.  
**Escopo desta revisão:** documentação e critérios. Nenhum pacote, kernel, GRUB, parâmetro de boot, configuração do Calamares ou conteúdo da ISO foi alterado.

## 1. Evidências físicas confirmadas pelo usuário

Os itens abaixo são relatos de testes físicos do usuário e não foram convertidos em afirmações sobre recursos que não foram testados:

| Equipamento | Resultado informado | Limite do registro |
|---|---|---|
| Lenovo ThinkPad T495 | A ISO iniciou em hardware físico. O perfil Calamares também concluiu a instalação; o sistema instalado iniciou. | A instalação pertence ao teste documentado da execução #216. O relato adicional de boot não foi associado a um novo ID de artefato/commit/SHA-256 nem a um modo de firmware específico. |
| Computador Machinist | A ISO iniciou em hardware físico. | Modelo/revisão exatos, execução, commit, SHA-256 e modo BIOS/UEFI/Secure Boot não foram associados ao relato. Isso confirma o boot informado, não a compatibilidade completa da placa. |

No sistema instalado do T495, o usuário informou que APT funciona normalmente e que data/hora sincronizam automaticamente. A captura compartilhada em 23/12/2026 mostra Debian 13 Trixie, Ryzen 7 PRO 3700U, Radeon Vega 10, KDE Plasma 6.3.6/KWin Wayland e conexão Wi-Fi. O usuário também já confirmou testes básicos de internet cabeada, áudio, reprodução de vídeo, USB e pendrives no hardware físico. Não foram anexados logs de todos esses testes.

**Importante:** o registro não associa com segurança todos esses resultados à mesma ISO, ao mesmo commit ou ao artefato atualmente produzido por `main`. Portanto, são evidências físicas válidas do projeto, mas não substituem a validação identificada de uma ISO candidata específica.

## 2. Situação do repositório e do QEMU

A revisão foi iniciada sobre `main` no commit `4ca2e459ce301bcebd2cd85cb2c73e2829f7e5b0` (antes desta atualização documental).

- A instrumentação diagnóstica da PR #64 foi integrada e permanece restrita ao caminho `qemu_diagnostic=true`.
- Os runs diagnósticos #236 (`none`) e #237 (`calamares`) foram executados sobre o commit anterior `640929d`. Eles exibiram problemas/inconclusões em QEMU, incluindo falhas de `llvmpipe` no perfil `none`; não há evidência de que esses eventos ocorram nos dois computadores físicos.
- Os resultados QEMU são mantidos para diagnóstico, mas a matriz diagnóstica completa não será tratada como bloqueio automático para continuar a estabilização física. Um problema reproduzido no hardware ou um defeito que comprometa o objetivo declarado continua exigindo correção.
- A execução manual #239 foi cancelada antes de concluir o build; o job de build terminou como `cancelled` e não há artefatos gerados. Portanto, ela não constitui aprovação nem reprovação funcional da ISO. A execução #238, disparada por push no mesmo commit, também foi cancelada e não produziu candidata validada.

Não reduzir o limite de visibilidade VGA, não transformar resultados inconclusivos em aprovação e não alterar o boot de produção para fazer o QEMU passar.

## 3. Congelamento de escopo

Até a primeira candidata identificada ser validada:

- Não adicionar recursos cosméticos ou aplicativos sem necessidade demonstrada.
- Não alterar `boot=live components`, GRUB, kernel, drivers, firmware, lista de pacotes ou configuração de inicialização.
- Não alterar a integração do Calamares sem bug reproduzível.
- Manter Debian Trixie, fontes APT oficiais, HTTPS e validação de assinaturas.
- Fazer mudanças por branch e PR, com diff pequeno, testes e revisão.
- Preservar a instalação funcional do T495; não usar o sistema instalado como ambiente de experimentação para correções não comprovadas.

## 4. Sequência mínima para uma ISO candidata

1. **Build identificado:** executar o build normal na `main`; guardar commit, ID do workflow, perfil, proveniência, manifesto de pacotes e `SHA256SUMS`. Não usar a variante `qemu_diagnostic=true` como candidata.
2. **Integridade:** baixar a ISO normal e conferir localmente o SHA-256 contra `SHA256SUMS`.
3. **Boot físico da mesma candidata:** iniciar essa exata ISO no T495 e na Machinist; registrar data, firmware/mode usado, commit e SHA-256. Não repetir testes já confirmados sem que a ISO tenha mudado.
4. **Teste da sessão live:** confirmar KDE utilizável, rede, áudio/vídeo e USB nos equipamentos em que esses itens forem relevantes. Registrar separadamente por máquina.
5. **Calamares:** para uma candidata que inclua o instalador, validar o fluxo de instalação no T495 ou em disco de teste apropriado. Após a instalação, confirmar primeiro boot, APT e sincronização de horário. Não inferir Secure Boot pós-instalação a partir do boot da mídia live.
6. **Operações essenciais ainda não relatadas:** verificar reinicialização e desligamento. Fazer Bluetooth e suspensão/retomada somente como validações adicionais de compatibilidade, sem introduzir mudanças preventivas no sistema.
7. **Revisão final:** conferir licenças, avisos de terceiros, notas de versão, problemas conhecidos, proveniência, checksum e política de assinatura antes de qualquer publicação.

Cada resultado deve ser classificado como **aprovado**, **reprovado**, **inconclusivo** ou **não testado**. Não marcar como aprovado algo que só foi inferido.

## 5. Critério para promoção

A ISO continua **experimental** até que uma candidata com commit e SHA-256 próprios conclua os portões aplicáveis da política de estabilidade e tenha seus resultados registrados em `docs/VALIDATION-MATRIX.md`.

Os boots físicos já relatados no T495 e na Machinist não são descartados; eles são mantidos como evidência. O que falta é associá-los a um artefato/commit específico e repetir somente o que for necessário para validar a candidata que se pretende publicar.

Secure Boot físico, BIOS legado, Bluetooth, suspensão/retomada, recuperação e estabilidade prolongada não devem ser anunciados como suportados/aprovados sem testes correspondentes. A ausência desses testes não é, por si só, evidência de defeito; é uma limitação que deve ser declarada conforme o escopo da release.
