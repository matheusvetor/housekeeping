# 012 — Permissões e privacidade

**Status:** planejada

## Objetivo
Funcionar bem sem Full Disk Access e explicar claramente o que ganha com ele.

## Comportamento
- Sem FDA: regras que precisam dele aparecem como "não verificado", com um botão que abre o painel certo dos Ajustes.
- Pastas protegidas pelo TCC (Downloads, Documentos, Mesa) só são lidas por regras que a pessoa ativou.
- Nada sai do Mac: sem rede, sem telemetria, sem leitura do conteúdo dos arquivos.

## Implementação
- Detectar FDA tentando ler um caminho protegido conhecido (ex.: `~/Library/Safari`), não o `TCC.db`.
- Abrir `x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles`.

## Critérios de aceite
- [ ] O app abre e funciona sem nenhuma permissão extra
- [ ] Nenhum pedido de permissão aparece sem ação da pessoa

## Notas / dúvidas em aberto
- Fonte: [Apple Platform Security](https://support.apple.com/guide/security/secddd1d86a6/web).
