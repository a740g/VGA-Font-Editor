# API & Technical Documentation

VGA Font Editor provides a standalone, zero-dependency, pure QB64-PE bitmap font library in `source/`:

- [`source/BitmapFont.bi`](../source/BitmapFont.bi) / [`source/BitmapFont.bm`](../source/BitmapFont.bm) — Fixed 256-glyph canonical bitmap font model, `_LOADFONT` probing/import, raw VGA ROM loader, smart bitmap atlas importer (with built-in `_LOADIMAGE` pixel scalers), lazy 32-bpp software atlas, scaled/tinted software renderer, PSF1 exporter, BDF 2.1 exporter, and lossless atlas exporter (`_SAVEIMAGE`).

## Integration

Copy only **2 files** into any QB64-PE project:

- [`source/BitmapFont.bi`](../source/BitmapFont.bi)
- [`source/BitmapFont.bm`](../source/BitmapFont.bm)

`BitmapFont` has **zero** external module dependencies and **zero** global state. Include `BitmapFont.bi` in headers or before calling code, and include `BitmapFont.bm` in your main `.bas` file (alphabetically alongside other `.bm` includes).

---

## `BitmapFont` API (`source/BitmapFont.bi`)

### Constants

- **Canonical glyph count & format:**
  - `BITMAPFONT_GLYPH_COUNT& = 256&`
  - `BITMAPFONT_FORMAT_MONO1~%% = 0~%%` (packed 1-bit MSB-first monochrome bitmap)
- **Source identifiers (`meta.sourceFormat`):**
  - `BITMAPFONT_SRC_NONE~%%`, `BITMAPFONT_SRC_CREATED~%%`, `BITMAPFONT_SRC_LOADFONT~%%`, `BITMAPFONT_SRC_RAW~%%`, `BITMAPFONT_SRC_ATLAS~%%`
- **Atlas background detection modes:**
  - `BITMAPFONT_BG_AUTO~%%`, `BITMAPFONT_BG_ALPHA~%%`, `BITMAPFONT_BG_TOP_LEFT~%%`, `BITMAPFONT_BG_BOTTOM_RIGHT~%%`, `BITMAPFONT_BG_CUSTOM~%%`
- **Built-in `_LOADIMAGE` atlas pixel scalers (`BitmapFont_AtlasOptions.scaler`):**
  - `BITMAPFONT_SCALER_NONE~%%`, `BITMAPFONT_SCALER_SXBR2~%%`, `BITMAPFONT_SCALER_SXBR3~%%`, `BITMAPFONT_SCALER_SXBR4~%%`, `BITMAPFONT_SCALER_MMPX2~%%`, `BITMAPFONT_SCALER_HQ2XA~%%`, `BITMAPFONT_SCALER_HQ2XB~%%`, `BITMAPFONT_SCALER_HQ3XA~%%`, `BITMAPFONT_SCALER_HQ3XB~%%`, `BITMAPFONT_SCALER_COUNT~%%`
- **Canvas alignment constants:**
  - `BITMAPFONT_ALIGN_LEFT~%%`, `BITMAPFONT_ALIGN_CENTER~%%`, `BITMAPFONT_ALIGN_RIGHT~%%`
  - `BITMAPFONT_VALIGN_TOP~%%`, `BITMAPFONT_VALIGN_CENTER~%%`, `BITMAPFONT_VALIGN_BOTTOM~%%`
- **Error codes (`0` = success):**
  - `BITMAPFONT_OK&`, `BITMAPFONT_ERR_INVALID_ARG&`, `BITMAPFONT_ERR_FILE_NOT_FOUND&`, `BITMAPFONT_ERR_FILE_EXISTS&`, `BITMAPFONT_ERR_IO&`, `BITMAPFONT_ERR_UNSUPPORTED_FMT&`, `BITMAPFONT_ERR_BAD_DIMENSIONS&`, `BITMAPFONT_ERR_GLYPH_OOB&`, `BITMAPFONT_ERR_IMAGE_ALLOC&`, `BITMAPFONT_ERR_LOADFONT_FAILED&`, `BITMAPFONT_ERR_WIDTH_NOT_8&`, `BITMAPFONT_ERR_HEIGHT_RANGE&`, `BITMAPFONT_ERR_LOSSY_FORMAT&`, `BITMAPFONT_ERR_EXT_MISMATCH&`
- **Defaults & bounds:**
  - `BITMAPFONT_ATLAS_COLS_DEFAULT& = 16&`
  - `BITMAPFONT_DEFAULT_THRESHOLD~%% = 128~%%`
  - `BITMAPFONT_PROBE_SIZE_MIN& = 3&`, `BITMAPFONT_PROBE_SIZE_MAX& = 128&`
  - `BITMAPFONT_SCALABLE_SIZE_MIN& = 8&`, `BITMAPFONT_SCALABLE_SIZE_MAX& = 120&`
  - `BITMAPFONT_PSF1_WIDTH& = 8&`, `BITMAPFONT_PSF1_HEIGHT_MIN& = 1&`, `BITMAPFONT_PSF1_HEIGHT_MAX& = 255&`

### Types

- `BitmapFont_AtlasOptions` — `gridCols`, `gridRows`, `cellOffsetX`, `cellOffsetY`, `cellPadX`, `cellPadY`, `firstGlyph`, `bgMode`, `bgColor`, `threshold`, `invertPolarity`, `scaler`.
- `BitmapFont_LoadFontOptions` — `requestedHeight`, `fontIndex`, `threshold`, `clipToAscender`.
- `BitmapFont_ImportMeta` — `sourceFormat`, `sourcePath`, `originalWidth`, `originalHeight`, `originalCellCount`, `detectedCols`, `detectedRows`, `detectedBgColor`, `wasPadded`, `wasTruncated`, `isPSF1Mode0`.
- `BitmapFont` — caller-owned font record holding `isValid`, `pixelFormat`, `glyphW`, `glyphH`, `rowBytes`, `glyphBytes`, `glyphData`, `atlasCols`, `atlasRows`, `atlasFgColor`, `atlasBgColor`, `swAtlas`, `swDirty`, `lastError`, and `meta`.

### Procedures

```qb64
' Lifecycle & creation
DECLARE FUNCTION BitmapFont_Create (fontData AS BitmapFont, glyphW AS LONG, glyphH AS LONG) AS _BYTE
DECLARE SUB BitmapFont_Clone (srcFont AS BitmapFont, dstFont AS BitmapFont)
DECLARE SUB BitmapFont_Free (fontData AS BitmapFont)

' Font probing & importing
DECLARE FUNCTION BitmapFont_ProbeFontSizes (fileName AS STRING, fontIndex AS LONG, outMinSize AS LONG, outMaxSize AS LONG) AS _BYTE
DECLARE FUNCTION BitmapFont_ProbeFont (fileName AS STRING, outMinSize AS LONG, outMaxSize AS LONG, outMaxIndex AS LONG) AS _BYTE
DECLARE FUNCTION BitmapFont_GetScalerName (scaler AS _UNSIGNED _BYTE) AS STRING
DECLARE FUNCTION BitmapFont_GetScalerFactor (scaler AS _UNSIGNED _BYTE) AS LONG
DECLARE FUNCTION BitmapFont_Load (fontData AS BitmapFont, fileName AS STRING, requestedHeight AS LONG) AS _BYTE
DECLARE FUNCTION BitmapFont_ImportLoadFont (fontData AS BitmapFont, fileName AS STRING, options AS BitmapFont_LoadFontOptions) AS _BYTE
DECLARE FUNCTION BitmapFont_LoadRaw (fontData AS BitmapFont, fileName AS STRING) AS _BYTE
DECLARE FUNCTION BitmapFont_LoadRawMemory (fontData AS BitmapFont, buffer AS STRING) AS _BYTE
DECLARE FUNCTION BitmapFont_ImportAtlas (fontData AS BitmapFont, fileName AS STRING, options AS BitmapFont_AtlasOptions) AS _BYTE
DECLARE FUNCTION BitmapFont_ImportAtlasImage (fontData AS BitmapFont, imgHandle AS LONG, options AS BitmapFont_AtlasOptions) AS _BYTE

' Export & explicit conversion
DECLARE FUNCTION BitmapFont_EncodePSF1 (fontData AS BitmapFont, outBuffer AS STRING) AS _BYTE
DECLARE FUNCTION BitmapFont_SavePSF1 (fontData AS BitmapFont, fileName AS STRING, overwrite AS _BYTE) AS _BYTE
DECLARE FUNCTION BitmapFont_EncodeBDF (fontData AS BitmapFont, fontName AS STRING, outBuffer AS STRING) AS _BYTE
DECLARE FUNCTION BitmapFont_SaveBDF (fontData AS BitmapFont, fileName AS STRING, fontName AS STRING, overwrite AS _BYTE) AS _BYTE
DECLARE FUNCTION BitmapFont_SaveAtlasImage (fontData AS BitmapFont, fileName AS STRING, imageFormat AS STRING, cols AS LONG, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG, scale AS LONG, overwrite AS _BYTE) AS _BYTE
DECLARE FUNCTION BitmapFont_ResizeCanvas (srcFont AS BitmapFont, dstFont AS BitmapFont, newW AS LONG, newH AS LONG, alignX AS _UNSIGNED _BYTE, alignY AS _UNSIGNED _BYTE) AS _BYTE
DECLARE FUNCTION BitmapFont_Resample (srcFont AS BitmapFont, dstFont AS BitmapFont, newW AS LONG, newH AS LONG, threshold AS _UNSIGNED _BYTE) AS _BYTE

' Metadata & error reporting
DECLARE FUNCTION BitmapFont_GetWidth (fontData AS BitmapFont) AS LONG
DECLARE FUNCTION BitmapFont_GetHeight (fontData AS BitmapFont) AS LONG
DECLARE FUNCTION BitmapFont_GetStringWidth (fontData AS BitmapFont, text AS STRING) AS LONG
DECLARE FUNCTION BitmapFont_GetStringWidthScaled (fontData AS BitmapFont, text AS STRING, scale AS SINGLE) AS LONG
DECLARE FUNCTION BitmapFont_GetLastError (fontData AS BitmapFont) AS LONG
DECLARE FUNCTION BitmapFont_GetErrorText (errorCode AS LONG) AS STRING

' Canonical glyph access & editing
DECLARE FUNCTION BitmapFont_GetGlyphPixel (fontData AS BitmapFont, glyphIdx AS LONG, x AS LONG, y AS LONG) AS _BYTE
DECLARE SUB BitmapFont_SetGlyphPixel (fontData AS BitmapFont, glyphIdx AS LONG, x AS LONG, y AS LONG, isSet AS _BYTE)
DECLARE FUNCTION BitmapFont_GetGlyphBitmap (fontData AS BitmapFont, glyphIdx AS LONG) AS STRING
DECLARE SUB BitmapFont_SetGlyphBitmap (fontData AS BitmapFont, glyphIdx AS LONG, glyphBitmap AS STRING)
DECLARE SUB BitmapFont_ClearGlyph (fontData AS BitmapFont, glyphIdx AS LONG)
DECLARE SUB BitmapFont_FillGlyph (fontData AS BitmapFont, glyphIdx AS LONG)
DECLARE SUB BitmapFont_InvertGlyph (fontData AS BitmapFont, glyphIdx AS LONG)
DECLARE SUB BitmapFont_FlipGlyphH (fontData AS BitmapFont, glyphIdx AS LONG)
DECLARE SUB BitmapFont_FlipGlyphV (fontData AS BitmapFont, glyphIdx AS LONG)
DECLARE SUB BitmapFont_ShiftGlyph (fontData AS BitmapFont, glyphIdx AS LONG, deltaX AS LONG, deltaY AS LONG, wrapAround AS _BYTE)
DECLARE SUB BitmapFont_DrawGlyphLineH (fontData AS BitmapFont, glyphIdx AS LONG, rowY AS LONG, isSet AS _BYTE)
DECLARE SUB BitmapFont_DrawGlyphLineV (fontData AS BitmapFont, glyphIdx AS LONG, colX AS LONG, isSet AS _BYTE)
DECLARE SUB BitmapFont_SetGlyphBuiltin (fontData AS BitmapFont, glyphIdx AS LONG)

' Software atlas lifecycle
DECLARE SUB BitmapFont_SetAtlasLayout (fontData AS BitmapFont, cols AS LONG)
DECLARE SUB BitmapFont_SetAtlasColors (fontData AS BitmapFont, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG)
DECLARE FUNCTION BitmapFont_EnsureSoftwareAtlas (fontData AS BitmapFont) AS _BYTE
DECLARE FUNCTION BitmapFont_GetSoftwareAtlas (fontData AS BitmapFont) AS LONG
DECLARE SUB BitmapFont_ReleaseSoftwareAtlas (fontData AS BitmapFont)

' Software rendering & scaling
DECLARE SUB BitmapFont_DrawGlyph (fontData AS BitmapFont, glyphIdx AS LONG, x AS LONG, y AS LONG, destImg AS LONG, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG)
DECLARE SUB BitmapFont_DrawGlyphScaled (fontData AS BitmapFont, glyphIdx AS LONG, x AS LONG, y AS LONG, scale AS SINGLE, destImg AS LONG, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG, smooth AS _BYTE)
DECLARE SUB BitmapFont_DrawGlyphAtHeight (fontData AS BitmapFont, glyphIdx AS LONG, x AS LONG, y AS LONG, targetH AS LONG, destImg AS LONG, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG, smooth AS _BYTE)
DECLARE SUB BitmapFont_DrawGlyphEx (fontData AS BitmapFont, glyphIdx AS LONG, x AS SINGLE, y AS SINGLE, destW AS SINGLE, destH AS SINGLE, destImg AS LONG, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG, smooth AS _BYTE)
DECLARE SUB BitmapFont_DrawString (fontData AS BitmapFont, text AS STRING, x AS LONG, y AS LONG, destImg AS LONG, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG)
DECLARE SUB BitmapFont_DrawStringScaled (fontData AS BitmapFont, text AS STRING, x AS LONG, y AS LONG, scale AS SINGLE, letterGap AS LONG, destImg AS LONG, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG, smooth AS _BYTE)
DECLARE SUB BitmapFont_DrawStringAtHeight (fontData AS BitmapFont, text AS STRING, x AS LONG, y AS LONG, targetH AS LONG, letterGap AS LONG, destImg AS LONG, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG, smooth AS _BYTE)
DECLARE SUB BitmapFont_DrawStringEx (fontData AS BitmapFont, text AS STRING, x AS SINGLE, y AS SINGLE, destW AS SINGLE, destH AS SINGLE, letterGap AS SINGLE, destImg AS LONG, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG, smooth AS _BYTE)
```

---

## Ownership & Behavior Notes

- **Ownership:** Callers own every `BitmapFont` value. Always release instances with `BitmapFont_Free`. `BitmapFont_Clone` deep-copies `glyphData` and `meta` with no shared atlas handle (safe even when aliasing `srcFont` and `dstFont`). `BitmapFont_GetSoftwareAtlas` returns a borrowed handle; never call `_FREEIMAGE` on it. `BitmapFont_ImportAtlasImage` never frees the caller's image handle.
- **Lazy software atlas:** `swAtlas` is allocated only on first call to `BitmapFont_EnsureSoftwareAtlas`, `BitmapFont_GetSoftwareAtlas`, or atlas-backed scaled rendering. Edits update only the modified glyph cell in place when `swAtlas` is already built and clean.
- **Scaling & spacing:** `DrawStringEx` uses edge-aligned destination rectangles (`INT(x + i * pitch)` .. `INT(x + (i + 1) * pitch - letterGap) - 1`) so fractional scales never introduce 1-pixel gaps or overlapping columns. Pass `smooth = _FALSE` for crisp nearest-neighbor scaling or `_TRUE` for `_PUTIMAGE ..., _SMOOTH`.
- **`_LOADFONT` probing, extensions & CP437 caveat:** `BitmapFont_Load` recognizes `.psf`, `.psfu`, `.bdf`, `.pcf`, `.ttf`, `.ttc`, `.otf`, `.otc`, `.pfa`, `.pfb`, `.cid`, `.pfr`, `.t42`, `.woff`, `.fon`, and `.fnt` (falling back to `BitmapFont_LoadRaw` if `_LOADFONT` fails on `.fnt`). Scalable formats (`.ttf`, `.ttc`, `.otf`, `.otc`, `.pfa`, `.pfb`, `.cid`, `.pfr`, `.t42`, `.woff`) skip probing and report `8..120`; bitmap formats probe `3..128` via `_LOADFONT(..., "MONOSPACE, DONTBLEND", fontIndex)`. `BitmapFont_ProbeFont` additionally probes 0-based collection face indexes `1..31`. `.psf`/`.psfu` headers are inspected directly: `meta.isPSF1Mode0` is `_TRUE` only for plain PSF1 (mode `0`, 256 glyphs, no Unicode mapping table). For PSF files containing a Unicode mapping table (`PSF1_MODEHASTAB`), QB64-PE maps `CHR$(0..255)` through CP437; non-CP437 codepoints may appear blank or remapped, and glyphs `256..511` in `MODE512` fonts are ignored.
- **Smart atlas detection & pixel scalers:** `BitmapFont_Load` recognizes all 21 `_LOADIMAGE` extensions (`.png`, `.bmp`, `.dib`, `.gif`, `.qoi`, `.tga`, `.webp`, `.jpg`, `.jpeg`, `.jpe`, `.jfif`, `.pcx`, `.psd`, `.ico`, `.cur`, `.hdr`, `.pic`, `.pnm`, `.ppm`, `.pgm`, `.svg`). When `options.scaler` is non-zero (`BITMAPFONT_SCALER_SXBR2..HQ3XB`), `BitmapFont_ImportAtlas` passes the uppercase scaler name from `BitmapFont_GetScalerName` to `_LOADIMAGE`'s mode argument before extracting cells. When `gridCols = 0` and `gridRows = 0`, auto-detection tests `32×8` and `16×16`. When both divide cleanly, `32×8` is preferred if `16×16` would yield wider-than-tall cells (handling both `fntcol16` `256×H` sheets and `288×112` `mdacp437.png` while keeping `256×256` `sm_16x16.png` as `16×16`). `BITMAPFONT_BG_AUTO` checks for any pixel with alpha `< 255`, otherwise picks the most frequent outer-border RGB color.
- **Raw VGA ROM dumps:** Any unrecognized file extension in `BitmapFont_Load` is routed directly to `BitmapFont_LoadRaw`. `BitmapFont_LoadRawMemory` accepts nonzero multiples of 256 bytes (heights `1..255`) and rejects plain-text Unicode mapping lists starting with `"U+00"` (such as `fonts/raw/*.256`).
- **PSF1 export constraints:** Strictly requires `glyphW = 8` and `1 <= glyphH <= 255` (always 256 glyphs, mode `0`, no Unicode table). Returns `BITMAPFONT_ERR_WIDTH_NOT_8` or `BITMAPFONT_ERR_HEIGHT_RANGE` instead of silently modifying glyphs.
- **BDF 2.1 export (`BitmapFont_EncodeBDF` / `BitmapFont_SaveBDF`):** Writes LF-delimited BDF 2.1 text for any valid 256-glyph font (`glyphW >= 1`, `glyphH >= 1`) using `CHARSET_REGISTRY "ISO10646"` and `CHARSET_ENCODING "1"`. Each glyph `0..255` is emitted with `ENCODING <_MAPUNICODE(g)>` so all 256 CP437 characters round-trip accurately through QB64-PE's `_LOADFONT`.
- **Lossless atlas export:** `_SAVEIMAGE` lets `fileName`'s extension override `requirements$`. `BitmapFont_SaveAtlasImage` therefore validates **both** the format string and file extension against the lossless allowlist (`PNG`, `BMP`, `GIF`, `QOI`, `TGA`, `WEBP`), rejecting lossy formats (`JPG`, etc.) and extension mismatches.
- **Editor `Open` / `Save` / `Save As...` rules:** `Browse fonts/...` lists all files under `fonts/` recursively with no extension filter. `Save` (`Ctrl+S`) saves directly only for plain PSF1 (`.psf`, `meta.isPSF1Mode0` and still `8 × 1..255`), lossless atlas images (`PNG`, `BMP`, `GIF`, `QOI`, `TGA`, `WEBP` using the layout from Open or last `Save As...`, white foreground on transparent/black), or `.bdf` files previously saved by VGA Font Editor; otherwise it redirects to `Save As...`.

---

## Other Overhauled Modules

- [`source/TUI.bi`](../source/TUI.bi) / [`source/TUI.bm`](../source/TUI.bm) — Immediate-mode TUI adapted for 32-bpp ARGB graphics with cell-to-pixel surface binding (`TUI_SetSurface`), Audio/MIDI widgets removed, cell-space click hit-testing fix, `&` mnemonic accelerator support (Alt-revealed highlights/underlines, always shown in open popup menus, `TUI_StripAccel`, `Alt+key` menu bar switching, plain-key popup selection, and `TUI_Label`/`TUI_Panel` focus-next forwarding), single canonical APIs without `*Ex` suffixes (plus `TUI_ToggleButtonColor` for custom-colored toggles), pure label-less `[x .. x + w - 1]` `TUI_Slider` (with configurable `stepSize`), `TUI_ProgressBar`, and editable `TUI_NumberSpinner` widgets, plus `TUI_Label`, `TUI_StatusBar`, `TUI_MenuBar`, `TUI_MenuPopup`, `TUI_Checkbox`, and `TUI_TextInput`.
- [`source/Input.bi`](../source/Input.bi) / [`source/Input.bm`](../source/Input.bm) — Unified keyboard, mouse, controller, window, and drag-and-drop (`Input_HasDroppedFiles`, `Input_GetDroppedFileCount`, `Input_GetDroppedFile`) input polling.
- [`source/EditorUI.bi`](../source/EditorUI.bi) / [`source/EditorUI.bm`](../source/EditorUI.bm) — Editor layout, empty-state starfield + cached ANSI logo (`ANSIPrint.bi`/`.bm`), and modal dialogs.

---

## PSF1 File Format

The PSF1 ([PC Screen Font](https://en.wikipedia.org/wiki/PC_Screen_Font)) files written by `BitmapFont_SavePSF1` consist of a 4-byte header followed by the raw 256-glyph MSB-first bitmap (`256 * glyphH` bytes):

```text
+--------------------------------------------+
| PSF1_MAGIC0 0x36 (1 byte)                  |
+--------------------------------------------+
| PSF1_MAGIC1 0x04 (1 byte)                  |
+--------------------------------------------+
| MODE        0x00 (1 byte; no Unicode map)  |
+--------------------------------------------+
| FONT HEIGHT 1..255 (1 byte)                |
+--------------------------------------------+
| 256 glyphs * FONT HEIGHT bytes (MSB-first) |
+--------------------------------------------+
```
