# 002 — Motor de varredura

**Status:** em andamento

## Objetivo
Medir o que cada regra aponta, rápido, sem efeito colateral e sem pesar no Mac.

## Comportamento
- Uma tarefa por regra (`TaskGroup`), prioridade `.utility`, cancelável.
- Granularidade `path` (a pasta é um item) ou `children` (cada filho é um item, ex.: um cache por app).
- Tamanho alocado (`totalFileAllocatedSize`, com `fileAllocatedSize` como reserva); data = modificação mais recente dentro do item.
- Não segue links simbólicos nem entra em outros volumes; erros de permissão são ignorados.
- `minAge`: só entra o que não é mexido há X dias.

## Implementação
- `DiskScanner` (HousekeepingCore), `struct Sendable` com `home` e `now` injetáveis para teste.

## Critérios de aceite
- [x] Testes: soma de tamanhos, links simbólicos, `minAge`, caminho ausente
- [ ] Medir o tempo numa pasta grande (ex.: `~/Library/Caches` com 50 GB) e registrar aqui
- [ ] Parar no meio quando o agendador pedir (`shouldDefer`)

## Notas / dúvidas em aberto
- Clones APFS e hard links podem contar o mesmo bloco duas vezes; avaliar `fileResourceIdentifierKey` para deduplicar.
- Regras que procuram por padrão (ex.: `node_modules` em qualquer projeto) vão precisar de raízes configuráveis e de limite de profundidade.
