# Diretrizes de design

O Housekeeping deve parecer um app da Apple: discreto na barra, polido no popover e confiável. Referência de acabamento: o menu do CleanMyMac e o app nativo do Mole. Referência de transparência: um analisador, que mostra tudo e não esconde nada.

Antes de mexer em qualquer tela, carregar a skill **macos-design-guidelines** e passar pelo checklist dela.

## Barra de menus
- Ícone: SF Symbol `internaldrive`, em modo template (claro, escuro, tint), com pulso enquanto varre.
- Sem texto por padrão. O total recuperável ao lado do ícone será uma opção nos ajustes (feature 001).
- Sem ícone no Dock (`LSUIElement`).

## Popover
- Largura de 400 pt; altura segue o conteúdo, com rolagem a partir de ~440 pt.
- **Resumo no topo:** anel de uso do disco (tom de destaque; laranja ≥ 80%, vermelho ≥ 90%) e o total recuperável em tipografia grande e arredondada, com números que animam (`numericText`).
- **Categorias como cartões:** ícone da regra em quadrado com o tom de destaque, título, etiqueta de segurança, tamanho e seta que gira ao expandir.
- **Itens:** nome, "usado há …", tamanho e ação de Mostrar no Finder que aparece no hover. Menu de contexto com Mostrar no Finder e Copiar caminho.
- **Estados vazios** com símbolo e frase curta ("Tudo certo").
- **Rodapé:** status da última varredura, Varrer agora (⌘R) e Sair (⌘Q).

## Linguagem visual
- Fontes do sistema em estilos semânticos; `monospacedDigit` em tamanhos e percentuais.
- Cores semânticas (`.primary`, `.secondary`, `.tint`). A cor de destaque do sistema é respeitada.
- Superfícies: o material do próprio popover. Cartões com preenchimento sutil (`primary` a 4%, 10% com Aumentar Contraste).
- Cantos: 10 pt nos cartões, 7 pt nos ícones, 6 pt nas linhas.
- Espaçamento em grade de 4/8 pt; margens de 16 pt.
- Movimento: `.snappy`, curto; nada animado com Reduzir Movimento.

## Segurança sempre por texto e ícone
| Nível | Texto | Ícone | Cor |
|---|---|---|---|
| `safe` | Seguro remover | `checkmark.circle.fill` | verde |
| `review` | Revisar antes | `eye.circle.fill` | laranja |
| `caution` | Pode ter dados seus | `exclamationmark.triangle.fill` | vermelho |

## Acessibilidade
- Cada cartão e cada linha é um elemento de VoiceOver com rótulo completo ("Caches de apps, 1,2 GB, revisar antes").
- "Mostrar no Finder" também como ação de acessibilidade.
- Atalhos de teclado para as ações do rodapé.
- Testar no claro, no escuro, com Aumentar Contraste, Reduzir Transparência e Reduzir Movimento.

## Próximos passos (feature 018)
- Ícone do app desenhado por script (como `tallo/apps/apple/scripts/make-icon.swift`).
- `glassEffect` (Liquid Glass) nos controles de topo no macOS 26, com fallback para o 14.
- Janela de Ajustes padrão (`Settings`, com abas).
- Navegação por setas entre os itens.
