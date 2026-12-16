# 015 — Notificações

**Status:** planejada

## Objetivo
Avisar só quando importa.

## Comportamento
- Disco com menos de X% livre (padrão 10%) ou recuperável acima de Y GB (padrão 20 GB).
- No máximo uma notificação por semana por motivo; desativável.

## Implementação
- `UserNotifications`, pedindo permissão só quando a pessoa ativar.

## Critérios de aceite
- [ ] Nenhuma notificação para varreduras de rotina
