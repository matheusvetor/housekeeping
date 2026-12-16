# 014 — Histórico e tendência

**Status:** planejada

## Objetivo
Mostrar o que está crescendo ("Docker cresceu 8 GB na semana").

## Comportamento
- Guarda o total por regra a cada varredura (90 dias).
- No cartão: variação desde a semana passada; minigráfico ao expandir.

## Implementação
- JSON pequeno em `~/Library/Application Support/Housekeeping/history.json` (um ponto por regra por dia).

## Critérios de aceite
- [ ] Sem crescimento ilimitado do arquivo
