# API & Technical Documentation

VGA Font Editor provides a reusable pure QB64-PE [PSF1](https://en.wikipedia.org/wiki/PC_Screen_Font) (PC Screen Font v1) library in `source/`:

- [`source/PSF1.bi`](../source/PSF1.bi) / [`source/PSF1.bm`](../source/PSF1.bm) — Loader, writer, glyph editor helpers, and pixel-accurate renderer for 8-pixel-wide, 256-glyph PSF1 fonts.

## Integration

Copy the required `.bi` and `.bm` files from [`source/`](../source/) into your project:

- `PSF1.bi` requires `Vector2i.bi`.
- `PSF1.bm` requires `PSF1.bi` and `File.bi`.
- Include the `.bm` implementation files (`Asc.bm`, `File.bm`, `Pathname.bm`, `PSF1.bm`, `String.bm`) in alphabetical order in your main `.bas` file before program logic. Each `.bm` includes its own matching `.bi` and direct dependencies. See [`source/VGAFontEditor.bas`](../source/VGAFontEditor.bas).

---

## PSF1 API (`source/PSF1.bi`)

### Constants

```qb64
' PSF1 file header magic bytes
CONST PSF1_MAGIC0~%% = &H36~%%
CONST PSF1_MAGIC1~%% = &H04~%%

' Fixed font glyph width in pixels
CONST PSF1_FONT_WIDTH& = 8&
```

### Types

```qb64
' An in-memory PSF1 font representation
TYPE PSF1
    fontSize AS Vector2i ' font width and height in pixels
    bitmap AS STRING ' bitmap of all 256 glyphs in the font
END TYPE
```

### Procedures

```qb64
' Rendering & font loading
DECLARE FUNCTION PSF1_LoadFontFromMemory (buffer AS STRING, fontData AS PSF1) AS _BYTE
DECLARE FUNCTION PSF1_LoadFontFromFile (fileName AS STRING, fontData AS PSF1) AS _BYTE
DECLARE SUB PSF1_SetCurrentFont (fontData AS PSF1)
DECLARE FUNCTION PSF1_GetFontWidth () AS _UNSIGNED _BYTE
DECLARE FUNCTION PSF1_GetFontHeight () AS _UNSIGNED _BYTE
DECLARE FUNCTION PSF1_GetDrawStringWidth (text AS STRING) AS LONG
DECLARE SUB PSF1_DrawCharacter (codePoint AS _UNSIGNED _BYTE, x AS LONG, y AS LONG)
DECLARE SUB PSF1_DrawString (text AS STRING, x AS LONG, y AS LONG)

' Editing & persistence
DECLARE SUB PSF1_SetFontHeight (fontHeight AS _UNSIGNED _BYTE)
DECLARE FUNCTION PSF1_GetFont () AS STRING
DECLARE FUNCTION PSF1_SetFont (buffer AS STRING) AS _BYTE
DECLARE FUNCTION PSF1_GetGlyphBitmap (codePoint AS _UNSIGNED _BYTE) AS STRING
DECLARE SUB PSF1_SetGlyphBitmap (codePoint AS _UNSIGNED _BYTE, glyphBitmap AS STRING)
DECLARE FUNCTION PSF1_GetGlyphPixel (codePoint AS _UNSIGNED _BYTE, x AS LONG, y AS LONG) AS _BYTE
DECLARE SUB PSF1_SetGlyphPixel (codePoint AS _UNSIGNED _BYTE, x AS LONG, y AS LONG, isSet AS _BYTE)
DECLARE SUB PSF1_SetGlyphDefaultBitmap (codePoint AS _UNSIGNED _BYTE)
DECLARE FUNCTION PSF1_SaveFont (fileName AS STRING) AS _BYTE
```

### Behavior Notes

- `PSF1_LoadFontFromMemory` checks for at least 5 bytes, validates `PSF1_MAGIC0`/`PSF1_MAGIC1`, ignores the mode byte, requires a nonzero height byte, and sets the active font automatically if no font is currently loaded.
- `PSF1_LoadFontFromFile` reads the file via `File_Load` (supports local disk paths and HTTP URLs) and delegates to `PSF1_LoadFontFromMemory`.
- `PSF1_DrawCharacter` and `PSF1_DrawString` draw using the current foreground color, `_BACKGROUNDCOLOR`, and `_PRINTMODE` (`_KEEPBACKGROUND`, `_ONLYBACKGROUND`, or default fill background).
- `PSF1_SetFontHeight` replaces the active font bitmap buffer and initializes all 256 glyphs from QB64-PE's matching built-in font (`8`, `14`, or `16`).
- `PSF1_SetFont` accepts raw 256-glyph bitmap data whose byte length is a nonzero multiple of 256.
- `PSF1_SaveFont` always writes mode byte `0` and overwrites existing files without prompting; callers should confirm overwrites first.

---

## Technical Reference

### What Is a VGA ROM Font?

VGA ROM fonts are fixed-width bitmap fonts embedded in the VGA ROM BIOS. See:

- [VGA Fonts](https://wiki.osdev.org/VGA_Fonts)
- [VGA ROM Fonts](http://www.alexandrugroza.ro/microelectronics/essays-research/vga-rom-fonts/index.html)
- [romfont](https://github.com/spacerace/romfont)

### Glyph Bitmap Layout in Memory

Each bit represents one pixel: `0` encodes background and `1` encodes foreground. VGA fonts are always 8 bits wide, so each byte stores one scanline row. For `'A'` in a typical 8×16 font:

```text
00000000b  byte  0
00000000b  byte  1
00000000b  byte  2
00010000b  byte  3
00111000b  byte  4
01101100b  byte  5
11000110b  byte  6
11000110b  byte  7
11111110b  byte  8
11000110b  byte  9
11000110b  byte 10
11000110b  byte 11
11000110b  byte 12
00000000b  byte 13
00000000b  byte 14
00000000b  byte 15
```

A full 256-glyph font bitmap is `256 * fontHeight` bytes (`256 * 16 = 4096` bytes for 8×16 fonts). The starting offset of a character (0-based) is `codePoint * fontHeight`.

### PSF1 File Format

The PSF1 ([PC Screen Font](https://en.wikipedia.org/wiki/PC_Screen_Font)) files produced by `bin2psf` and `VGAFontEditor` consist of a 4-byte header followed by the raw 256-glyph bitmap:

```text
+--------------------------------------------+
| PSF1_MAGIC0 0x36 (1 byte)                  |
+--------------------------------------------+
| PSF1_MAGIC1 0x04 (1 byte)                  |
+--------------------------------------------+
| MODE (1 byte; set to 0)                    |
+--------------------------------------------+
| FONT HEIGHT (1 byte)                       |
+--------------------------------------------+
| CHAR 1 SCAN LINE 1 (1 byte)                |
| CHAR 1 SCAN LINE 2 (1 byte)                |
| CHAR 1 SCAN LINE 3 (1 byte)                |
| CHAR 1 SCAN LINE 4 (1 byte)                |
| CHAR 1 SCAN LINE 5 (1 byte)                |
|                    ..                      |
|                    ..                      |
|                    ..                      |
| CHAR 1 SCAN LINE <FONT HEIGHT>  (1 byte)   |
+--------------------------------------------+
| CHAR 2 SCAN LINE 1 (1 byte)                |
| CHAR 2 SCAN LINE 2 (1 byte)                |
| CHAR 2 SCAN LINE 3 (1 byte)                |
| CHAR 2 SCAN LINE 4 (1 byte)                |
| CHAR 2 SCAN LINE 5 (1 byte)                |
|                    ..                      |
|                    ..                      |
|                    ..                      |
| CHAR 2 SCAN LINE <FONT HEIGHT>  (1 byte)   |
+--------------------------------------------+
|                    ..                      |
|                    ..                      |
|                    ..                      |
+--------------------------------------------+
| CHAR 256 SCAN LINE 1 (1 byte)              |
| CHAR 256 SCAN LINE 2 (1 byte)              |
| CHAR 256 SCAN LINE 3 (1 byte)              |
| CHAR 256 SCAN LINE 4 (1 byte)              |
| CHAR 256 SCAN LINE 5 (1 byte)              |
|                    ..                      |
|                    ..                      |
|                    ..                      |
| CHAR 256 SCAN LINE <FONT HEIGHT>  (1 byte) |
+--------------------------------------------+
```
