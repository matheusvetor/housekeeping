# 005 — Caches e logs do usuário

**Status:** planejada

## Objetivo
Apontar caches e logs antigos, que o macOS também apagaria quando faltasse espaço.

## Comportamento
- `~/Library/Caches/*` sem uso há 30 dias (já existe como regra `user.caches`, nível `review`).
- `~/Library/Logs/*` e `~/Library/Logs/DiagnosticReports` antigos.
- Exceções conhecidas (caches que guardam dados de verdade) entram numa lista de exclusão com justificativa.

## Implementação
- Novas regras no `RuleCatalog`.

## Critérios de aceite
- [ ] Logs com mais de 30 dias aparecem; os recentes, não
- [ ] Exceções documentadas aqui com fonte

## Notas / dúvidas em aberto
- **Logs pendentes:** a página 102624 da Apple, relida em 16/12/2026, não fala de logs (só de caches do sistema no modo de segurança). Achar fonte oficial antes de criar a regra.
- Fontes: [Free up storage space on Mac](https://support.apple.com/102624) ("o macOS limpa caches e logs seguros") e o [File System Programming Guide](https://developer.apple.com/library/archive/documentation/FileManagement/Conceptual/FileSystemProgrammingGuide/MacOSXDirectories/MacOSXDirectories.html).
