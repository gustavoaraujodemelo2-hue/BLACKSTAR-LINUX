# ThinkPad T495 — avaliação isolada de TLP-PD no Debian Trixie

**Data da avaliação:** 25/12/2026  
**Escopo:** documentação e planejamento de teste. Nenhum pacote foi instalado e nenhuma configuração do T495 ou da ISO foi alterada.

## Conclusão atual

O Debian Trixie Backports publica `tlp` e `tlp-pd` na versão `1.10.2-2~bpo13+1`. O pacote `tlp-pd` implementa a interface D-Bus de perfis de energia usada por ambientes gráficos e, em conjunto com TLP, substitui `power-profiles-daemon`. O pacote depende da versão correspondente exata do TLP e de `polkitd`, `python3` e `python3-gi`.

O TLP é capaz de configurar governadores CPUFreq quando o driver ativo é `acpi-cpufreq`. A documentação do TLP lista, para esse driver, opções como `schedutil`, `powersave`, `performance`, `ondemand` e `conservative`, mas a disponibilidade real depende do kernel e deve ser lida em `scaling_available_governors` ou por `tlp-stat -p`.

Isso torna o TLP-PD uma alternativa tecnicamente plausível para oferecer controles de perfil no KDE mesmo quando o T495 não expõe AMD P-State/EPP. **Isso não habilita AMD P-State, não cria CPPC/_CPC e não fornece o backend AMD EPP do power-profiles-daemon.** É uma camada alternativa de política de energia baseada nos controles que o kernel realmente disponibiliza.

Ainda não há prova de que a troca melhorará autonomia, temperatura ou desempenho no T495. É necessário validar o comportamento e medir o consumo em hardware real antes de recomendar ou adotar a solução.

## Situação confirmada do T495

Dados fornecidos pelo usuário a partir do sistema instalado:

- CPU Ryzen 7 PRO 3700U.
- BIOS 1.36.
- Kernel `6.12.122+deb13-amd64`.
- `power-profiles-daemon` e `powerdevil` instalados; serviço do PPD ativo.
- TLP não instalado.
- `acpi-cpufreq` ativo e governador atual `schedutil` nas oito políticas CPUFreq.
- `powerprofilesctl` mostra `placeholder` para os perfis disponíveis.
- A interface KDE mostra “Power profile: Not available”.

A disponibilidade de governadores para este kernel ainda não foi fornecida pelo usuário. Não inferir a lista a partir do nome do driver nem de documentação de outra máquina.

## Nova coleta do usuário — governadores CPUFreq e índice APT (25/12/2026)

O usuário executou a coleta somente-leitura no sistema instalado do T495. Em todas as políticas CPUFreq de `policy0` a `policy7`, reportou:

- driver: `acpi-cpufreq`;
- governor atual: `schedutil`;
- governadores disponíveis: somente `performance schedutil`.

Isso confirma que não há governor `powersave`, `ondemand` ou `conservative` disponível no estado atual do kernel. A própria documentação do TLP orienta selecionar somente governadores presentes em `scaling_available_governors`/`tlp-stat -p`; exemplos que configuram `powersave` não podem ser copiados para esta máquina. O TLP 1.10 usa os sufixos `_AC`, `_BAT` e `_SAV` para configuração de governor; a partir de 1.11 os nomes foram renomeados para `_PRF`, `_BAL` e `_SAV`.

Consequência: com base apenas no CPUFreq, o sistema tem duas opções selecionáveis, e não três. `schedutil` já está ativo; `performance` é a única alternativa disponível. Não definir automaticamente `performance` em modo AC nem em perfil performance, e não atribuir `powersave` a balanced ou power-saver. Isso poderia impor política de frequência inadequada e não cria suporte a AMD P-State/EPP. Uma implementação TLP-PD poderia apresentar os perfis KDE via D-Bus, mas não se deve afirmar que os três perfis proporcionarão três estados CPU distintos. Outras categorias de ajuste do TLP existem, mas não foram avaliadas nem devem ser habilitadas sem teste específico.

O usuário também forneceu a saída de `apt-cache policy`:
- `tlp`: instalado nenhum; candidato `1.8.0-1`, vindo de `trixie/main`.
- `power-profiles-daemon`: instalado/candidato `0.30-1.1`, vindo de `trixie/main`.
- `tlp-pd`: não encontrado no índice APT local.

O Debian publica `tlp` e `tlp-pd` `1.10.2-2~bpo13+1` no Trixie Backports, e `tlp-pd` depende exatamente da mesma versão do TLP. A saída do usuário não mostra esse Backports como fonte candidata. Isso pode significar que a suíte não está configurada ou que os índices locais ainda não foram atualizados; a saída isolada não permite distinguir as duas situações. Não adicionar Backports nem instalar nada antes de decidir se o teste isolado ainda se justifica.

### Reavaliação da recomendação

A coleta reduz a vantagem esperada de TLP-PD para este caso. Ele continua tecnicamente capaz de expor uma interface de perfis no KDE, mas o único controle de governor alternativo ao padrão `schedutil` é `performance`. Como o objetivo é resolver uma limitação de backend AMD de hardware, TLP-PD não é uma correção equivalente e não deve ser instalado no sistema diário somente para fazer o seletor desaparecer.

**Decisão atual:** não instalar TLP/TLP-PD, não adicionar Trixie Backports à instalação diária e não modificar o perfil CPUFreq. Manter `acpi-cpufreq + schedutil` e o `power-profiles-daemon` existente. Só considerar teste TLP-PD em instalação separada se houver interesse em avaliar o conjunto de políticas de economia do TLP — não como solução presumida para AMD P-State ou como requisito do BRASIL.

## Nova coleta CPPC/ACPI — ThinkPad T495 (26/12/2026)

O usuário coletou as flags da CPU e extraiu as tabelas ACPI diretamente do ThinkPad T495:

- CPU: Ryzen 7 PRO 3700U, Family 23 / Model 24 / Stepping 1 em decimal (Family `17h` / Model `18h`).
- A flag `hw_pstate` aparece em `/proc/cpuinfo`.
- A flag `cppc` não apareceu em `/proc/cpuinfo`; isoladamente, isso não prova ausência de CPPC.
- `acpidump -o` gerou um dump de aproximadamente 775 KiB.
- `acpixtract -a` extraiu a DSDT e nove SSDTs, incluindo uma SSDT identificada pelo fornecedor `AMD`.
- O usuário desassemblou a DSDT e as nove SSDTs. A busca por `_CPC` nas fontes ASL geradas não encontrou o objeto.
- O sistema não expõe `/sys/devices/system/cpu/amd_pstate/status` nem a interface ACPI `platform_profile`.

A presença de `hw_pstate` não equivale a CPPC. O código upstream do AMD P-State contém uma restrição explícita para Family 17h com modelo inferior a `30h`; o Model `18h` do Ryzen 7 PRO 3700U está dentro dessa faixa. A ausência de `_CPC` no conjunto DSDT/SSDT exportado é uma segunda barreira para a implementação CPPC por ACPI compartilhada. **Não remover a proteção de família/modelo nem forçar a inicialização do AMD P-State.**

Esta evidência sustenta manter o AMD P-State fora do escopo de uma modificação específica para o T495 com a BIOS atualmente testada. Ela não demonstra que CPUFreq esteja quebrado: o driver em uso continua sendo `acpi-cpufreq` com `schedutil`.

## Diagnóstico adicional de CPUFreq (somente leitura)

Foi adicionado `scripts/blackstar-t495-cpufreq-report.py` ao fluxo de auditoria. Ele consulta por política CPUFreq:

- CPUs relacionadas/afetadas;
- driver e governor ativos;
- lista de governors disponíveis;
- frequências mínima/máxima do hardware e limites mínimo/máximo da política;
- frequência corrente reportada pelo kernel, com aviso de que não é necessariamente o clock físico instantâneo;
- limite informado pelo firmware, quando exposto;
- preferências de energia/desempenho, quando disponíveis;
- interface global de permissão de boost, estado AMD P-State e perfil ACPI, quando expostos.

O utilitário é somente de leitura, não usa `sudo`, não altera governors, limites, boost, BIOS, GRUB ou serviços, e não presume que atributos ausentes estejam desativados. A permissão de boost em `/sys/devices/system/cpu/cpufreq/boost` não prova que o hardware esteja usando boost naquele momento.

A próxima decisão sobre qualquer política de CPU deve aguardar a coleta desses valores reais. Não definir frequência máxima, desativar boost, escolher `performance` ou substituir o PPD com base apenas no nome do processador ou em exemplos de outras máquinas.

## Pacotes do Debian

- Trixie Stable: o pacote TLP está na série 1.8.0; não há `tlp-pd` publicado no Trixie Stable.
- Trixie Backports: `tlp` e `tlp-pd` estão publicados como `1.10.2-2~bpo13+1`.
- O `tlp-pd` de Backports depende do `tlp` exatamente na mesma versão, além de `polkitd`, `python3` e `python3-gi`.

A política de Backports recomenda selecionar explicitamente a suíte ao instalar pacotes, em vez de promover indiscriminadamente todos os pacotes de Backports para o sistema Stable.

## Compatibilidade com o backend atual

O TLP documenta suporte a configuração de governor com `acpi-cpufreq`, sem exigir que esse driver seja substituído por AMD P-State. O driver `acpi-cpufreq` não oferece os modos de operação do `amd-pstate`; por isso, uma implementação TLP pode controlar apenas os parâmetros que o driver atual expõe.

Para TLP 1.10.x, os nomes de configuração relevantes para governadores são:

- `CPU_SCALING_GOVERNOR_ON_AC`
- `CPU_SCALING_GOVERNOR_ON_BAT`
- `CPU_SCALING_GOVERNOR_ON_SAV`

Não definir valores até obter a lista real de governadores e medir o resultado. O `schedutil` já ativo é o governador padrão moderno do kernel para diversas configurações; não há fundamento para substituí-lo automaticamente por `performance` ou `powersave`.

O `tlp-pd` apresenta perfis por meio da API D-Bus compatível com o PPD; o backend TLP aplica as configurações correspondentes. A existência do seletor na interface não prova, por si só, que os três perfis produzam diferenças úteis no hardware. O teste deve verificar os valores aplicados em cada modo.

## Conflito e reversibilidade

A instalação do TLP remove o pacote padrão `power-profiles-daemon`; o `tlp-pd` substitui sua interface, não deve ser executado em paralelo com o PPD. A documentação do projeto TLP também declara conflito entre `tlp-pd` e `tuned-ppd`.

Por esse motivo:

- Não instalar TLP ou TLP-PD no sistema instalado de uso diário do usuário para esta investigação.
- Não instalar TLP-PD em paralelo com `power-profiles-daemon`.
- Não adicionar TLP/TLP-PD aos manifestos da ISO universal do BRASIL nesta etapa.
- Não substituir o kernel, editar GRUB, forçar governor, ativar `amd_pstate=active`, alterar BIOS/UEFI ou configurar limites de bateria.
- Testar apenas numa instalação descartável e separada, preferencialmente em SSD externo/USB de teste, após confirmar a lista de governadores.
- Antes de adotar, verificar Wi-Fi, Bluetooth, USB, suspensão/retomada, alternância AC/bateria, autonomia, temperatura e desempenho; comparar nas mesmas condições e manter um caminho de retorno para o PPD original.

Se a avaliação não for claramente vantajosa ou introduzir regressões, manter o PPD padrão e aceitar que o seletor de perfis fique indisponível nesse modelo. A funcionalidade de bateria, brilho e suspensão do PowerDevil não deve ser confundida com o backend de perfis.

## Próxima coleta — somente leitura

Depois de obter a branch atualizada do repositório BRASIL Linux, execute no ThinkPad T495 instalado, sem `sudo`:

```bash
python3 scripts/blackstar-t495-cpufreq-report.py
```

O relatório apresenta os limites e os controles que o kernel realmente expõe em cada política CPUFreq. A coleta não altera serviços, governors, limites, boost ou arquivos. Compartilhar a saída para decidir se existe algum controle adicional utilizável no T495. Não executar comandos de instalação nem aplicar limites manualmente nesta etapa.

## Teste isolado planejado — não executar no sistema diário

Após revisar a saída acima, preparar uma instalação Debian Trixie de teste em disco externo/USB separado. Nessa instalação, habilitar apenas o repositório oficial Trixie Backports com a chave oficial do Debian e consultar a simulação do APT antes de instalar. A proposta de instalação a avaliar é `tlp` + `tlp-pd` selecionados explicitamente de `trixie-backports`; confirmar que o APT remove apenas o PPD do ambiente de teste e não promove atualizações não relacionadas.

No ambiente separado:
1. Registrar estado inicial com `powerprofilesctl`, `tlp-stat -p` e `tlp-stat -s`.
2. Verificar quais opções cada perfil realmente aplica, sem inserir limites de frequência ou governors não presentes na lista.
3. Alternar Performance, Balanced e Power Saver pela interface KDE, conferindo os parâmetros após cada seleção.
4. Medir desempenho e consumo em condições reproduzíveis, em AC e bateria, e repetir suspensão/retomada.
5. Rejeitar o teste se houver regressão térmica, de autonomia, rede, áudio, suspensão ou estabilidade.
6. Ao terminar, desligar e voltar ao sistema original. Não copiar configurações de teste para a instalação de uso diário sem análise.

Apenas após resultado físico documentado decidir se TLP-PD deve ser oferecido como opção específica de hardware. Não transformar este teste numa dependência universal do BRASIL.

## Referências

- Debian — [tlp no Trixie Backports](https://packages.debian.org/trixie-backports/amd64/utils/tlp).
- Debian — [tlp-pd no Trixie Backports](https://packages.debian.org/trixie-backports/tlp-pd).
- Debian — [pacotes do fonte TLP por suíte](https://packages.debian.org/source/tlp).
- TLP — [instalação no Debian e observação sobre remoção do PPD](https://linrunner.de/tlp/installation/debian.html).
- TLP — [configurações de CPU e governadores por driver](https://linrunner.de/tlp/settings/processor.html).
- TLP — [comparação e compatibilidade com power-profiles-daemon](https://linrunner.de/tlp/faq/ppd.html).
- Debian Backports — [instruções oficiais](https://backports.debian.org/Instructions/).
