# Política de drivers gráficos NVIDIA

**Revisão da política: 26 de dezembro de 2026.** A versão do driver e a lista de GPUs suportadas devem ser revalidadas antes de cada integração; números de versão não devem ser tratados como permanentes.

## Princípios

O BRASIL Linux não instala um driver NVIDIA proprietário ou módulos NVIDIA no sistema live por padrão. O kernel Linux, Mesa e Nouveau fornecem a pilha gráfica inicial para GPUs compatíveis. O pacote Debian `firmware-nvidia-graphics` fornece firmware utilizado por dispositivos atendidos pelo Nouveau; ele **não** instala o driver proprietário NVIDIA, não instala `nvidia-open` e não substitui o módulo do kernel.

A decisão precisa considerar o modelo exato/ID PCI, a arquitetura da GPU, a versão do kernel, o ramo do driver e a disponibilidade de pacotes assinados compatíveis com Debian 13. O nome comercial (por exemplo, “GeForce 700”) sozinho não basta: há placas de arquiteturas diferentes dentro de algumas famílias comerciais.

## Orientação por arquitetura

| Arquitetura | Exemplos indicativos | Orientação |
|---|---|---|
| Anterior a Kepler (Fermi e gerações mais antigas) | Algumas GeForce 400/500 e placas mais antigas | Usar Nouveau quando o chip exato for suportado. Os ramos proprietários correspondentes são muito antigos: 390 foi o último para Fermi e recebeu correções de compatibilidade até o fim de 2022; 340/304 são ainda mais antigos e não têm novas versões planejadas. Não incluir esses ramos na imagem padrão. |
| Kepler | Parte das GeForce 600/700 | Nouveau é a opção padrão para o sistema geral. O ramo proprietário 470 é o último para Kepler, mas é legado; só considerar em uma instalação opcional quando o modelo, a necessidade funcional, o kernel e a manutenção do pacote forem verificados. |
| Maxwell, Pascal e Volta | GTX 750/900, GTX 10, TITAN V e algumas placas profissionais | O módulo aberto da NVIDIA não é compatível com essas arquiteturas. Quando os recursos completos do stack NVIDIA forem necessários, a opção é o módulo proprietário do ramo 580, último ramo a suportá-las. Verificar cuidadosamente a origem e a disponibilidade de pacotes para Trixie; não presumir que o pacote Debian `nvidia-driver` representa o ramo 580. |
| Turing e posteriores (incluindo Ampere, Ada, Hopper e Blackwell) | GTX 16, RTX 20/30/40/50 e GPUs profissionais correspondentes | Preferir os módulos de kernel abertos publicados pela NVIDIA (`nvidia-open`) quando o driver NVIDIA for necessário. Eles são suportados a partir de Turing; a NVIDIA os recomenda para todas as GPUs compatíveis. A documentação atual do ramo 620 descreve os módulos NVIDIA publicados como código aberto com licença dupla MIT/GPLv2; a NVIDIA recomenda o sabor aberto em todas as GPUs compatíveis. |

**Atenção às exceções:** Volta não é Turing; TITAN V/Quadro GV100, por exemplo, pertencem à família Volta e não usam o módulo aberto. Os exemplos de modelos são apenas indicativos: a decisão final deve usar a lista oficial de produtos suportados pelo ramo exato do driver.

## Como distinguir as opções

- **Nouveau:** driver livre integrado ao kernel Linux, com a pilha gráfica Mesa. Desempenho, recursos de gerenciamento de energia, Vulkan e aceleração variam conforme a GPU e o estado do suporte ao chip.
- **Módulos de kernel abertos da NVIDIA (`nvidia-open`):** código de kernel publicado pela NVIDIA, separado do Nouveau. São compatíveis com Turing e gerações posteriores. O restante do stack NVIDIA contém componentes e firmware proprietários.
- **Módulos de kernel proprietários da NVIDIA:** necessários para o stack NVIDIA em Maxwell, Pascal e Volta; o ramo 580 é o último que dá suporte a essas arquiteturas. Ramos legados anteriores atendem a gerações ainda mais antigas, mas não devem ser confundidos com uma solução moderna de uso geral.

## Regras de integração no BRASIL Linux

1. Manter Nouveau e o firmware redistribuível correspondente como caminho inicial quando a GPU for suportada.
2. Não acrescentar `nvidia-driver`, `nvidia-open`, `cuda-drivers`, DKMS proprietário ou instaladores NVIDIA ao manifesto padrão da ISO.
3. Não usar o instalador gráfico `.run`. Quando houver necessidade comprovada de driver NVIDIA, priorizar integração pelo APT de Debian ou pelo repositório APT oficial da NVIDIA, com chave verificada e ramo explicitamente escolhido.
4. Antes de disponibilizar uma instalação opcional, validar o modelo/ID PCI e a matriz oficial de suporte, simular a resolução de dependências APT para Debian 13, conferir headers do kernel e DKMS, assinatura do módulo com Secure Boot, atualizações futuras do kernel e um caminho de recuperação que preserve o acesso ao desktop.
5. Não desativar Secure Boot, não aplicar blacklist de Nouveau nem remover módulos automaticamente sem uma transição validada e reversível. Não misturar os dois sabores dos módulos NVIDIA no mesmo sistema.
6. Testar em hardware real a inicialização gráfica, Wayland/X11 conforme suportado, vídeo/áudio HDMI, PRIME/Optimus quando aplicável, suspensão/retomada e atualização de kernel. QEMU sem GPU NVIDIA não comprova compatibilidade NVIDIA.
7. Apresentar ao usuário uma recomendação clara e uma instalação opcional assistida; nunca instalar um driver proprietário silenciosamente ou apenas porque existe uma GPU NVIDIA.

A auditoria atual `blackstar-hw-audit` coleta identificação PCI e driver em uso, mas isso, sozinho, não constitui uma base de dados de arquiteturas nem autoriza uma instalação automática. A identificação precisa ser associada a dados de suporte mantidos e testados.

## Diagnóstico local somente de leitura

O teste automático `blackstar-test` inclui `blackstar-nvidia-gpu-report.py`. Ele lê a saída local de `lspci -nnk`, seleciona apenas controladores gráficos do fornecedor PCI `10de` e informa o ID PCI exato e o driver de kernel associado. Reconhece separadamente Nouveau, o módulo chamado `nvidia`, ausência de driver e vínculo `vfio-pci`. Em equipamentos híbridos, mostra cada GPU NVIDIA detectada.

O nome do módulo `nvidia` não prova se o sabor de kernel é aberto ou proprietário. O relatório declara essa informação como não verificada e não escolhe um ramo. Não consulta a rede, não instala pacotes, não carrega/descarrega módulos, não altera blacklist, Secure Boot ou configuração do sistema. Uma GPU sem driver ativo gera apenas um aviso para verificação manual do ID PCI e da compatibilidade.

### Ferramentas de detecção avaliadas

- O [NVIDIA nvidia-driver-assistant](https://github.com/NVIDIA/nvidia-driver-assistant) usa uma base de GPUs e tem modo de consulta, mas também oferece `--install`. Na revisão de 26/12/2026, o README ainda lista Debian como não validado (`[ ]`) e o commit upstream mais recente consultado era de 29/01/2025. Não é incorporado como dependência padrão até que a compatibilidade com Debian 13 e os ramos atuais seja verificada.
- O [Debian nvidia-detect](https://packages.debian.org/trixie/nvidia-detect) de Trixie está na versão 550.163.01-2 e recomenda os metapacotes `nvidia-driver` ou `nvidia-tesla-535-driver`. Ele não é usado para decidir entre os ramos NVIDIA 580/620 nem para orientar automaticamente placas mais recentes.

Essas limitações não impedem a coleta do ID PCI e do driver ativo. Elas impedem apenas uma recomendação automática de instalação baseada em informação de suporte incompleta ou desatualizada.

## Referências oficiais e comunitárias

- [NVIDIA — Kernel Modules, Driver Installation Guide 620](https://docs.nvidia.com/datacenter/tesla/driver-installation-guide/620/kernel-modules.html): estado atual dos módulos publicados e orientação de instalação pelo gerenciador de pacotes para Debian.
- [NVIDIA — Debian Driver Installation Guide](https://docs.nvidia.com/datacenter/tesla/driver-installation-guide/latest/debian.html): instalação gerenciada pelo APT para Debian 12/13 e seleção/pinning de ramo.
- [NVIDIA — Unix Driver Archive](https://www.nvidia.com/en-us/drivers/unix/): ramo de produção Linux 620.85.02 na data desta revisão (26/12/2026); a versão atual deve ser consultada no momento da instalação.
- [NVIDIA — Support timeframes for Unix legacy GPU releases](https://nvidia.custhelp.com/app/answers/detail/a_id/3142/kw/display%20manager/related/1): ramos finais 580 (Maxwell/Pascal/Volta), 470 (Kepler), 390 (Fermi) e 340/304 (gerações mais antigas).
- [Debian Packages — nvidia-driver em Trixie](https://packages.debian.org/trixie/nvidia-driver): versão atualmente publicada no arquivo Debian; deve ser consultada de novo antes de uma instalação.
- [Debian Wiki — NvidiaGraphicsDrivers](https://wiki.debian.org/NvidiaGraphicsDrivers): documentação comunitária útil para detalhes de empacotamento e experiência em Trixie; suas recomendações comunitárias não são política oficial do Debian.
