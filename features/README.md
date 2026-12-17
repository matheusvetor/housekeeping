# Features — Housekeeping

Cada funcionalidade é planejada em um arquivo `NNN-slug.md` (ex.: `005-caches-e-logs.md`).
Ao começar, concluir ou mudar o escopo de uma feature, atualizar o arquivo **e** o índice abaixo.

## Template

```markdown
# NNN — Nome da feature

**Status:** rascunho | planejada | em andamento | concluída | cancelada

## Objetivo
Qual problema resolve.

## Comportamento
O que o usuário vê e faz.

## Implementação
Onde mexer (HousekeepingCore × HousekeepingMac), fontes, decisões.

## Critérios de aceite
- [ ] ...

## Notas / dúvidas em aberto
```

## Índice

| # | Feature | Status |
|---|---|---|
| 001 | [App de barra de menus](001-app-barra-de-menus.md) | em andamento |
| 002 | [Motor de varredura](002-motor-de-varredura.md) | em andamento |
| 003 | [Catálogo de regras e níveis de segurança](003-catalogo-de-regras.md) | em andamento |
| 004 | [Varredura periódica](004-varredura-periodica.md) | em andamento |
| 005 | [Caches e logs do usuário](005-caches-e-logs.md) | planejada |
| 006 | [Lixeira, Downloads antigos e instaladores](006-lixeira-downloads-instaladores.md) | em andamento |
| 007 | [Ferramentas de desenvolvimento](007-ferramentas-de-desenvolvimento.md) | em andamento |
| 008 | [Backups de iPhone e iPad](008-backups-de-iphone.md) | em andamento |
| 009 | [Arquivos grandes e antigos](009-arquivos-grandes-e-antigos.md) | planejada |
| 010 | [Restos de apps desinstalados](010-restos-de-apps.md) | planejada |
| 011 | [Snapshots locais e espaço purgeable](011-snapshots-e-purgeable.md) | planejada |
| 012 | [Permissões e privacidade](012-permissoes-e-privacidade.md) | em andamento |
| 013 | [Ações seguras e lista de exclusões](013-acoes-seguras-e-exclusoes.md) | em andamento |
| 014 | [Histórico e tendência](014-historico-e-tendencia.md) | planejada |
| 015 | [Notificações](015-notificacoes.md) | planejada |
| 016 | [Distribuição](016-distribuicao.md) | rascunho |
| 017 | [Internacionalização](017-i18n.md) | rascunho |
| 018 | [Design premium e identidade visual](018-design-premium.md) | em andamento |
| 019 | [Docker: imagens, contêineres e cache sem uso](019-docker.md) | em andamento |

## Backlog (sem número ainda)

- Mapa de disco em sunburst (navegação, inspirado no DaisyDisk)
- CLI `housekeeping` e saída JSON para Raycast e scripts
- Servidor MCP local para agentes consultarem o que pode ser limpo
- Widget de macOS com o total recuperável
- Arquivos duplicados (por hash, só sob pedido)
- Atalho global de teclado para abrir o popover
- App Intents / Atalhos ("quanto posso liberar?")

## Fora do escopo

- Apagar direto, esvaziar a Lixeira ou rodar comandos de limpeza (ver decisão em `013-acoes-seguras-e-exclusoes.md`). Mover para a Lixeira, com confirmação, é permitido.
