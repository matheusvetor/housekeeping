# 002 — Motor de varredura

**Status:** em andamento

## Objetivo
Medir o que cada regra aponta, rápido, sem efeito colateral e sem pesar no Mac.

## Comportamento
- Uma regra por vez, QoS `.background`, cancelável. Lenta de propósito: o app não pode pesar no Mac.
- Granularidade `path` (a pasta é um item) ou `children` (cada filho é um item, ex.: um cache por app).
- Tamanho alocado (`totalFileAllocatedSize`, com `fileAllocatedSize` como reserva); data = modificação mais recente dentro do item.
- Não segue links simbólicos nem entra em outros volumes; erros de permissão são ignorados.
- `minAge`: só entra o que não é mexido há X dias. A medição para no primeiro arquivo recente, porque o item já não vai entrar.

## Implementação
- `DiskScanner` (HousekeepingCore), `struct Sendable` com `home` e `now` injetáveis para teste.

## Critérios de aceite
- [x] Testes: soma de tamanhos, links simbólicos, `minAge`, caminho ausente
- [x] Medir e registrar (abaixo)
- [ ] Parar no meio quando o agendador pedir (`shouldDefer`)

## Medições (16/12/2026, este Mac)
`ScanBenchmark` e `/usr/bin/time -l` no app, varredura completa ao abrir:

| | Antes | Depois |
|---|---|---|
| `user.caches` | 48,9 s | 0,46 s (mesmos 130 itens, 2 GB) |
| CPU total do app (usuário + sistema) | 9,8 s | 1,0 s |
| Instruções | 44,6 bi | 5,2 bi |
| Memória máxima | 91 MB | 78 MB |

O que mudou: parada antecipada no `minAge` (o grosso: caches em uso eram lidos inteiros para depois serem descartados), regras em sequência em vez de paralelo, QoS `.background`, `autoreleasepool`.

O que sobra de custo é o `docker system df` (~4–5 s, quase tudo espera do Docker, que calcula o tamanho dentro da VM).

## Notas / dúvidas em aberto
- Se precisar ser ainda mais leve: pausas curtas a cada N arquivos (ciclo de trabalho) e rodar o Docker só uma vez por dia, mesmo com varreduras manuais.
- Clones APFS e hard links podem contar o mesmo bloco duas vezes; avaliar `fileResourceIdentifierKey` para deduplicar.
- Regras que procuram por padrão (ex.: `node_modules` em qualquer projeto) vão precisar de raízes configuráveis e de limite de profundidade.
