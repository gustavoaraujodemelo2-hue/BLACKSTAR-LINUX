# Construção

## Requisitos
A construção inicial usa runner Linux do GitHub Actions. live-build precisa de privilégios e espaço em disco; limites do runner podem exigir runner maior ou auto-hospedado.

## Build local opcional
Em Debian compatível, instale live-build, debootstrap, xorriso e squashfs-tools. Execute:

```bash
sudo ./scripts/build-iso.sh
```

## Build automatizada
O workflow .github/workflows/build-iso.yml constrói a imagem sob demanda e em alterações relevantes. O primeiro build é experimental.

## Reprodutibilidade
Registrar suite, arquitetura, data, versões de pacotes, commit e logs. Para reprodutibilidade estrita será necessário congelar snapshots e versões.

## Falhas
Anexar logs do workflow. Não concluir a fase se o workflow falhar ou se a ISO não inicializar em VM.
