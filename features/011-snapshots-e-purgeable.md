# 011 — Snapshots locais e espaço purgeable

**Status:** planejada

## Objetivo
Explicar por que o espaço "disponível" e o "livre" diferem, sem prometer o que não dá para medir.

## Comportamento
- Só informativo: quantos snapshots locais existem e o espaço "disponível para uso importante".
- Texto curto explicando que o macOS libera isso sozinho quando precisa.

## Implementação
- `DiskInfo` já usa `volumeAvailableCapacityForImportantUsage`.
- Snapshots: `tmutil listlocalsnapshots /` (só leitura). O tamanho não é exposto.

## Critérios de aceite
- [ ] Nada aqui entra no total recuperável

## Notas / dúvidas em aberto
- Fontes em `docs/pesquisa-de-mercado.md` (Eclectic Light e fórum da Apple): o valor purgeable não tem definição oficial.
