# Pesquisa de mercado: limpeza de disco no Mac

_16 de dezembro de 2026_

## Resumo

Há muitos limpadores para Mac, mas quase todos **apagam**, seja sozinhos, seja com um clique e pouca explicação. Os analisadores (DaisyDisk, OmniDiskSweeper) mostram o espaço, mas não dizem o que é seguro remover.

Onde o Housekeeping se diferencia:

1. **Só lista, nunca apaga.** Confiança: nada some sem a pessoa ver.
2. **Cada item explica o efeito e cita a fonte** (Apple ou fabricante da ferramenta), com nível de segurança.
3. **Varredura periódica e discreta na barra de menus**, pelo agendador do sistema.
4. **Usuário comum e desenvolvedor no mesmo app**, com acabamento nativo e premium.

## Concorrentes

| Projeto | Tipo | Licença / preço | Destaques | Limitações observadas |
|---|---|---|---|---|
| [Mole](https://github.com/tw93/Mole) (tw93) | CLI + app nativo | CLI open source; app nativo pago (2 Macs, vitalício) | App SwiftUI com revisão antes de apagar, desinstalação, mapa de disco, HUD na barra | Ferramenta que apaga; app pago |
| [Burrow](https://caezium.github.io/Burrow/) | App sobre o Mole | MIT | Histórico, servidor MCP, HUD na barra | Pré-1.0 e sem assinatura |
| [ClearDisk](https://github.com/bysiber/cleardisk) | Barra de menus | Open source | Caches de desenvolvimento: Xcode, npm, Homebrew, Docker, pip, Cargo, Go, Gradle | Só desenvolvedor; sem notarização; apaga |
| [Pearcleaner](https://github.com/alienator88/Pearcleaner) | Desinstalador | Source-available (Apache 2.0 + Commons Clause) | Restos de apps desinstalados | Não é limpador geral |
| DevCleaner for Xcode | App (App Store) | Grátis | DerivedData, Archives, DeviceSupport; CLI incluída | Só Xcode |
| [xclean](https://github.com/deszip/xclean) | CLI | Open source | DerivedData, Archives, DeviceSupport, CoreSimulator, por idade | Só Xcode; CLI |
| [npkill](https://github.com/voidcosmos/npkill) / [kondo](https://github.com/tbillington/kondo) | CLI | MIT | `node_modules`, `target`, `build` por projeto; filtro por idade (kondo) | `rm -rf` direto, sem Lixeira |
| [CleanMyMac](https://macpaw.com/cleanmymac) (MacPaw) | App completo | Assinatura | Smart Care, Space Lens, 25+ ferramentas, menu na barra polido | Pago; limpeza automática; muita coisa além de disco |
| DaisyDisk | Analisador | US$ 9,99 | Visual em sunburst marcante | Não diz o que é seguro |
| OmniDiskSweeper | Analisador | Grátis | Lista de maiores pastas | Visual em texto; não diz o que é seguro |

Lições:
- **Visual:** o Mole e o CleanMyMac mostram que dá para ter acabamento premium em limpeza. O DaisyDisk mostra que um mapa visual do disco encanta (backlog).
- **Desenvolvedor:** o ClearDisk, o DevCleaner e o kondo confirmam a demanda. Filtro por idade ("projetos parados há 30 dias") é essencial.
- **Restos de apps:** o Pearcleaner mostra a demanda, mas o risco é alto, então o nível fica em "atenção".

## Referências da Apple

- [Free up storage space on Mac](https://support.apple.com/102624): Lixeira, apps sem uso, backups de iPhone e iPad; o macOS limpa caches e logs seguros quando falta espaço.
- [Optimize storage space on your Mac](https://support.apple.com/guide/mac-help/sysp4ee93ca4/mac): o painel Armazenamento dos Ajustes.
- [File System Programming Guide: macOS Library Directory Details](https://developer.apple.com/library/archive/documentation/FileManagement/Conceptual/FileSystemProgrammingGuide/MacOSXDirectories/MacOSXDirectories.html): `Library/Caches` pode ser apagado pelo sistema; apps devem recriar.
- [Reducing your app's disk usage](https://developer.apple.com/documentation/xcode/reducing-your-app-s-disk-usage): conteúdo recriável vai para caches ou para a pasta temporária.
- [Xcode Help: Derived data location](https://help.apple.com/xcode/mac/current/en.lproj/deva52afe8a4.html): `~/Library/Developer/Xcode/DerivedData` guarda índices, logs e produtos de build.
- [`NSBackgroundActivityScheduler`](https://developer.apple.com/documentation/foundation/nsbackgroundactivityscheduler): tarefas periódicas de manutenção, adiáveis pelo sistema.
- [`SMAppService.mainApp`](https://developer.apple.com/documentation/servicemanagement/smappservice/mainapp): abrir ao iniciar a sessão (macOS 13+).
- [`volumeAvailableCapacityForImportantUsageKey`](https://developer.apple.com/documentation/foundation/urlresourcekey/volumeavailablecapacityforimportantusagekey): o "disponível" do Finder, que já inclui o espaço purgeable.
- [Apple Platform Security: proteção de dados do app](https://support.apple.com/guide/security/secddd1d86a6/web): consentimento para Documentos, Downloads, Mesa e iCloud Drive (TCC).
- [HIG: The menu bar](https://developer.apple.com/design/human-interface-guidelines/the-menu-bar) e [WWDC25, sessão 310 (Liquid Glass)](https://developer.apple.com/videos/play/wwdc2025/310/).

## Espaço purgeable e snapshots (fontes independentes)

- [Eclectic Light: What space is purgeable, and how to purge it?](https://eclecticlight.co/2026/11/25/what-space-is-purgeable-and-how-to-purge-it/)
- [Eclectic Light: Caches and purging in macOS Tahoe](https://eclecticlight.co/2026/09/02/caches-and-purging-in-macos-tahoe/)
- [Eclectic Light: Aren't snapshots purgeable?](https://eclecticlight.co/2026/08/24/arent-snapshots-purgeable/)
- [Apple Developer Forums: How to query purgeable space?](https://developer.apple.com/forums/thread/127736)

Conclusão: o valor purgeable não tem definição oficial e é instável, por isso o app o mostra só como informação (feature 011). O `tmutil listlocalsnapshots` lista os snapshots, mas não informa o tamanho.

## Ideias para depois

- Mapa de disco em sunburst (inspirado no DaisyDisk), só para navegação.
- CLI/JSON para Raycast e scripts.
- Servidor MCP local, como o Burrow, para agentes consultarem o que pode ser limpo.
