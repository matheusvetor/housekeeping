# 001 — App de barra de menus

**Status:** em andamento (esqueleto pronto)

## Objetivo
Ver de relance quanto dá para liberar e o que é, sem abrir nada além do popover.

## Comportamento
- Ícone de disco na barra (template), com pulso durante a varredura. Sem Dock.
- Popover: resumo (anel de uso do disco e total recuperável), cartões por categoria com etiqueta de segurança, itens com tamanho e "usado há…", Mostrar no Finder e Copiar caminho.
- Rodapé: última varredura, Varrer agora (⌘R), Sair (⌘Q).
- Ajustes (⌘, ou "Settings…" no popover): intervalo (6 h, 12 h, dia, semana), varrer na bateria (desligado por padrão), abrir ao iniciar a sessão (`SMAppService.mainApp`), categorias ativas e itens ignorados. Fica para depois: total ao lado do ícone.

## Janela principal (16/12/2026)
- O popover ficou pequeno para a lista completa. "Open Housekeeping" (⌘O) no rodapé abre a janela, como no Tallo: categorias na barra lateral com tamanho; à direita, cabeçalho (ícone, segurança, efeito, comando, fontes) e tabela ordenável com seleção múltipla, "Show in Finder" (duplo clique), "Copy Path" e "Move to Trash".
- `DockPresence`: ícone no Dock e no ⌘-Tab só enquanto a janela está aberta.
- Cuidado: `.frame(minWidth:minHeight:)` no conteúdo do `NavigationSplitView` empurrava a barra lateral para baixo dos botões da janela (conteúdo mais alto que a janela, centralizado e cortado). Não pôr tamanho mínimo ali.

## Implementação
- `HousekeepingApp.swift`: `MenuBarExtra` com estilo `.window`.
- `AppModel.swift`: estado observável, agrupamento por regra, `scan()` que substitui uma varredura em andamento.
- `MenuContentView.swift`: telas, seguindo `docs/design.md`.

## Critérios de aceite
- [x] `make run` abre o app só na barra de menus, sem ícone no Dock
- [x] Varre ao abrir e mostra DerivedData e caches com tamanho
- [ ] Popover conferido no claro, no escuro e com VoiceOver
- [x] Cena `Settings` com as opções acima

## Notas / dúvidas em aberto
- Feito: janela principal (ver acima).
