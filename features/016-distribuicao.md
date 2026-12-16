# 016 — Distribuição

**Status:** rascunho

## Objetivo
Instalar com confiança: assinado, notarizado, fácil de atualizar.

## Comportamento
- Abrir ao iniciar a sessão (`SMAppService.mainApp`).
- Distribuição por DMG notarizado e Homebrew cask. Mac App Store só se o sandbox permitir as regras (provavelmente não, por causa do Full Disk Access).

## Implementação
- `HOUSEKEEPING_SIGN_IDENTITY` já é aceito pelo `scripts/build-app.sh`; falta notarização (`notarytool`) e atualização (Sparkle ou aviso de nova versão).

## Notas / dúvidas em aberto
- Licença do projeto (open source ou paga) ainda não decidida.
