# VGA Font Editor

A cross-platform bitmap font editor, importer, exporter, and standalone [BitmapFont](docs/API.md) library written in pure [QB64-PE](https://github.com/QB64-Phoenix-Edition/QB64pe) with no third-party dependencies.

![Screenshot](screenshots/Screenshot1.png)
![Screenshot](screenshots/Screenshot2.png)
![Screenshot](screenshots/Screenshot3.png)
![Screenshot](screenshots/Screenshot4.png)

## Features

- Pure QB64-PE implementation with no third-party libraries
- Cross-platform support for Windows, Linux, and macOS (including drag-and-drop via `_ACCEPTFILEDROP`)
- Unified **256-glyph**, fixed-width canonical font model at any width and height
- Opens:
  - QB64-PE `_LOADFONT` formats (`PSF`, `PSFU`, `BDF`, `PCF`, `TTF`, `TTC`, `OTF`, `OTC`, `PFA`, `PFB`, `CID`, `PFR`, `T42`, `WOFF`, `FON`, `FNT`) — loads `.psf`/`.psfu` and single-size/single-face bitmap fonts directly, and shows a size/face-index preview dialog for scalable or multi-size/multi-face fonts
  - Bitmap font atlas images supported by `_LOADIMAGE` (`PNG`, `BMP`, `DIB`, `GIF`, `QOI`, `TGA`, `WEBP`, `JPG`, `JPEG`, `JPE`, `JFIF`, `PCX`, `PSD`, `ICO`, `CUR`, `HDR`, `PIC`, `PNM`, `PPM`, `PGM`, `SVG`) with live grid/border/alpha/threshold/polarity preview and optional built-in `_LOADIMAGE` pixel scalers (`SXBR2`, `SXBR3`, `SXBR4`, `MMPX2`, `HQ2XA`, `HQ2XB`, `HQ3XA`, `HQ3XB`)
  - Raw 256-glyph 8-pixel-wide VGA ROM dumps (any unrecognized file extension is validated as a raw ROM dump; `.fnt` falls back to raw if `_LOADFONT` fails)
- Saves (`Save` / `Save As...`):
  - **PSF1** (`.psf`, v1 mode `0`, no Unicode table) — with an explicit conversion dialog when a font is not `8 × 1..255`
  - **BDF 2.1** (`.bdf`) — CP437-to-Unicode encoded (`ISO10646-1`) at any glyph size, round-tripping through QB64-PE's `_LOADFONT`
  - **Lossless bitmap atlas images** via `_SAVEIMAGE`: `PNG`, `BMP`, `GIF`, `QOI`, `TGA`, and `WEBP` (white foreground on transparent or black background)
  - Direct `Save` (`Ctrl+S`) is allowed only when saving back losslessly (plain PSF1 mode `0`, lossless atlas images using the opened/saved layout, or editor-saved `.bdf`); all other fonts redirect to `Save As...`
- Modern 1280×720 32-bpp resizable UI (`$RESIZE:SMOOTH`, built-in CP437 `_FONT 16`) with:
  - Animated starfield empty state featuring the classic ANSI logo (also available under `Help -> About`)
  - Unified workspace with 16×16 glyph overview, zoomed pixel editor, tools, font metadata, 4×4 tiled preview, and live scaled text preview (`1×`/`2×`/`3×`, optional smooth scaling)
  - Continuous LMB/RMB drag painting with 64-step Undo/Redo (`Ctrl+Z` / `Ctrl+Y`)
  - Built-in recursive `fonts/` browser (`Ctrl+B`, shows all files in `fonts/`) and full-screen preview (`F5`)
- Standalone zero-dependency `BitmapFont.bi` / `BitmapFont.bm` library ready to copy into other QB64-PE apps and games

## Requirements

- [QB64-PE](https://github.com/QB64-Phoenix-Edition/QB64pe/releases/latest) 4.8.1 or newer
- GNU `make` (optional, for command-line builds)

## Building & Running

### Command Line

```sh
make
```

This builds `VGAFontEditor` (`.exe` on Windows) in the project root.

To build and run the automated test suites (`tests/test_bitmapfont.bas` and `tests/test_tui.bas`):

```sh
make test
```

If `qb64pe` is not located in `.`, `../qb64pe`, `../QB64pe`, or `../QB64PE`, pass its directory explicitly:

```sh
make QB64PE_PATH=/path/to/qb64pe
```

To remove build artifacts:

```sh
make clean
```

### QB64-PE IDE

Open [source/VGAFontEditor.bas](source/VGAFontEditor.bas) in the QB64-PE IDE and press `F5` to compile and run.

## Usage

```text
VGAFontEditor [fontfile]
```

Pass `/?` or `-?` to display syntax help, or drag and drop any supported font or atlas image directly onto the window.

| Control | Action |
| --- | --- |
| `Ctrl+N` | Create new font (presets `8×8`, `8×14`, `8×16`, or `3×4..32×64`) |
| `Ctrl+O` | Open font or bitmap atlas image (dispatches by extension; unknown extensions try raw VGA ROM) |
| `Ctrl+B` | Browse all files in `fonts/` |
| `Ctrl+S` | Save losslessly in place (or redirect to `Save As...` if format/content would be lost) |
| `Ctrl+Shift+S` | Save As `.psf` (PSF1), `.bdf` (BDF 2.1), or lossless atlas (`.png`/`.bmp`/`.gif`/`.qoi`/`.tga`/`.webp`) |
| `Ctrl+R` | Convert / resize active font (`8 × 4..64`) |
| `Ctrl+Z` / `Ctrl+Y` (`Ctrl+Shift+Z`) | Undo / Redo (64-step history; 1 entry per drag stroke) |
| `Ctrl+X` / `Ctrl+C` / `Ctrl+V` | Cut / copy / paste glyph |
| `Ctrl+Q` | Quit editor |
| `F1` | Help -> About |
| `F5` | Full-screen text preview (`1×`/`2×`/`3×`, smooth toggle) |
| Left / Right drag | Paint pixel ON / OFF |
| Arrow keys / `Space` | Move pixel cursor / toggle pixel |
| `Shift+Arrows` | Shift glyph left / right / up / down |
| `[` / `]` | Previous / next glyph |
| `Delete` / `Insert` | Clear / fill glyph |
| `H` / `V` / `I` | Flip horizontal / flip vertical / invert glyph |
| `Shift+H` / `Shift+V` | Draw horizontal / vertical line through cursor |
| `1` / `2` / `3` | Live preview scale (`1×`/`2×`/`3×`) |
| `Tab` / `Shift+Tab` | Cycle focus across UI controls |
| `Alt+Enter` | Toggle fullscreen |
| `Esc` | Close active menu, dialog, or text input |

## Library & Technical Documentation

See [docs/API.md](docs/API.md) for `BitmapFont.bi` / `BitmapFont.bm` integration instructions, complete API signatures, scaling details, lossless atlas export rules, and the PSF1 file format reference.

Many example fonts are included in `fonts/`. Their original sources are unknown, so creating your own fonts with this tool is recommended for your projects.

## Assets

- [ANSI Art](https://16colo.rs/artist/grymmjack) by [Rick Christy](https://github.com/grymmjack)
- [Icon](https://www.iconarchive.com/artist/umut-pulat.html) by [Umut Pulat](http://12m3.deviantart.com/)
