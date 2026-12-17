# 004 — Varredura periódica

**Status:** em andamento

## Objetivo
A lista estar atualizada sem a pessoa pedir e sem gastar bateria.

## Comportamento
- A cada 24 h (opções: 6 h, 12 h, 24 h, 7 dias), no momento que o sistema escolher.
- Por padrão só na tomada. Também ao acordar o Mac (se a última varredura for antiga) e no botão Varrer agora.

## Implementação
- `ScanScheduler` com `NSBackgroundActivityScheduler` (`repeats`, `interval`, `tolerance`, `.utility`). Já existe, com 24 h fixas.
- Feito: intervalo nos ajustes (`SettingsKey.scanInterval`), reaplicado na hora por `AppModel.restartScheduler()`; na bateria (`IOPSGetProvidingPowerSourceType`) a varredura periódica é pulada, a menos que a pessoa ative. "Scan Now" e a varredura ao abrir sempre rodam.
- A fazer: `shouldDefer` dentro do `DiskScanner`, guardar a última varredura em `~/Library/Application Support/Housekeeping/`.

## Critérios de aceite
- [x] Mudar o intervalo nos ajustes vale na hora
- [x] Na bateria, não varre (a menos que ativado)
- [ ] Reabrir o app mostra o último resultado imediatamente

## Notas / dúvidas em aberto
- Referência: [NSBackgroundActivityScheduler](https://developer.apple.com/documentation/foundation/nsbackgroundactivityscheduler).
