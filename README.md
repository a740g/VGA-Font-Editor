# VGA Font Editor

A cross-platform editor, converter, and reusable [PSF1](https://en.wikipedia.org/wiki/PC_Screen_Font) font library for 8-pixel-wide VGA ROM fonts, written in pure [QB64-PE](https://github.com/QB64-Phoenix-Edition/QB64pe) with no third-party dependencies.

![Screenshot](screenshots/Screenshot1.png)
![Screenshot](screenshots/Screenshot2.png)
![Screenshot](screenshots/Screenshot3.png)
![Screenshot](screenshots/Screenshot4.png)

## Features

- Pure QB64-PE implementation with no third-party libraries
- Cross-platform support for Windows, Linux, and macOS
- Supports 8×8 through 8×32 PSF1 (PC Screen Font v1) fonts with 256 glyphs
- Imports fonts from PSF1 files, raw 256-glyph VGA ROM font dumps, and 16×16 or 32×8 glyph atlas images (any format supported by QB64-PE)
- Interactive character selector and glyph editor with keyboard and mouse support, clipboard cut/copy/paste, flips, invert, lines, and wrap-around shifts
- Includes `bin2psf` command-line utility for batch-converting raw VGA ROM dumps to PSF1
- Includes reusable `PSF1.bi` / `PSF1.bm` library for rendering and editing fonts

## Requirements

- [QB64-PE](https://github.com/QB64-Phoenix-Edition/QB64pe/releases/latest) 4.8.1 or newer
- GNU `make` (optional, for command-line builds)

## Building & Running

### Command Line

```sh
make
```

This builds `VGAFontEditor` and `bin2psf` (`.exe` on Windows) in the project root.

If `qb64pe` is not located in `.`, `../qb64pe`, `../QB64pe`, or `../QB64PE`, pass its directory explicitly:

```sh
make QB64PE_PATH=/path/to/qb64pe
```

To remove build artifacts (including any executables produced inside `source/`):

```sh
make clean
```

### QB64-PE IDE

Open [source/VGAFontEditor.bas](source/VGAFontEditor.bas) (or [source/bin2psf.bas](source/bin2psf.bas)) in the QB64-PE IDE and press `F5` to compile and run.

## Usage

### Editor

```text
VGAFontEditor [fontfile.psf]
```

Pass `/?` or `-?` to display syntax help.

| Context | Control | Action |
| --- | --- | --- |
| Welcome screen | `F1` | Load an existing `.psf` font |
| Welcome screen | `F2` | Create a new font (height `8`–`32`) |
| Welcome screen | `F3` | Import from a glyph atlas image or raw ROM dump |
| Welcome screen | `Enter` | Open the character selector (when a font is loaded) |
| Welcome screen | `Esc` | Quit |
| Character selector | Arrow keys / Mouse | Move selection across the 256 glyphs |
| Character selector | `Enter` / Left or Right click | Edit selected character |
| Character selector | `F1` / `F2` / `F9` | Load / New / Save font |
| Character selector | `F5` | Show font preview |
| Character selector | `Esc` | Return to welcome screen |
| Glyph editor | Arrow keys / Mouse | Move pixel cursor |
| Glyph editor | Left button / Right button | Turn pixel on / off |
| Glyph editor | `Space` | Toggle pixel |
| Glyph editor | `Delete` / `Insert` | Clear / fill glyph |
| Glyph editor | `X` / `C` / `P` | Cut / copy / paste glyph |
| Glyph editor | `H` / `V` / `I` | Flip horizontal / flip vertical / invert glyph |
| Glyph editor | `A` / `W` | Draw horizontal / vertical line through cursor |
| Glyph editor | `Home` / `End` / `PgUp` / `PgDn` | Slide glyph left / right / up / down (wrap-around) |
| Glyph editor | `Enter` / `Esc` | Save & return / cancel & return |
| Any | `Alt+Enter` | Toggle fullscreen |

### `bin2psf`

```text
bin2psf [filespec]
```

Converts raw 256-glyph VGA ROM font dumps into `filespec.psf`. Supports wildcards and will not overwrite existing `.psf` files.

## Library & Technical Documentation

See [docs/API.md](docs/API.md) for `PSF1.bi` / `PSF1.bm` integration instructions, full API signatures, glyph bitmap layout, and the PSF1 file format reference.

Many example fonts are included in `fonts/`. Their original sources are unknown, so creating your own fonts with this tool is recommended for your projects.

## Assets

- [ANSI Art](https://16colo.rs/artist/grymmjack) by [Rick Christy](https://github.com/grymmjack)
- [Icon](https://www.iconarchive.com/artist/umut-pulat.html) by [Umut Pulat](http://12m3.deviantart.com/)
