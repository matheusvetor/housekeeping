# 007 — Ferramentas de desenvolvimento

**Status:** em andamento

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

- A regra só aparece se a ferramenta estiver instalada.
- O comando é só para copiar; o app nunca o executa.

## Feito
- DerivedData (safe), DeviceSupport sem uso há 90 dias (review), Archives com mais de 180 dias (caution), Homebrew (`brew cleanup`), pip (`pip cache purge`), Go (`go clean -cache`).
- Fonte do DeviceSupport: [fórum da Apple, com resposta do DTS](https://developer.apple.com/forums/thread/812408).
- **Simuladores:** o DTS recomenda não mexer em `CoreSimulator` por fora, e sim pela janela Devices & Simulators do Xcode. Fica como dica, não como regra.
- **Pendentes por falta de fonte que confirme o caminho:** npm (a página da documentação veio vazia), Yarn e CocoaPods (a documentação não informa o caminho no macOS), Cargo e Gradle.

## Implementação
- Raízes de projetos configuráveis (padrão `~/Code`, `~/Developer`, `~/Projects`) para a busca por `node_modules`/`target`.
- Docker tem feature própria: `019-docker.md`.

## Critérios de aceite
- [ ] Cada regra com fonte oficial (documentação da ferramenta)
- [ ] Projeto aberto recentemente não aparece

## Notas / dúvidas em aberto
- Fonte do DerivedData: [Xcode Help](https://help.apple.com/xcode/mac/current/en.lproj/deva52afe8a4.html). Falta achar página oficial para Archives e DeviceSupport.
- Inspiração: ClearDisk, DevCleaner, xclean, kondo (ver `docs/pesquisa-de-mercado.md`).
