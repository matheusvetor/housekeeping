# 018 — Design premium e identidade visual

**Status:** em andamento

## Objetivo
Parecer um app da Apple: discreto, polido e confiável. Diretrizes completas em `docs/design.md`.

## Comportamento
- Feito: resumo com anel de disco e total animado, cartões por categoria, etiquetas de segurança com texto e ícone, hover, menu de contexto, atalhos ⌘R/⌘Q, VoiceOver, Reduzir Movimento e Aumentar Contraste.
- A fazer: ícone do app, Liquid Glass nos controles de topo no macOS 26, cena de Ajustes, navegação por setas.

## Implementação
- `MenuContentView.swift`. Skill **macos-design-guidelines** antes de cada mudança de tela.

## Critérios de aceite
- [ ] Conferido no claro e no escuro
- [ ] Conferido com VoiceOver, Reduzir Transparência e Aumentar Contraste
- [ ] Ícone do app em todos os tamanhos

## Notas / dúvidas em aberto
- Referências: menu do CleanMyMac, app nativo do Mole, iStat Menus (densidade), DaisyDisk (mapa).
