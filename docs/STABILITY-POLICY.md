# Política de estabilidade e releases

## Objetivo

Preservar a última combinação do BLACKSTAR validada em hardware, reduzir regressões e manter atualizações de segurança. Esta política segue práticas documentadas por projetos de distribuição: mudanças revisadas por etapas, testes antes da promoção, proveniência dos pacotes e critérios explícitos para atualizações estáveis.

## Referência conhecida

- A ISO #24, construída a partir do commit `60cda1687886213794a3be08c144a40ca43e5891`, é a referência histórica que o usuário instalou e confirmou funcionar em seu computador.
- A restauração do conteúdo dessa referência foi integrada em `main`; a árvore de arquivos foi preservada, mas os commits posteriores continuam no histórico Git.
- Em 24/12/2026, o usuário confirmou inicialização física da ISO no ThinkPad T495 e em um computador Machinist. Como o relato não foi associado a commit, artefato e SHA-256 específicos, ele é evidência física válida do projeto, mas não aprova automaticamente uma ISO candidata posterior; consulte `docs/RELEASE-STABILIZATION.md`.
- A referência histórica não é automaticamente uma release atualizada nem substitui os testes da ISO recompilada.

## Regras de mudança

1. Não desenvolver diretamente em `main`; usar branches curtas e pull requests.
2. Uma mudança funcional por PR sempre que viável. Evitar agrupar alterações independentes de kernel, boot, drivers, desktop e instalador.
3. Não aceitar regressão de boot, instalação, atualização, rede, armazenamento, sessão gráfica ou segurança.
4. Não enfraquecer CodeQL, validação, assinatura APT, TLS, proteção de branches ou testes para obter CI verde.
5. Manter o conjunto mínimo de parâmetros de boot já aprovado; qualquer alteração deve ter justificativa, diff isolado e testes BIOS/UEFI.
6. Não introduzir repositórios Debian Testing/Unstable nem repositórios de terceiros na imagem estável sem decisão documentada e teste específico.

## Atualizações e snapshots

- Builds de desenvolvimento usam Debian Stable (Trixie) e seus repositórios oficiais, incluindo `trixie-security`, com TLS e verificação de assinaturas APT obrigatórios.
- Não fixar a série a uma atualização pontual (por exemplo, `13.8`): acompanhar as suites `trixie`, `trixie-updates` e `trixie-security` permite receber as correções estáveis publicadas pelo Debian. Registrar a atualização pontual efetiva em cada build, junto à identidade `ID=debian`, `VERSION_ID=13` e `VERSION_CODENAME=trixie`.
- Na revisão de 22 de dezembro de 2026, Debian 13.8 é a atualização Stable mais recente (lançada em 21 de novembro de 2026). Manter Trixie como base até que o Debian publique uma nova versão Stable e a migração seja avaliada em PR separada; não migrar automaticamente para `testing`/Forky.
- Cada build registra commit, execução, versões das ferramentas, fontes APT e inventário completo de pacotes com versões.
- O manifesto registra o estado efetivamente instalado; ele não fixa automaticamente futuras compilações.
- Para investigar ou reproduzir uma build antiga, usar Debian Snapshot com um timestamp e versões de dependências explicitamente registrados. Não fixar permanentemente a imagem publicada em um snapshot antigo: isso impediria receber correções de segurança.
- Não declarar build bit-a-bit reproduzível sem executar duas compilações independentes com ambiente e dependências controlados e comparar os hashes.

## Portões de validação

### Em cada pull request
- Validate repository, sintaxe, formatação e testes dos scripts.
- CodeQL e demais verificações de segurança habilitadas.
- Revisão do diff, permissões, origem das dependências e impacto no boot.
- Não executar código de PR não confiável em jobs privilegiados.

### Para cada ISO candidata
- Build completo e APT atualizado com `trixie-security`.
- Inventário de pacotes, fontes APT, configuração live-build e proveniência preservados como artefatos.
- SHA-256 gerado no build e conferido manualmente no computador após download.
- O único teste funcional automático da ISO é o smoke test de boot BIOS, UEFI e Secure Boot em QEMU, até userspace/login, com logs preservados.
- Todas as demais verificações de conteúdo, pacotes, sessão Plasma, drivers e periféricos são realizadas pelo responsável no computador físico, seguindo `docs/TESTING.md`.
- Teste físico antes de classificar como release estável: boot, sessão live, reinicialização, desligamento, GPU, rede, armazenamento, áudio e periféricos. Não exigir teste de instalação enquanto a ISO não incluir instalador.

Uma aprovação em VM não certifica compatibilidade física. Um build bem-sucedido não certifica sessão gráfica ou instalação. A automação reduzida não deve ser ampliada com novos testes funcionais da ISO sem decisão explícita; o padrão é manter apenas o smoke test de boot.

## Promoção e rollback

- `main` é a linha de integração protegida; não publicar diretamente a partir de branches de feature.
- Uma ISO só pode ser promovida após todos os portões aplicáveis e registro da evidência na matriz de validação.
- Releases devem ser identificadas por tags versionadas e imutáveis, acompanhadas de SHA-256, manifesto de pacotes, commit de origem e notas de versão.
- Manter artefatos e metadados das releases aprovadas para permitir recuperação. Nunca substituir silenciosamente uma ISO já publicada.
- Se uma candidata falhar, interromper a promoção, identificar o commit/alteração e reverter por PR. Não fazer reset/force-push no histórico protegido.
- Uma branch permanente `stable` só deve ser criada depois de aplicar e verificar nela as mesmas proteções de escrita e checks exigidos em `main`. Até lá, tags de release sobre commits aprovados evitam uma falsa sensação de proteção.

## Critérios para uma release estável

Não declarar estável se houver falha de boot/instalação, falha de atualização de segurança, origem de pacotes não verificável, regressão crítica de hardware, ausência de checksum/proveniência ou validação física pendente. A matriz `docs/VALIDATION-MATRIX.md` é a fonte do estado real dos testes.
