# 016 — Distribuição

**Status:** rascunho

## Objetivo
Instalar com confiança: assinado, notarizado, fácil de atualizar.

## Comportamento
- Abrir ao iniciar a sessão (`SMAppService.mainApp`).
- Distribuição por DMG notarizado e Homebrew cask. Mac App Store só se o sandbox permitir as regras (provavelmente não, por causa do Full Disk Access).

## Implementação
- Feito: o `scripts/build-app.sh` assina com `HOUSEKEEPING_SIGN_IDENTITY` ou, se não houver, com o primeiro certificado "Apple Development" do Keychain (ad-hoc só como último recurso). O requisito designado fica `identifier "com.vetor.housekeeping"` + certificado, igual em todo build, e o macOS deixa de pedir as permissões de novo.
- Falta: Developer ID para distribuir fora desta máquina, notarização (`notarytool`) e atualização (Sparkle ou aviso de nova versão).

## Notas / dúvidas em aberto
- Licença do projeto (open source ou paga) ainda não decidida.
