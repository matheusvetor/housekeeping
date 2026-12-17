# 018 — Design premium e identidade visual

**Status:** em andamento

## Objetivo
Parecer um app da Apple: discreto, polido e confiável. Diretrizes completas em `docs/design.md`.

## Comportamento
- Feito: resumo com anel de disco e total animado, cartões por categoria, etiquetas de segurança com texto e ícone, hover, menu de contexto, atalhos ⌘R/⌘Q, VoiceOver, Reduzir Movimento e Aumentar Contraste.
- Ícone do app (16/12/2026): disco limpo e brilhante com o anel verde-menta do popover e duas estrelas, sobre gradiente azul → índigo, na grade de ícones do macOS (corpo de 824/1024, cantos de 22,5%). Desenhado por `scripts/make-icon.swift`, como no Tallo.
- A fazer: Liquid Glass nos controles de topo no macOS 26, cena de Ajustes, navegação por setas.

## Implementação
- `MenuContentView.swift`. Skill **macos-design-guidelines** antes de cada mudança de tela.

## Critérios de aceite
- [ ] Conferido no claro e no escuro
- [ ] Conferido com VoiceOver, Reduzir Transparência e Aumentar Contraste
- [x] Ícone do app em todos os tamanhos (16 a 1024 px, conferido em 64 px)

## Notas / dúvidas em aberto
- Referências: menu do CleanMyMac, app nativo do Mole, iStat Menus (densidade), DaisyDisk (mapa).
