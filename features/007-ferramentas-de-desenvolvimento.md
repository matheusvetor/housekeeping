# 007 — Ferramentas de desenvolvimento

**Status:** planejada

## Objetivo
Desenvolvedores acumulam dezenas de GB em caches de build. Mostrar onde está e qual o comando oficial para limpar.

## Comportamento
| Item | Nível | Comando sugerido |
|---|---|---|
| Xcode DerivedData por projeto (já existe) | safe | — |
| Xcode Archives antigos | caution (dSYMs para crash reports) | — |
| iOS/watchOS/visionOS DeviceSupport de versões antigas | safe | — |
| Simuladores indisponíveis | safe | `xcrun simctl delete unavailable` |
| `node_modules`, `target`, `.build`, `build` de projetos parados há 30 dias | review | — |
| Homebrew | safe | `brew cleanup` |
| npm / pnpm / yarn / bun | safe | `npm cache clean --force`, `pnpm store prune`, `yarn cache clean` |
| pip, uv, Cargo, Go, Gradle, CocoaPods | safe | comando oficial de cada um |
| Docker (imagens e volumes) | review | `docker system df` / `docker system prune` |

- A regra só aparece se a ferramenta estiver instalada.
- O comando é só para copiar; o app nunca o executa.

## Implementação
- Raízes de projetos configuráveis (padrão `~/Code`, `~/Developer`, `~/Projects`) para a busca por `node_modules`/`target`.
- Docker: o disco fica dentro da VM; ler o tamanho do arquivo da imagem de disco do Docker Desktop, sem chamar o daemon.

## Critérios de aceite
- [ ] Cada regra com fonte oficial (documentação da ferramenta)
- [ ] Projeto aberto recentemente não aparece

## Notas / dúvidas em aberto
- Fonte do DerivedData: [Xcode Help](https://help.apple.com/xcode/mac/current/en.lproj/deva52afe8a4.html). Falta achar página oficial para Archives e DeviceSupport.
- Inspiração: ClearDisk, DevCleaner, xclean, kondo (ver `docs/pesquisa-de-mercado.md`).
