# 003 — Catálogo de regras e níveis de segurança

**Status:** em andamento

## Objetivo
Toda recomendação ser explicável e verificável.

## Comportamento
- Cada regra tem: título, ícone, efeito colateral, caminhos, granularidade, idade mínima, nível de segurança, comando oficial sugerido (opcional), se precisa de Full Disk Access, fontes e data de conferência.
- Níveis: `safe` (recriado sozinho), `review` (olhar antes), `caution` (pode ter dados que não voltam).

## Implementação
- `Rule`, `RuleSource`, `SafetyLevel` e `RuleCatalog.builtIn` (HousekeepingCore).
- Hoje em código. Avaliar mover para JSON em `Resources/` quando houver mais de ~15 regras, mantendo o teste de que toda regra tem fonte.

## Critérios de aceite
- [x] Teste: toda regra tem fonte, data e id único
- [ ] Popover mostra a fonte da regra (link) ao expandir o cartão

## Notas / dúvidas em aberto
- Regras dependem de versão (ex.: caminhos do Xcode mudam); guardar `checkedOn` e revisar a cada versão grande do macOS.
