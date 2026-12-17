# Housekeeping

Mostra, na barra de menus do Mac, o que pode ser removido do disco sem efeitos colaterais: caches, restos de build, instaladores, backups antigos. Cada item vem com o tamanho, o que acontece se você removê-lo e a fonte que sustenta a recomendação.

**O Housekeeping nunca apaga nada direto.** Ele lista e explica; se você quiser, move para a Lixeira os itens que o sistema recria, com confirmação. Tudo volta pela Lixeira.

## Rodar

Requer macOS 14+ e Xcode (ou as Command Line Tools com Swift 6).

```sh
make run       # compila, monta build/Housekeeping.app e abre
make install   # instala em /Applications
make test
```

Visão geral e regras em [`CLAUDE.md`](CLAUDE.md), pesquisa em [`docs/`](docs/) e planejamento em [`features/`](features/README.md).
