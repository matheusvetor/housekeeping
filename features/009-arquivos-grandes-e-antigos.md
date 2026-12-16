# 009 — Arquivos grandes e antigos

**Status:** planejada

## Objetivo
Achar arquivos enormes que ninguém abre há muito tempo.

## Comportamento
- Arquivos acima de X GB (padrão 1 GB) sem uso há Y dias (padrão 180), na pasta pessoal, nível `caution`.
- Só metadados: nunca abrir o conteúdo.

## Implementação
- Preferir uma consulta ao Spotlight (`NSMetadataQuery` com `kMDItemFSSize` e `kMDItemLastUsedDate`) a percorrer o disco inteiro.

## Critérios de aceite
- [ ] Resultado em segundos, sem percorrer tudo
- [ ] Pastas excluídas pela pessoa são respeitadas

## Notas / dúvidas em aberto
- Sem Spotlight (volume não indexado), cair para a varredura limitada às raízes configuradas.
