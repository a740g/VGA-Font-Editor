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

```vb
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

## Examples

All examples below are standalone QB64-PE programs (`OPTION _EXPLICIT`) assuming `BitmapFont.bi` and `BitmapFont.bm` are copied next to your `.bas` file (or adjust the `'$INCLUDE` paths to `source/BitmapFont.bi` and `source/BitmapFont.bm` when running inside this repository).

### 1. Load & Render Text (Native + Scaled)

```vb
OPTION _EXPLICIT
'$INCLUDE:'BitmapFont.bi'

SCREEN _NEWIMAGE(800, 300, 32)

DIM myFont AS BitmapFont
IF NOT BitmapFont_Load(myFont, "fonts/8x16/16.F16.psf", 0) THEN
    PRINT "Load failed: "; BitmapFont_GetErrorText(BitmapFont_GetLastError(myFont))
    END 1
END IF

' Native 1:1 rendering (transparent background using alpha = 0)
BitmapFont_DrawString myFont, "Hello, BitmapFont!", 16, 16, 0, &HFFFFFFFF~&, &H00000000~&

' Uniform scaling with 1 px extra letter gap (crisp nearest-neighbor)
BitmapFont_DrawStringScaled myFont, "Scaled 2x", 16, 48, 2!, 1, 0, &HFF55FF55~&, &HFF102030~&, _FALSE

' Aspect-preserving scaling to an exact pixel height (bilinear smoothing enabled)
BitmapFont_DrawStringAtHeight myFont, "48px Tall", 16, 100, 48, 2, 0, &HFFFFFF55~&, &H00000000~&, _TRUE

_DISPLAY
SLEEP
BitmapFont_Free myFont
END

'$INCLUDE:'BitmapFont.bm'
```

### 2. Import a Bitmap Atlas (with Optional `_LOADIMAGE` Pixel Scaler)

```vb
OPTION _EXPLICIT
'$INCLUDE:'BitmapFont.bi'

SCREEN _NEWIMAGE(800, 200, 32)

DIM opts AS BitmapFont_AtlasOptions
opts.gridCols = 0                     ' 0 = auto-detect 32x8 or 16x16 against unscaled dimensions
opts.gridRows = 0
opts.bgMode = BITMAPFONT_BG_AUTO      ' Auto-detect alpha or dominant outer-border RGB color
opts.threshold = BITMAPFONT_DEFAULT_THRESHOLD
opts.scaler = BITMAPFONT_SCALER_SXBR2 ' Optional load-time _LOADIMAGE pixel scaler

DIM atlasFont AS BitmapFont
IF NOT BitmapFont_ImportAtlas(atlasFont, "fonts/atlas/05x08_IBMPC_DCA.png", opts) THEN
    PRINT "Atlas import failed: "; BitmapFont_GetErrorText(BitmapFont_GetLastError(atlasFont))
    END 1
END IF

PRINT "Imported glyph size:"; BitmapFont_GetWidth(atlasFont); "x"; BitmapFont_GetHeight(atlasFont)
BitmapFont_DrawStringScaled atlasFont, "From Atlas!", 16, 40, 2!, 1, 0, &HFFFFFFFF~&, &H00000000~&, _FALSE

_DISPLAY
SLEEP
BitmapFont_Free atlasFont
END

'$INCLUDE:'BitmapFont.bm'
```

### 3. Probe & Import a `_LOADFONT` Font (TTF / TTC / BDF / PCF / FON)

```vb
OPTION _EXPLICIT
'$INCLUDE:'BitmapFont.bi'

SCREEN _NEWIMAGE(800, 200, 32)

CONST FONT_PATH = "fonts/freetype_supported/Nouveau_IBM.ttf"

DIM AS LONG minSize, maxSize, maxIdx
IF NOT BitmapFont_ProbeFont(FONT_PATH, minSize, maxSize, maxIdx) THEN
    PRINT "Font cannot be loaded via _LOADFONT"
    END 1
END IF

DIM opts AS BitmapFont_LoadFontOptions
opts.requestedHeight = _CLAMP(24, minSize, maxSize)
opts.fontIndex = 0                    ' 0..maxIdx for collections (.ttc / .otc)
opts.threshold = BITMAPFONT_DEFAULT_THRESHOLD
opts.clipToAscender = _FALSE

DIM ttfFont AS BitmapFont
IF NOT BitmapFont_ImportLoadFont(ttfFont, FONT_PATH, opts) THEN
    PRINT "Import failed: "; BitmapFont_GetErrorText(BitmapFont_GetLastError(ttfFont))
    END 1
END IF

' Non-uniform scaling with edge-aligned fractional pitch
BitmapFont_DrawStringEx ttfFont, "Probed TTF", 16!, 24!, 24!, 32!, 1.5!, 0, &HFF88CCFF~&, &H00000000~&, _FALSE

_DISPLAY
SLEEP
BitmapFont_Free ttfFont
END

'$INCLUDE:'BitmapFont.bm'
```

### 4. Create, Edit Glyphs & Use the Software Atlas

```vb
OPTION _EXPLICIT
'$INCLUDE:'BitmapFont.bi'

SCREEN _NEWIMAGE(640, 360, 32)

DIM customFont AS BitmapFont
IF NOT BitmapFont_Create(customFont, 8, 16) THEN
    PRINT "Create failed: "; BitmapFont_GetErrorText(BitmapFont_GetLastError(customFont))
    END 1
END IF

' Seed all 256 glyphs from QB64-PE's built-in CP437 font, then customize glyph 'A' (65)
DIM g AS LONG
FOR g = 0 TO BITMAPFONT_GLYPH_COUNT - 1
    BitmapFont_SetGlyphBuiltin customFont, g
NEXT g
BitmapFont_InvertGlyph customFont, 65
BitmapFont_SetGlyphPixel customFont, 65, 0, 0, _FALSE

' Configure and retrieve the lazy 32-bpp software atlas (borrowed handle; do NOT _FREEIMAGE it)
BitmapFont_SetAtlasLayout customFont, 16
BitmapFont_SetAtlasColors customFont, &HFFFFFFFF~&, &HFF1E293B~&
DIM atlasImg AS LONG: atlasImg = BitmapFont_GetSoftwareAtlas(customFont)
IF atlasImg < _INVALID_IMAGE THEN
    _PUTIMAGE (16, 16), atlasImg, 0
END IF

_DISPLAY
SLEEP
BitmapFont_Free customFont
END

'$INCLUDE:'BitmapFont.bm'
```

### 5. Resize & Export (PSF1, BDF 2.1, and Lossless Atlas Image)

```vb
OPTION _EXPLICIT
'$INCLUDE:'BitmapFont.bi'

DIM srcFont AS BitmapFont
IF NOT BitmapFont_Load(srcFont, "fonts/8x16/16.F16.psf", 0) THEN
    PRINT "Load failed: "; BitmapFont_GetErrorText(BitmapFont_GetLastError(srcFont))
    END 1
END IF

' Pad 8x16 -> 8x20 centered vertically (PSF1 requires width = 8 and height = 1..255)
DIM paddedFont AS BitmapFont
IF BitmapFont_ResizeCanvas(srcFont, paddedFont, 8, 20, BITMAPFONT_ALIGN_CENTER, BITMAPFONT_VALIGN_CENTER) THEN
    IF NOT BitmapFont_SavePSF1(paddedFont, "out_8x20.psf", _TRUE) THEN
        PRINT "PSF1 save failed: "; BitmapFont_GetErrorText(BitmapFont_GetLastError(paddedFont))
    END IF
END IF

' Save as BDF 2.1 (CP437-mapped to Unicode; supports any glyph size >= 1)
IF NOT BitmapFont_SaveBDF(srcFont, "out_font.bdf", "MyCustomFont", _TRUE) THEN
    PRINT "BDF save failed: "; BitmapFont_GetErrorText(BitmapFont_GetLastError(srcFont))
END IF

' Save as a lossless 16-column PNG atlas (PNG, BMP, GIF, QOI, TGA, or WEBP; ext must match format)
IF NOT BitmapFont_SaveAtlasImage(srcFont, "out_atlas.png", "PNG", 16, &HFFFFFFFF~&, &H00000000~&, 1, _TRUE) THEN
    PRINT "Atlas save failed: "; BitmapFont_GetErrorText(BitmapFont_GetLastError(srcFont))
END IF

BitmapFont_Free paddedFont
BitmapFont_Free srcFont
END

'$INCLUDE:'BitmapFont.bm'
```

---

## Ownership & Behavior Notes

- **Ownership:** Callers own every `BitmapFont` value. Always release instances with `BitmapFont_Free`. `BitmapFont_Clone` deep-copies `glyphData` and `meta` with no shared atlas handle (safe even when aliasing `srcFont` and `dstFont`). `BitmapFont_GetSoftwareAtlas` returns a borrowed handle; never call `_FREEIMAGE` on it. `BitmapFont_ImportAtlasImage` never frees the caller's image handle.
- **Lazy software atlas:** `swAtlas` is allocated only on first call to `BitmapFont_EnsureSoftwareAtlas`, `BitmapFont_GetSoftwareAtlas`, or atlas-backed scaled rendering. Edits update only the modified glyph cell in place when `swAtlas` is already built and clean.
- **Scaling & spacing:** `DrawStringEx` uses edge-aligned destination rectangles (`INT(x + i * pitch)` .. `INT(x + (i + 1) * pitch - letterGap) - 1`) so fractional scales never introduce 1-pixel gaps or overlapping columns. Pass `smooth = _FALSE` for crisp nearest-neighbor scaling or `_TRUE` for `_PUTIMAGE ..., _SMOOTH`.
- **`_LOADFONT` probing, extensions & CP437 caveat:** `BitmapFont_Load` recognizes `.psf`, `.psfu`, `.bdf`, `.pcf`, `.ttf`, `.ttc`, `.otf`, `.otc`, `.pfa`, `.pfb`, `.cid`, `.pfr`, `.t42`, `.woff`, `.fon`, and `.fnt` (falling back to `BitmapFont_LoadRaw` if `_LOADFONT` fails on `.fnt`). Scalable formats (`.ttf`, `.ttc`, `.otf`, `.otc`, `.pfa`, `.pfb`, `.cid`, `.pfr`, `.t42`, `.woff`) skip probing and report `8..120`; bitmap formats probe `3..128` via `_LOADFONT(..., "MONOSPACE, DONTBLEND", fontIndex)`. `BitmapFont_ProbeFont` additionally probes 0-based collection face indexes `1..31`. `.psf`/`.psfu` headers are inspected directly: `meta.isPSF1Mode0` is `_TRUE` only for plain PSF1 (mode `0`, 256 glyphs, no Unicode mapping table). For PSF files containing a Unicode mapping table (`PSF1_MODEHASTAB`), QB64-PE maps `CHR$(0..255)` through CP437; non-CP437 codepoints may appear blank or remapped, and glyphs `256..511` in `MODE512` fonts are ignored.
- **Smart atlas detection & pixel scalers:** `BitmapFont_Load` recognizes all 21 `_LOADIMAGE` extensions (`.png`, `.bmp`, `.dib`, `.gif`, `.qoi`, `.tga`, `.webp`, `.jpg`, `.jpeg`, `.jpe`, `.jfif`, `.pcx`, `.psd`, `.ico`, `.cur`, `.hdr`, `.pic`, `.pnm`, `.ppm`, `.pgm`, `.svg`). When `options.scaler` is non-zero (`BITMAPFONT_SCALER_SXBR2..HQ3XB`), `BitmapFont_ImportAtlas` checks opacity on the unscaled image first, loads the scaled image using the uppercase scaler name from `BitmapFont_GetScalerName`, strips spurious corner translucency produced by `SXBR2`/`SXBR3`/`SXBR4` when the unscaled source was opaque, and multiplies `cellOffsetX`/`cellOffsetY`/`cellPadX`/`cellPadY` (provided in unscaled pixels) by `BitmapFont_GetScalerFactor(options.scaler)` (`1..4`). When `gridCols = 0` and `gridRows = 0`, `BitmapFont_ImportAtlasImage` auto-detects `32×8` vs `16×16` against the unscaled dimensions (when divisible by the scale factor) so scaling never distorts aspect-ratio grid selection. When both divide cleanly, `32×8` is preferred if `16×16` would yield wider-than-tall cells (handling both `fntcol16` `256×H` sheets and `288×112` `mdacp437.png` while keeping `256×256` `sm_16x16.png` as `16×16`). `BITMAPFONT_BG_AUTO` checks for any pixel with alpha `< 255`, otherwise picks the most frequent outer-border RGB color.
- **Raw VGA ROM dumps:** Any unrecognized file extension in `BitmapFont_Load` is routed directly to `BitmapFont_LoadRaw`. `BitmapFont_LoadRawMemory` accepts nonzero multiples of 256 bytes (heights `1..255`) and rejects plain-text Unicode mapping lists starting with `"U+00"` (such as `fonts/raw/*.256`).
- **PSF1 export constraints:** Strictly requires `glyphW = 8` and `1 <= glyphH <= 255` (always 256 glyphs, mode `0`, no Unicode table). Returns `BITMAPFONT_ERR_WIDTH_NOT_8` or `BITMAPFONT_ERR_HEIGHT_RANGE` instead of silently modifying glyphs.
- **BDF 2.1 export (`BitmapFont_EncodeBDF` / `BitmapFont_SaveBDF`):** Writes LF-delimited BDF 2.1 text for any valid 256-glyph font (`glyphW >= 1`, `glyphH >= 1`) using `CHARSET_REGISTRY "ISO10646"` and `CHARSET_ENCODING "1"`. Each glyph `0..255` is emitted with `ENCODING <_MAPUNICODE(g)>` so all 256 CP437 characters round-trip accurately through QB64-PE's `_LOADFONT`.
- **Lossless atlas export:** `_SAVEIMAGE` lets `fileName`'s extension override `requirements$`. `BitmapFont_SaveAtlasImage` therefore validates **both** the format string and file extension against the lossless allowlist (`PNG`, `BMP`, `GIF`, `QOI`, `TGA`, `WEBP`), rejecting lossy formats (`JPG`, etc.) and extension mismatches.
- **Editor `Open` / `Save` / `Save As...` rules:** `Browse fonts/...` lists all files under `fonts/` recursively with no extension filter. When the active font has unsaved edits, `Discard unsaved changes?` is prompted before opening `_OPENFILEDIALOG$`, the New Font modal, the Font Browser modal, or drag-and-drop import (cancelling a later dialog leaves the current font open and dirty). `Save` (`Ctrl+S`) saves directly only for plain PSF1 (`.psf`, `meta.isPSF1Mode0` and still `8 × 1..255`), lossless atlas images (`PNG`, `BMP`, `GIF`, `QOI`, `TGA`, `WEBP` using the layout from Open or last `Save As...`, white foreground on transparent/black), or `.bdf` files previously saved by VGA Font Editor; otherwise it redirects to `Save As...` with a safe default extension (`.psf` for `8 × 1..255`, `.bdf` otherwise — never suggesting non-saveable extensions such as `.ttf`, `.otf`, `.psfu`, or lossy images).
