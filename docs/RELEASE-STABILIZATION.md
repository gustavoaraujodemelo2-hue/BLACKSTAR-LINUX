# Plano de estabilização e prontidão para release

**Revisão:** 24/12/2026  
**Estado:** estabilização em andamento; nenhuma release estável aprovada.  
**Escopo desta revisão:** documentação e critérios. Nenhum pacote, kernel, GRUB, parâmetro de boot, configuração do Calamares ou conteúdo da ISO foi alterado.

## 1. Evidências físicas confirmadas pelo usuário

Os itens abaixo são relatos de testes físicos do usuário e não foram convertidos em afirmações sobre recursos que não foram testados:

| Equipamento | Resultado informado | Limite do registro |
|---|---|---|
| Lenovo ThinkPad T495 | A candidata Calamares #240 iniciou normalmente, conforme confirmação do usuário; a instalação anterior pelo Calamares e o primeiro boot instalado pertencem à ISO #216. | O boot live da #240 foi associado pelo usuário ao run #240; SHA-256 local e modo BIOS/UEFI/Secure Boot não foram informados. A instalação da #240 não foi repetida. |
| Computador Machinist | A candidata Calamares #240 iniciou normalmente, conforme confirmação do usuário. | O boot live foi associado pelo usuário ao run #240; modelo/revisão exatos, SHA-256 local e modo de firmware não foram informados. Isso não certifica a compatibilidade completa da placa. |

No sistema instalado do T495, o usuário informou que APT funciona normalmente e que data/hora sincronizam automaticamente. A captura compartilhada em 23/12/2026 mostra Debian 13 Trixie, Ryzen 7 PRO 3700U, Radeon Vega 10, KDE Plasma 6.3.6/KWin Wayland e conexão Wi-Fi. O usuário também já confirmou testes básicos de internet cabeada, áudio, reprodução de vídeo, USB e pendrives no hardware físico. Não foram anexados logs de todos esses testes.

**Importante:** o registro não associa com segurança todos esses resultados à mesma ISO, ao mesmo commit ou ao artefato atualmente produzido por `main`. Portanto, são evidências físicas válidas do projeto, mas não substituem a validação identificada de uma ISO candidata específica.

## 2. Situação do repositório e do QEMU

A revisão foi iniciada sobre `main` no commit `4ca2e459ce301bcebd2cd85cb2c73e2829f7e5b0` (antes desta atualização documental).

- A instrumentação diagnóstica da PR #64 foi integrada e permanece restrita ao caminho `qemu_diagnostic=true`.
- Os runs diagnósticos #236 (`none`) e #237 (`calamares`) foram executados sobre o commit anterior `640929d`. Eles exibiram problemas/inconclusões em QEMU, incluindo falhas de `llvmpipe` no perfil `none`; não há evidência de que esses eventos ocorram nos dois computadores físicos.
- Os resultados QEMU são mantidos para diagnóstico, mas a matriz diagnóstica completa não será tratada como bloqueio automático para continuar a estabilização física. Um problema reproduzido no hardware ou um defeito que comprometa o objetivo declarado continua exigindo correção.
- A execução manual #239 foi cancelada antes de concluir o build; o job de build terminou como `cancelled` e não há artefatos gerados. Portanto, ela não constitui aprovação nem reprovação funcional da ISO. A execução #238, disparada por push no mesmo commit, também foi cancelada e não produziu candidata validada.

Não reduzir o limite de visibilidade VGA, não transformar resultados inconclusivos em aprovação e não alterar o boot de produção para fazer o QEMU passar.

## 3. Candidata atual — execução #240

A candidata Calamares normal já foi construída:
- Run: [#240](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51682691831).
- Commit: `53806b86e4ef3c1eed050026090586fe0776c15b`.
- Perfil: `calamares`; `qemu_diagnostic=false`.
- Artifact: [blackstar-linux-calamares-installer-prototype-amd64](https://github.com/gustavoaraujodemelo2-hue/BLACKSTAR-LINUX/actions/runs/51682691831/artifacts/17808666729), ID `17808666729`.
- ISO SHA-256: `7445ccfcc9dfe921d21a2137da7068afa0cd30eb485b4e25b8c96418d48aec70`.

Nos três modos QEMU, os screenshots mostram a área de trabalho KDE completa e os JSONs passam as métricas global e central. O marcador serial, porém, não existe na ISO normal sem instrumentação; por isso os três `boot-outcomes` são `INCONCLUSIVE_NO_READINESS_MARKER`. Esse resultado é observacional, não uma aprovação formal do gate serial.

Em 24/12/2026, o usuário confirmou que a candidata identificada como #240 iniciou normalmente no Lenovo ThinkPad T495 e no computador Machinist. Esse é um resultado de boot live reportado em hardware físico para a candidata identificada pelo run #240. O modo BIOS/UEFI/Secure Boot não foi informado e a conferência local do SHA-256 não foi confirmada. A instalação Calamares desta geração também não foi repetida.

**Próximos portões:** confirmar localmente o SHA-256 da ISO baixada e registrar o modo de firmware utilizado em cada computador, se conhecido. Para validar a instalação desta geração no hardware físico, usar um SSD/HDD separado, dedicado ao teste, com pelo menos 40 GiB e sem dados importantes. Não instalar no disco de uso diário do T495; sempre que possível, desconectá-lo temporariamente durante o teste. Uma VM QEMU/KVM com disco virtual descartável pode ser usada como pré-verificação opcional, mas não substitui a validação física planejada. A instalação anterior da #216 não aprova automaticamente a instalação da #240.

## 4. Congelamento de escopo

Até a primeira candidata identificada ser validada:

- Não adicionar recursos cosméticos ou aplicativos sem necessidade demonstrada.
- Não alterar `boot=live components`, GRUB, kernel, drivers, firmware, lista de pacotes ou configuração de inicialização.
- Não alterar a integração do Calamares sem bug reproduzível.
- Manter Debian Trixie, fontes APT oficiais, HTTPS e validação de assinaturas.
- Fazer mudanças por branch e PR, com diff pequeno, testes e revisão.
- Preservar a instalação funcional do T495; não usar o sistema instalado como ambiente de experimentação para correções não comprovadas.

## 5. Sequência mínima para uma ISO candidata

1. **Build identificado:** executar o build normal na `main`; guardar commit, ID do workflow, perfil, proveniência, manifesto de pacotes e `SHA256SUMS`. Não usar a variante `qemu_diagnostic=true` como candidata.
2. **Integridade:** baixar a ISO normal e conferir localmente o SHA-256 contra `SHA256SUMS`.
3. **Boot físico da mesma candidata:** iniciar essa exata ISO no T495 e na Machinist; registrar data, firmware/mode usado, commit e SHA-256. Não repetir testes já confirmados sem que a ISO tenha mudado.
4. **Teste da sessão live:** confirmar KDE utilizável, rede, áudio/vídeo e USB nos equipamentos em que esses itens forem relevantes. Registrar separadamente por máquina.
5. **Calamares (hardware físico):** validar a candidata em um SSD/HDD separado, dedicado ao teste, com pelo menos 40 GiB e sem dados importantes, preferencialmente começando por UEFI/GPT. Não instalar no disco de uso diário do T495; sempre que possível, desconectá-lo temporariamente durante o teste. Confirmar cuidadosamente o modelo/capacidade do disco de destino antes de aplicar o particionamento. Se houver dúvida, cancelar. Confirmar conclusão da instalação, primeiro boot, login Plasma, rede, Discover, APT sem fontes duplicadas/erros de assinatura e sincronização automática do horário. Uma VM QEMU/KVM sem acesso aos discos físicos do host pode ser usada como pré-verificação opcional, sem substituir a validação em hardware real. Depois de aprovar o ciclo UEFI básico, avaliar BIOS/Legacy e Secure Boot em testes separados, se fizerem parte do escopo. Não inferir Secure Boot pós-instalação a partir do boot da mídia live.
6. **Operações essenciais ainda não relatadas:** verificar reinicialização e desligamento. Fazer Bluetooth e suspensão/retomada somente como validações adicionais de compatibilidade, sem introduzir mudanças preventivas no sistema.
7. **Revisão final:** conferir licenças, avisos de terceiros, notas de versão, problemas conhecidos, proveniência, checksum e política de assinatura antes de qualquer publicação.

Cada resultado deve ser classificado como **aprovado**, **reprovado**, **inconclusivo** ou **não testado**. Não marcar como aprovado algo que só foi inferido.

## 6. Critério para promoção

A ISO continua **experimental** até que uma candidata com commit e SHA-256 próprios conclua os portões aplicáveis da política de estabilidade e tenha seus resultados registrados em `docs/VALIDATION-MATRIX.md`.

O boot físico da candidata #240 já foi associado ao run correspondente pelo relato do usuário e registrado nos dois computadores. Ainda faltam a confirmação local do SHA-256, a identificação do modo de firmware e os testes funcionais/instalação que forem exigidos para o escopo de release. Repetir somente o que for necessário; não transferir a aprovação de boot para recursos não testados.

Secure Boot físico, BIOS legado, Bluetooth, suspensão/retomada, recuperação e estabilidade prolongada não devem ser anunciados como suportados/aprovados sem testes correspondentes. A ausência desses testes não é, por si só, evidência de defeito; é uma limitação que deve ser declarada conforme o escopo da release.
