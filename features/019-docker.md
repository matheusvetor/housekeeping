# 019 — Docker: imagens, contêineres e cache sem uso

**Status:** em andamento (medição e comandos prontos)

## Objetivo
O Docker costuma ser o maior consumidor escondido de disco de quem desenvolve: imagens antigas, contêineres parados, volumes órfãos e cache de build. Tudo fica dentro de um único arquivo de disco da VM do Docker Desktop, que o Finder mostra como um bloco só. Mostrar quanto disso pode ser recuperado e como.

## Comportamento
- Um cartão "Docker" com quatro linhas, cada uma com o espaço **recuperável** (não o total):

  | Linha | Nível | Comando sugerido |
  |---|---|---|
  | Imagens sem uso (dangling e sem contêiner) | safe | `docker image prune -a` |
  | Contêineres parados | review | `docker container prune` |
  | Volumes sem contêiner | caution (podem ter dados de bancos) | `docker volume prune` |
  | Cache de build | safe | `docker builder prune` |

- Um resumo "Tudo de uma vez": `docker system prune -a`, com o aviso de que ele não apaga volumes sem `--volumes`.
- A FAQ do Docker diz que "pode levar alguns minutos" para o espaço voltar ao Mac; isso está no texto do efeito. Mostrar o tamanho do `Docker.raw` ficou para depois (exige FDA).
- Se o Docker não estiver instalado ou estiver parado, os cartões não aparecem. (Aviso "Docker parado" fica para depois.)
- **O app nunca roda os comandos de prune.** Só copia.

## Feito
- `DockerProbe` roda `docker system df --verbose --format '{{json .}}'` (timeout de 10 s; nada se o Docker não estiver instalado ou estiver parado) e cria **um item por objeto** que o `prune` removeria:
  - imagens sem contêiner, com o `UniqueSize`;
  - contêineres parados (`exited`, `created`, `dead`);
  - volumes sem uso;
  - entradas de cache fora de uso, com o tamanho real, **agrupadas por cadeia**: a entrada-raiz (ex.: "pulled from ruby:3.4.8") e tudo que foi construído em cima dela, seguindo o campo `Parent`. O Docker só apaga uma entrada quando nenhuma outra depende dela, então apagar por descrição deixava a base para trás e a linha "voltava" com um valor menor (139 de 167 entradas tinham filhas em 17/12/2026). A linha mostra "(N entries)" e apaga todas, das pontas para a raiz, uma chamada por id. Cadeia com alguma entrada em uso não aparece. Cadeias com entrada compartilhada levam "(shared)".
- Imagens e contêineres batem com o `Reclaimable` do Docker. O cache soma o tamanho real: o `Reclaimable` do Docker deixa de fora as entradas compartilhadas e **cresce** quando os parceiros delas são apagados (21 → 35 GB depois de apagar 76 entradas), o que parecia criar itens novos. O tamanho real só diminui (41,1 → 35,6 GB). Conferido em 17/12/2026.
- "Remove" (⌘⌫ ou menu de contexto) apaga só os itens selecionados, um por vez, com barra de progresso. Cada item some da lista quando o Docker confirma; os recusados (em uso, Docker parado) ficam na lista e geram um alerta. "Ignore" vale para itens do Docker.
- Regras `docker.images` (safe, `docker image prune -a`), `docker.containers` (review, `docker container prune`), `docker.volumes` (caution, `docker volume prune --all`, porque sem `--all` só os anônimos saem e o número não bateria) e `docker.build-cache` (safe, `docker builder prune -a`).
- Fontes conferidas em 16/12/2026 na documentação do Docker (df, prune de cada tipo, FAQ do Docker Desktop para Mac).
- "Mostrar no Finder" abre a pasta do arquivo de disco do Docker Desktop.
- Exceção registrada no `CLAUDE.md`.

## Implementação
- Medição: `docker system df --format '{{json .}}'`, que é só leitura e traz `Type`, `Size` e `Reclaimable` por tipo. Rodar com `Process`, com timeout curto (5 s), só se o binário existir (`/usr/local/bin/docker`, `/opt/homebrew/bin/docker` ou `~/.docker/bin/docker`).
  - `--verbose` dá o detalhe por imagem e volume, para listar itens individuais numa segunda etapa.
- Arquivo de disco da VM: `~/Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw` (Docker Desktop). Por estar em `Containers`, exige Full Disk Access (feature 012). Medir com o tamanho alocado (arquivo esparso).
- O resultado não é uma pasta, então não cabe no `Rule` atual. Criar no `HousekeepingCore` uma fonte de achados por comando (ex.: `DockerProbe`), que devolve `Finding` com uma URL de referência e os bytes recuperáveis. O `DiskScanner` passa a aceitar essas fontes além das regras de pasta.
- Isso abre uma exceção à regra "não executar comandos". Ela vale só para comandos de **leitura** listados numa allowlist no código (`docker system df`). Registrar a exceção no `CLAUDE.md` quando implementar.
- Alternativas: OrbStack e Colima usam outros caminhos de VM, mas o mesmo `docker system df` funciona com qualquer um deles. Detectar o contexto ativo com `docker context show`.

## Critérios de aceite
- [x] Os números batem com o `docker system df` no terminal
- [ ] Sem Docker instalado: nada aparece e nada falha
- [ ] Docker parado: nenhum travamento (timeout respeitado)
- [x] Nenhum comando além da allowlist de leitura é executado (teste)
- [x] Parse testado com a saída real do `docker system df`

## Notas / dúvidas em aberto
- Fontes a conferir antes de implementar (regra do catálogo): [docker system df](https://docs.docker.com/reference/cli/docker/system/df/), [docker system prune](https://docs.docker.com/reference/cli/docker/system/prune/), [docker image prune](https://docs.docker.com/reference/cli/docker/image/prune/), [docker builder prune](https://docs.docker.com/reference/cli/docker/builder/prune/), e a página do Docker Desktop sobre uso de disco no Mac.
- Rodar `docker` a cada varredura acorda o daemon? Medir. Se acordar, só rodar quando o Docker já estiver em execução.
- Futuro: mostrar quais imagens são as maiores, para a pessoa remover uma a uma (`docker image rm`).
