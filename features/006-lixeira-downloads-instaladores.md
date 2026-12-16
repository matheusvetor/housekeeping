# 006 — Lixeira, Downloads antigos e instaladores

**Status:** em andamento (Lixeira e Downloads antigos prontos; instaladores pendentes)

## Objetivo
Achar o que a pessoa já esqueceu: Lixeira cheia, instaladores usados, Downloads antigos.

## Comportamento
- Lixeira (`~/.Trash`): só o total, nível `safe`, sugestão de "Esvaziar Lixeira" no Finder (o app não esvazia).
- `.dmg`, `.pkg`, `.xip`, `.zip` de instaladores em Downloads há mais de 14 dias, nível `review`; indicar se o app correspondente já está em /Applications.
- Arquivos de Downloads sem uso há 90 dias, nível `caution` (podem ser documentos da pessoa).

## Implementação
- Downloads é protegido pelo TCC: o macOS pede permissão na primeira leitura. Ver feature 012.
- Regra por extensão: novo tipo de filtro no `Rule` (padrões de nome).

## Feito
- `user.trash` (`~/.Trash`, safe, exige Full Disk Access) e `user.old-downloads` (filhos de `~/Downloads` sem uso há 90 dias, caution). Fonte: 102624, "Empty your Trash" e "Delete files in your Downloads folder".
- Instaladores: a 102624 não fala de `.dmg`/`.pkg`. Falta fonte e o filtro por extensão.

## Critérios de aceite
- [ ] Instalador de app já instalado aparece como `review` com essa explicação
- [ ] Negar o acesso a Downloads não quebra o resto da varredura

## Notas / dúvidas em aberto
- Fonte da Lixeira: [Free up storage space on Mac](https://support.apple.com/102624).
