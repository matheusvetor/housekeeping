# 008 — Backups de iPhone e iPad

**Status:** planejada

## Objetivo
Backups locais antigos ocupam muitos GB e a Apple recomenda revê-los.

## Comportamento
- `~/Library/Application Support/MobileSync/Backup/*`, um item por aparelho, com o nome do aparelho e a data (lidos do `Info.plist` do backup), nível `caution`.
- Ação sugerida: gerenciar backups pelo Finder (aparelho conectado → Gerenciar Backups).

## Implementação
- A pasta exige Full Disk Access. Sem ele, mostrar só "não foi possível verificar" com o caminho para dar a permissão.

## Critérios de aceite
- [ ] Mostra o nome do aparelho, não o UUID

## Notas / dúvidas em aberto
- Fonte: [Free up storage space on Mac](https://support.apple.com/102624).
