# 019 — Docker: imagens, contêineres e cache sem uso

**Status:** planejada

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
- Também mostra o tamanho do arquivo de disco da VM e explica que ele **não encolhe na hora** depois do prune. O Docker Desktop devolve o espaço aos poucos.
- Se o Docker não estiver instalado, o cartão não aparece. Se estiver instalado mas parado, aparece "Docker parado: abra o Docker para medir" e só o tamanho do arquivo de disco.
- **O app nunca roda os comandos de prune.** Só copia.

## Implementação
- Medição: `docker system df --format '{{json .}}'`, que é só leitura e traz `Type`, `Size` e `Reclaimable` por tipo. Rodar com `Process`, com timeout curto (5 s), só se o binário existir (`/usr/local/bin/docker`, `/opt/homebrew/bin/docker` ou `~/.docker/bin/docker`).
  - `--verbose` dá o detalhe por imagem e volume, para listar itens individuais numa segunda etapa.
- Arquivo de disco da VM: `~/Library/Containers/com.docker.docker/Data/vms/0/data/Docker.raw` (Docker Desktop). Por estar em `Containers`, exige Full Disk Access (feature 012). Medir com o tamanho alocado (arquivo esparso).
- O resultado não é uma pasta, então não cabe no `Rule` atual. Criar no `HousekeepingCore` uma fonte de achados por comando (ex.: `DockerProbe`), que devolve `Finding` com uma URL de referência e os bytes recuperáveis. O `DiskScanner` passa a aceitar essas fontes além das regras de pasta.
- Isso abre uma exceção à regra "não executar comandos". Ela vale só para comandos de **leitura** listados numa allowlist no código (`docker system df`). Registrar a exceção no `CLAUDE.md` quando implementar.
- Alternativas: OrbStack e Colima usam outros caminhos de VM, mas o mesmo `docker system df` funciona com qualquer um deles. Detectar o contexto ativo com `docker context show`.

## Critérios de aceite
- [ ] Os números batem com o `docker system df` no terminal
- [ ] Sem Docker instalado: nada aparece e nada falha
- [ ] Docker parado: nenhum travamento (timeout respeitado)
- [ ] Nenhum comando além da allowlist de leitura é executado (teste)

## Notas / dúvidas em aberto
- Fontes a conferir antes de implementar (regra do catálogo): [docker system df](https://docs.docker.com/reference/cli/docker/system/df/), [docker system prune](https://docs.docker.com/reference/cli/docker/system/prune/), [docker image prune](https://docs.docker.com/reference/cli/docker/image/prune/), [docker builder prune](https://docs.docker.com/reference/cli/docker/builder/prune/), e a página do Docker Desktop sobre uso de disco no Mac.
- Rodar `docker` a cada varredura acorda o daemon? Medir. Se acordar, só rodar quando o Docker já estiver em execução.
- Futuro: mostrar quais imagens são as maiores, para a pessoa remover uma a uma (`docker image rm`).
