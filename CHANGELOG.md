# Changelog

Todas as mudanças notáveis deste projeto serão documentadas neste arquivo.

O formato segue [Keep a Changelog](https://keepachangelog.com/pt-BR/1.1.0/) e este projeto adere ao [Versionamento Semântico](https://semver.org/lang/pt-BR/).

## [2.0.0] - 2026-12-24

### Adicionado
- Sistema de coordenadas lógico normalizado em `1200×1800` (`PageConstants` e `CanvasCoordinateMapper`) com conversão bidirecional tela ↔ página e migração automática de projetos legados `.inkflow.json` (`v1 → v2`).
- Gerenciamento seguro de ciclo de vida de `ui.Image` (`image_lifecycle.dart`) com descarte automático apenas de imagens órfãs no undo/redo, troca/remoção de páginas, scanner e `dispose()`.
- Redesign visual na estética **Industrial** (paleta `#0B0C0A`/`#121411`, acento único âmbar `#FFB800`, cantos retos, bordas hairline de `1px`, tipografia monoespaçada com números tabulares).
- Marcas de corte tipográficas (`CropMarksFrame`) ao redor da página e barra de status inferior (`StudioStatusBar`) com ferramenta ativa, espessura em `px`, camada, opacidade, fólio e dimensões.
- Layout responsivo para telas compactas (`< 840px` com drawers sobrepostos e scrim; `< 720px` com barra superior compacta sem overflow em `375×667`).
- Testes unitários e de widget para `CanvasCoordinateMapper`, ciclo de vida de `ui.Image` e layout responsivo.
- Script `scripts/build_appimage.sh` e suporte a empacotamento **Linux AppImage** + dependência `lld` no workflow de release.

### Alterado
- Substituição de `context.watch<StudioController>()` por `Selector` granular e `context.read` nas telas e painéis.
- `DrawingCanvas` separado em `_ComicCanvasPainter` (dentro de `RepaintBoundary`) e `_ToolOverlayPainter` com `shouldRepaint` real; conta-gotas e balde de tinta executados sobre renderização offscreen `1200×1800`.
- `canvas_renderer.dart` otimizado para pular `saveLayer` quando desnecessário e reutilizar `Path` em cache (`Expando<Path>`).
- Exportação PNG e PDF padronizada diretamente a partir de `renderPageToImage` em `1200×1800`.
- Diálogos (seletor de cor, scanner, salvar/abrir projeto) e barra do laço alinhados ao tema Industrial.

### Corrigido
- Desalinhamento de traços, laço e preenchimentos (balde de tinta) ao redimensionar a janela ou abrir projetos em resoluções diferentes.
- Vazamento de memória de `ui.Image` no histórico undo/redo e no scanner de papel.
- Overflow horizontal/vertical da barra superior, painéis laterais e barra de ferramentas em viewports estreitos.

## [1.0.0-b2] - 2026-12-16

### Adicionado
- Release inicial do estúdio inkFlow (Android, Linux e Windows).
