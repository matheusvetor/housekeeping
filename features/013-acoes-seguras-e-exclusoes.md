# 013 — Ações seguras e lista de exclusões

**Status:** em andamento (Mover para a Lixeira pronto; ignorar itens pendente)

## Objetivo
Ajudar a agir sem que o app apague nada.

## Comportamento
- Por item: Mostrar no Finder (já existe), Copiar caminho (já existe), Copiar comando sugerido, Ignorar este item, Ignorar esta regra.
- Ajustes: lista de exclusões editável.

## Decisão: só Lixeira, nunca apagar direto
- 16/12/2026, primeira decisão: o Housekeeping só listaria.
- 16/12/2026, revista a pedido do usuário: **Mover para a Lixeira**, com confirmação, só para regras `safe` e `review` com pastas. Itens `caution` (backups, volumes do Docker, Downloads), o Docker e a própria Lixeira continuam só com Mostrar no Finder e o comando para copiar. Nada é apagado direto e nenhum comando de limpeza é executado.
- Mover para a Lixeira não libera espaço até a pessoa esvaziá-la; a confirmação diz isso.

## Feito
- `TrashMover` (HousekeepingCore): confere `Rule.allowsMoveToTrash` e se o caminho está dentro das pastas da regra; usa `FileManager.trashItem`. Testes cobrem a política, caminhos de fora e um item movido de verdade.
- Janela: botão "Move to Trash" (⌘⌫) e menu de contexto, com seleção múltipla e confirmação (quantidade e tamanho). Falhas aparecem num alerta.

## Implementação
- Exclusões em `UserDefaults` (caminhos e ids de regra); o `DiskScanner` as recebe como filtro.

## Critérios de aceite
- [ ] Item ignorado não volta na próxima varredura
- [x] Teste garante que regras `caution`, Docker e Lixeira não são movidas e que caminhos fora da regra são recusados
- [ ] Ignorar item ou regra
