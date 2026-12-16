# 001 — App de barra de menus

**Status:** em andamento (esqueleto pronto)

## Objetivo
Ver de relance quanto dá para liberar e o que é, sem abrir nada além do popover.

## Comportamento
- Ícone de disco na barra (template), com pulso durante a varredura. Sem Dock.
- Popover: resumo (anel de uso do disco e total recuperável), cartões por categoria com etiqueta de segurança, itens com tamanho e "usado há…", Mostrar no Finder e Copiar caminho.
- Rodapé: última varredura, Varrer agora (⌘R), Sair (⌘Q).
- Ajustes (a fazer): intervalo, só na tomada, total ao lado do ícone, abrir ao iniciar a sessão, regras ativas.

## Implementação
- `HousekeepingApp.swift`: `MenuBarExtra` com estilo `.window`.
- `AppModel.swift`: estado observável, agrupamento por regra, `scan()` que substitui uma varredura em andamento.
- `MenuContentView.swift`: telas, seguindo `docs/design.md`.

## Critérios de aceite
- [x] `make run` abre o app só na barra de menus, sem ícone no Dock
- [x] Varre ao abrir e mostra DerivedData e caches com tamanho
- [ ] Popover conferido no claro, no escuro e com VoiceOver
- [ ] Cena `Settings` com as opções acima

## Notas / dúvidas em aberto
- Janela principal (estilo Docker Desktop, como no Tallo) só se a lista crescer demais para o popover; reaproveitar o `DockPresence` do Tallo.
