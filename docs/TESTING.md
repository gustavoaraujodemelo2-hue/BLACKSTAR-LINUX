# Testes

## Níveis
1. Lint: YAML, Shell e formatação.
2. Build: geração da ISO.
3. Smoke test: presença do arquivo e checksum.
4. VM: boot UEFI/BIOS, desktop e rede.
5. Hardware: GPU, áudio, armazenamento e energia.
6. Performance: benchmarks repetíveis.

## Checklist de release
- [ ] Workflow verde.
- [ ] ISO existe e tem tamanho plausível.
- [ ] SHA-256 calculado e conferido.
- [ ] Boot live em VM.
- [ ] Rede e sessão live.
- [ ] Gráficos e áudio.
- [ ] Instalação validada quando disponível.
- [ ] Regressões analisadas.
- [ ] Notas e limitações publicadas.

CI não substitui teste de boot em VM ou hardware real.
