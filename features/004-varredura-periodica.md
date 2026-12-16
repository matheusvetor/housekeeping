# 004 — Varredura periódica

**Status:** planejada

## Objetivo
A lista estar atualizada sem a pessoa pedir e sem gastar bateria.

## Comportamento
- A cada 24 h (opções: 6 h, 12 h, 24 h, 7 dias), no momento que o sistema escolher.
- Por padrão só na tomada. Também ao acordar o Mac (se a última varredura for antiga) e no botão Varrer agora.

## Implementação
- `ScanScheduler` com `NSBackgroundActivityScheduler` (`repeats`, `interval`, `tolerance`, `.utility`). Já existe, com 24 h fixas.
- A fazer: `shouldDefer` dentro do `DiskScanner`, condição de energia (`IOPSCopyPowerSourcesInfo`), guardar a última varredura em `~/Library/Application Support/Housekeeping/`.

## Critérios de aceite
- [ ] Mudar o intervalo nos ajustes vale na hora
- [ ] Na bateria, não varre (a menos que ativado)
- [ ] Reabrir o app mostra o último resultado imediatamente

## Notas / dúvidas em aberto
- Referência: [NSBackgroundActivityScheduler](https://developer.apple.com/documentation/foundation/nsbackgroundactivityscheduler).
