# 010 — Restos de apps desinstalados

**Status:** planejada

## Objetivo
Apontar dados de apps que não estão mais instalados.

## Comportamento
- `~/Library/Application Support/<bundle id ou nome>`, `Containers`, `Group Containers`, `Preferences/<bundle id>.plist`, `Caches`, `Saved Application State`, quando não há app com esse bundle id.
- Nível `caution` sempre: pode ser app reinstalável com dados da pessoa.

## Implementação
- Lista de apps instalados via Launch Services (`LSCopyApplicationURLsForBundleIdentifier`) ou Spotlight (`kMDItemCFBundleIdentifier`).
- `Containers` exige Full Disk Access.

## Critérios de aceite
- [ ] Nenhum falso positivo para apps do sistema e apps instalados fora de /Applications

## Notas / dúvidas em aberto
- Referência de mercado: Pearcleaner. Risco alto de erro: começar só com `Caches` e `Saved Application State`.
