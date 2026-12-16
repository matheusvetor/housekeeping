# 013 — Ações seguras e lista de exclusões

**Status:** planejada

## Objetivo
Ajudar a agir sem que o app apague nada.

## Comportamento
- Por item: Mostrar no Finder (já existe), Copiar caminho (já existe), Copiar comando sugerido, Ignorar este item, Ignorar esta regra.
- Ajustes: lista de exclusões editável.

## Decisão: o app nunca remove
Foi uma escolha de produto (16/12/2026): o Housekeeping só lista. Sem "Mover para a Lixeira", sem executar comandos de limpeza. Isso é a base da confiança e o principal diferencial diante de CleanMyMac, Mole e ClearDisk.

## Implementação
- Exclusões em `UserDefaults` (caminhos e ids de regra); o `DiskScanner` as recebe como filtro.

## Critérios de aceite
- [ ] Item ignorado não volta na próxima varredura
- [ ] Teste garante que o código de produção não chama APIs de remoção
