# 012 — Permissões e privacidade

**Status:** em andamento (detecção e aviso prontos)

## Objetivo
Funcionar bem sem Full Disk Access e explicar claramente o que ganha com ele.

## Comportamento
- Sem FDA: regras que precisam dele aparecem como "não verificado", com um botão que abre o painel certo dos Ajustes.
- Pastas protegidas pelo TCC (Downloads, Documentos, Mesa) só são lidas por regras que a pessoa ativou.
- Nada sai do Mac: sem rede, sem telemetria, sem leitura do conteúdo dos arquivos.

## Feito
- `FullDiskAccess.isGranted()`: tenta listar `~/Library/Safari` ou `~/.Trash`. Conferido a cada varredura.
- Regras com `requiresFullDiskAccess` (Lixeira, Downloads antigos, backups de iPhone) não são varridas sem a permissão. O popover mostra um aviso com o nome delas e o botão "Open Privacy Settings".
- Downloads também exige FDA: sem isso, ler a pasta dispararia o pedido do macOS ao abrir o app, sem ação da pessoa.

## Implementação
- Detectar FDA tentando ler um caminho protegido conhecido (ex.: `~/Library/Safari`), não o `TCC.db`.
- Abrir `x-apple.systempreferences:com.apple.preference.security?Privacy_AllFiles`.

## Critérios de aceite
- [ ] O app abre e funciona sem nenhuma permissão extra
- [ ] Nenhum pedido de permissão aparece sem ação da pessoa

## Notas / dúvidas em aberto
- Com assinatura ad-hoc, cada build muda a assinatura e o macOS pode "esquecer" a permissão. Assinar com certificado fixo (`HOUSEKEEPING_SIGN_IDENTITY`, feature 016) resolve.
- Fonte: [Apple Platform Security](https://support.apple.com/guide/security/secddd1d86a6/web).
