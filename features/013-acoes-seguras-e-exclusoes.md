# 013 — Ações seguras e lista de exclusões

**Status:** em andamento (Lixeira e ignorar prontos; falta "ignorar" no popover)

## Objetivo
Ajudar a agir sem que o app apague nada.

## Comportamento
- Por item: Mostrar no Finder (já existe), Copiar caminho (já existe), Copiar comando sugerido, Ignorar este item, Ignorar esta regra.
- Ajustes: lista de exclusões editável.

## Decisão: só Lixeira, nunca apagar direto
- 16/12/2026, primeira decisão: o Housekeeping só listaria.
- 16/12/2026, revista a pedido do usuário: **Mover para a Lixeira**, com confirmação, só para regras `safe` e `review` com pastas. Itens `caution` (backups, volumes do Docker, Downloads), o Docker e a própria Lixeira continuam só com Mostrar no Finder e o comando para copiar. Nada é apagado direto e nenhum comando de limpeza é executado.
- 17/12/2026, revista a pedido do usuário: **Downloads antigos** podem ir para a Lixeira, com aviso de que podem ser a única cópia. **Docker**: remove **só os itens selecionados** (⌘A seleciona todos), depois de uma confirmação dizendo que não tem volta. Vale para imagens sem uso, contêineres parados e cache de build. Volumes e backups do iOS continuam só para copiar ou mostrar no Finder.
- 17/12/2026, pedido do usuário: **Esvaziar a Lixeira** pelo app. O app pede ao Finder o próprio "Empty Trash", depois de uma confirmação ("Permanently erase N items"). Na primeira vez, o macOS pede permissão de Automação para controlar o Finder.
- Mover para a Lixeira não libera espaço até a pessoa esvaziá-la; a confirmação diz isso.

## Feito
- `TrashMover` (HousekeepingCore): confere `Rule.allowsMoveToTrash` e se o caminho está dentro das pastas da regra; usa `FileManager.trashItem`. Testes cobrem a política, caminhos de fora e um item movido de verdade.
- Janela: botão "Move to Trash" (⌘⌫) e menu de contexto, com seleção múltipla e confirmação (quantidade e tamanho). Falhas aparecem num alerta.

- Ignorar (17/12/2026): `IgnoreList` (HousekeepingCore) guarda ids de item (`ruleID:caminho`, para ignorar a pasta só naquela regra) e ids de regra, em `UserDefaults` (JSON). O `DiskScanner` pula regras e itens ignorados antes de medir, então ignorar também poupa trabalho. Na janela: "Ignore" no menu de contexto da tabela e "Ignore This Category" na barra lateral. Nos ajustes, aba "Ignored": liga e desliga categorias e mostra de novo os itens (voltam na próxima varredura).

## Implementação
- `IgnoreList` + `DiskScanner.scan(rules:ignoring:)`; Docker filtrado depois do `docker system df`.

## Critérios de aceite
- [x] Item ignorado não volta na próxima varredura (teste)
- [x] Teste garante que regras `caution` (exceto Downloads), Docker e Lixeira não são movidas e que caminhos fora da regra são recusados
- [x] Teste garante que a remoção no Docker atinge só o item escolhido, nunca volumes, e recusa ids que pareçam opções
- [x] Ignorar item ou regra
