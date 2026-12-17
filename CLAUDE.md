# Housekeeping

App de macOS na barra de menus que, de tempos em tempos, varre o disco e **lista** o que pode ser removido sem efeitos colaterais: caches, logs, restos de build, instaladores, backups antigos. Cada item vem com o tamanho, o efeito de removê-lo e a fonte oficial que sustenta a recomendação.

**O app nunca apaga nada direto.** Ele mostra; a pessoa decide. O máximo que ele faz, com confirmação, é mover para a Lixeira, de onde tudo volta.

`AGENTS.md` é um link para este arquivo (para o Codex e outros agentes lerem o mesmo conteúdo).

## Estrutura

| Caminho | O que é |
|---|---|
| `Sources/HousekeepingCore/` | Regras, varredura e disco. **Sem SwiftUI/AppKit.** `Rule`, `Finding`, `SafetyLevel`, `RuleCatalog`, `DiskScanner`, `DiskInfo`, `FullDiskAccess`, `DockerProbe`, `TrashMover`, `IgnoreList` (itens e regras ocultos; o scanner nem mede o que foi ignorado) |
| `Sources/HousekeepingMac/` | App: `MenuBarExtra` (`HousekeepingApp`), `MainWindow` (janela com barra lateral e tabela), `DockPresence` (ícone no Dock só com a janela aberta), `AppModel` (`@Observable @MainActor`), `ScanScheduler`, `MenuContentView` (popover), `SettingsView` (⌘,: intervalo, bateria, abrir ao iniciar, categorias e itens ignorados) |
| `Tests/HousekeepingCoreTests/` | Swift Testing, com árvores temporárias de arquivos |
| `Resources/Info.plist` | `LSUIElement = true`, bundle id `com.vetor.housekeeping` |
| `scripts/build-app.sh` | Monta `build/Housekeeping.app`. Assina com `HOUSEKEEPING_SIGN_IDENTITY`, senão com o primeiro certificado "Apple Development", senão ad-hoc. Certificado fixo = o macOS não esquece as permissões a cada build |
| `scripts/make-icon.swift` | Desenha o ícone e gera `Resources/AppIcon.icns` (`swift scripts/make-icon.swift`; com um caminho `.png` como argumento, só gera a prévia 1024 px). Rodar de novo só quando o desenho mudar |
| `features/` | Uma feature por arquivo (`NNN-slug.md`). Índice e template em `features/README.md` |
| `docs/pesquisa-de-mercado.md` | Concorrentes e referências da Apple |
| `docs/design.md` | Diretrizes de design (premium, nativo, HIG) |

Arquitetura: `View (SwiftUI)` → `AppModel` → `DiskScanner` (struct `Sendable`) → `FileManager`.

## Stack

- **Swift 6** com strict concurrency, **SwiftUI**, **macOS 14+**
- **Swift Package Manager**, sem projeto Xcode e sem dependências externas
- **Swift Testing**

## Comandos

```sh
make test      # testes
make app       # monta build/Housekeeping.app
make run       # monta e abre (fecha a instância anterior)
make install   # copia para /Applications e abre
make clean
HOUSEKEEPING_BENCH=1 swift test -c release --filter ScanBenchmark   # tempo de cada regra neste Mac
```

## Regras

1. **Nunca apagar direto.** A mudança permitida no disco é **mover para a Lixeira**, e só por `TrashMover` (o único lugar que chama `trashItem`). As outras exceções são o Docker (abaixo) e esvaziar a Lixeira:
   - sempre com confirmação na interface, mostrando quantidade e tamanho;
   - só regras `safe`/`review` com pastas (`Rule.allowsMoveToTrash`), mais Downloads antigos (`caution`, com aviso extra na confirmação). Nunca backups do iOS, nunca a própria Lixeira;
   - **Esvaziar a Lixeira** (a única exclusão permanente de arquivos do Mac): pedido explícito do usuário em 17/12/2026. Só pelo `TrashMover.emptyTrash()`, que pede ao Finder o próprio "Empty Trash" (`osascript`, script fixo e testado), depois de uma confirmação com quantidade, tamanho e o aviso de que não tem volta;
   - o `TrashMover` recusa qualquer caminho fora das pastas da regra.
   Nada de `removeItem` ou outros comandos de limpeza: fora o Docker, os comandos (`suggestedCommand`) são só para copiar. Ações livres: mostrar no Finder, copiar o caminho e o comando.
   - **Exceções a "não executar comandos":** argumentos fixos no código, com timeout e teste.
     - Leitura: `docker system df --verbose --format '{{json .}}'` (`DockerProbe.arguments`), que dá um item por imagem, contêiner, volume e entrada de cache.
     - Remoção no Docker **só dos itens selecionados**, depois de uma confirmação que diz que não tem volta (`DockerProbe.removeCommands`): `image rm <id>` e `container rm <id>`, sem `--force`, para o Docker recusar o que estiver em uso; e `builder prune --all --force --filter id=<id>`, uma chamada por id. O id vem da saída do Docker e só passa se for ASCII alfanumérico. **Nunca volumes** (guardam dados).
     Adicionar outro comando exige pedido explícito da pessoa.
2. **Toda regra tem fonte.** Cada `Rule` do catálogo tem `safety`, `sideEffect` (o que acontece se remover), `sources` (página oficial lida, de preferência da Apple ou do fabricante da ferramenta) e `checkedOn`. Nunca escrever regra de memória. Na dúvida, o nível é `review` ou `caution`.
3. **Varredura só leitura e leve: lenta é melhor que pesada.** O app não é essencial para ninguém, então não pode disputar recursos. Uma regra por vez (nunca em paralelo), QoS `.background` (núcleos de eficiência e disco limitado), parar de medir um item assim que algo recente aparece, `autoreleasepool` por arquivo. Não seguir links simbólicos, não atravessar volumes, usar o tamanho alocado (`totalFileAllocatedSize`), respeitar cancelamento. Medir com o `ScanBenchmark` antes e depois de mudar o scanner.
4. **Privacidade.** Nada sai do Mac. Sem telemetria e sem rede. O conteúdo dos arquivos nunca é lido, só metadados. Full Disk Access é opcional, e a regra declara se precisa dele (`requiresFullDiskAccess`).
5. **Design premium e nativo.** Seguir `docs/design.md` e a HIG. Segurança nunca é indicada só por cor. Claro, escuro, Reduzir Movimento/Transparência, Aumentar Contraste e VoiceOver funcionando.
6. **Idioma:** commits (título e corpo), branches, PRs e comentários no código em inglês. Português só nas traduções `pt-BR` e nos documentos de leitura: `CLAUDE.md`/`AGENTS.md`, `README.md`, `features/*` e `docs/*`.
7. Todo comportamento novo do núcleo vem com teste em `Tests/`.

## Ferramentas do agente

Skills instaladas no escopo do usuário (`~/.claude`):
- **macos-design-guidelines** (`ehmo/platform-design-skills`): carregar antes de criar ou mudar qualquer tela, e usar o checklist dela para revisar.
- **ponytail** (`DietrichGebert/ponytail`): a menor mudança que resolve. `/ponytail-review` antes de commit.
- **graphify**: `/graphify .` para gerar o grafo do projeto quando ele crescer; consultar o grafo antes de buscas amplas.

## Planejamento de features

- Cada funcionalidade é um arquivo `features/NNN-slug.md` com status no topo.
- Template, índice e backlog em `features/README.md`. Ao concluir ou mudar o escopo de uma feature, atualizar o arquivo e o índice.

## Git

- Repositório `matheusvetor/housekeeping`, remote `git@github.com-matheusvetor:matheusvetor/housekeeping.git` (alias SSH com a chave do matheusvetor). E-mail local `matheus.vetor@gmail.com`.
