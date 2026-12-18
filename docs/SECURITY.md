# Segurança

## Princípios
- Usar repositórios Debian oficiais e fontes aprovadas.
- Manter dependências atualizadas.
- Aplicar privilégio mínimo em Actions.
- Não armazenar tokens, chaves privadas ou credenciais.
- Validar downloads e publicar SHA-256.
- Revisar scripts executados como root.

## Sistema
Avaliar AppArmor, firewall, serviços ativos, atualizações de segurança e permissões. Não declarar hardening concluído sem testes.

## GitHub Actions
- Definir permissões mínimas por workflow.
- Fixar actions por SHA em pipeline de produção.
- Evitar executar código não confiável com secrets disponíveis.
- Não conceder write permissions a jobs de PR sem necessidade.

## Reporte
Até existir canal dedicado, reporte vulnerabilidades ao mantenedor em privado. Não publique detalhes exploráveis antes de correção coordenada.
