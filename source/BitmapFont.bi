'-----------------------------------------------------------------------------------------------------------------------
' BitmapFont - Reusable 256-glyph bitmap font model, importers, software atlas, renderer, and exporters
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

' Fixed canonical glyph count
CONST BITMAPFONT_GLYPH_COUNT& = 256&

' Pixel storage format
CONST BITMAPFONT_FORMAT_MONO1~%% = 0~%% ' Packed 1-bit MSB-first monochrome bitmap

' Source format identifiers (recorded in BitmapFont_ImportMeta)
CONST BITMAPFONT_SRC_NONE~%% = 0~%%
CONST BITMAPFONT_SRC_CREATED~%% = 1~%%
CONST BITMAPFONT_SRC_LOADFONT~%% = 2~%%
CONST BITMAPFONT_SRC_RAW~%% = 3~%%
CONST BITMAPFONT_SRC_ATLAS~%% = 4~%%

' Atlas background detection modes
CONST BITMAPFONT_BG_AUTO~%% = 0~%%
CONST BITMAPFONT_BG_ALPHA~%% = 1~%%
CONST BITMAPFONT_BG_TOP_LEFT~%% = 2~%%
CONST BITMAPFONT_BG_BOTTOM_RIGHT~%% = 3~%%
CONST BITMAPFONT_BG_CUSTOM~%% = 4~%%

' Built-in _LOADIMAGE pixel scalers (applied at load time for atlas images)
CONST BITMAPFONT_SCALER_NONE~%% = 0~%%
CONST BITMAPFONT_SCALER_SXBR2~%% = 1~%%
CONST BITMAPFONT_SCALER_SXBR3~%% = 2~%%
CONST BITMAPFONT_SCALER_SXBR4~%% = 3~%%
CONST BITMAPFONT_SCALER_MMPX2~%% = 4~%%
CONST BITMAPFONT_SCALER_HQ2XA~%% = 5~%%
CONST BITMAPFONT_SCALER_HQ2XB~%% = 6~%%
CONST BITMAPFONT_SCALER_HQ3XA~%% = 7~%%
CONST BITMAPFONT_SCALER_HQ3XB~%% = 8~%%
CONST BITMAPFONT_SCALER_COUNT~%% = 9~%%

' Alignment for canvas crop / pad conversion
CONST BITMAPFONT_ALIGN_LEFT~%% = 0~%%
CONST BITMAPFONT_ALIGN_CENTER~%% = 1~%%
CONST BITMAPFONT_ALIGN_RIGHT~%% = 2~%%
CONST BITMAPFONT_VALIGN_TOP~%% = 0~%%
CONST BITMAPFONT_VALIGN_CENTER~%% = 1~%%
CONST BITMAPFONT_VALIGN_BOTTOM~%% = 2~%%

' Error / status codes (0 = success)
CONST BITMAPFONT_OK& = 0&
CONST BITMAPFONT_ERR_INVALID_ARG& = 1&
CONST BITMAPFONT_ERR_FILE_NOT_FOUND& = 2&
CONST BITMAPFONT_ERR_FILE_EXISTS& = 3&
CONST BITMAPFONT_ERR_IO& = 4&
CONST BITMAPFONT_ERR_UNSUPPORTED_FMT& = 5&
CONST BITMAPFONT_ERR_BAD_DIMENSIONS& = 6&
CONST BITMAPFONT_ERR_GLYPH_OOB& = 7&
CONST BITMAPFONT_ERR_IMAGE_ALLOC& = 8&
CONST BITMAPFONT_ERR_LOADFONT_FAILED& = 9&
CONST BITMAPFONT_ERR_WIDTH_NOT_8& = 10&
CONST BITMAPFONT_ERR_HEIGHT_RANGE& = 11&
CONST BITMAPFONT_ERR_LOSSY_FORMAT& = 12&
CONST BITMAPFONT_ERR_EXT_MISMATCH& = 13&

' Defaults & format bounds
CONST BITMAPFONT_ATLAS_COLS_DEFAULT& = 16&
CONST BITMAPFONT_DEFAULT_THRESHOLD~%% = 128~%%
CONST BITMAPFONT_PROBE_SIZE_MIN& = 3&
CONST BITMAPFONT_PROBE_SIZE_MAX& = 128&
CONST BITMAPFONT_SCALABLE_SIZE_MIN& = 8&
CONST BITMAPFONT_SCALABLE_SIZE_MAX& = 120&
CONST BITMAPFONT_PSF1_WIDTH& = 8&
CONST BITMAPFONT_PSF1_HEIGHT_MIN& = 1&
CONST BITMAPFONT_PSF1_HEIGHT_MAX& = 255&

' Import options for bitmap atlas images
TYPE BitmapFont_AtlasOptions
    gridCols AS LONG ' 0 = auto-detect (32x8 preferred when glyphW = 8)
    gridRows AS LONG ' 0 = auto-detect
    cellOffsetX AS LONG ' Top-left pixel offset of cell (0, 0)
    cellOffsetY AS LONG
    cellPadX AS LONG ' Horizontal gap between cells
    cellPadY AS LONG ' Vertical gap between cells
    firstGlyph AS LONG ' Starting cell index (0-based)
    bgMode AS _UNSIGNED _BYTE ' BITMAPFONT_BG_*
    bgColor AS _UNSIGNED LONG ' Used when bgMode = BITMAPFONT_BG_CUSTOM
    threshold AS _UNSIGNED _BYTE ' Cutoff 1..255 (default 128)
    invertPolarity AS _BYTE ' _TRUE to invert fg/bg during extraction
    scaler AS _UNSIGNED _BYTE ' BITMAPFONT_SCALER_* (load-time _LOADIMAGE pixel scaler; offsets/pads are unscaled px in ImportAtlas)
END TYPE

' Import options for QB64-PE _LOADFONT sources
TYPE BitmapFont_LoadFontOptions
    requestedHeight AS LONG ' 0 = auto-probe (bitmap) or 16 (scalable)
    fontIndex AS LONG ' Collection index (e.g., TTC/OTC); 0 for single font
    threshold AS _UNSIGNED _BYTE ' Cutoff 1..255 (default 128)
    clipToAscender AS _BYTE ' _FALSE uses _UFONTHEIGHT if larger than _FONTHEIGHT
END TYPE

' Source metadata populated by importers
TYPE BitmapFont_ImportMeta
    sourceFormat AS _UNSIGNED _BYTE ' BITMAPFONT_SRC_*
    sourcePath AS STRING
    originalWidth AS LONG
    originalHeight AS LONG
    originalCellCount AS LONG
    detectedCols AS LONG
    detectedRows AS LONG
    detectedBgColor AS _UNSIGNED LONG
    wasPadded AS _BYTE
    wasTruncated AS _BYTE
    isPSF1Mode0 AS _BYTE ' _TRUE when loaded PSF is v1, mode 0 (256 glyphs, no Unicode table)
END TYPE

' Caller-owned bitmap font instance (always 256 glyphs; free with BitmapFont_Free)
TYPE BitmapFont
    isValid AS _BYTE
    pixelFormat AS _UNSIGNED _BYTE ' BITMAPFONT_FORMAT_MONO1
    glyphW AS LONG ' Glyph width in pixels (>= 1)
    glyphH AS LONG ' Glyph height in pixels (>= 1)
    rowBytes AS LONG ' (glyphW + 7) \ 8
    glyphBytes AS LONG ' rowBytes * glyphH
    glyphData AS STRING ' 256 * glyphBytes packed MSB-first buffer
    atlasCols AS LONG ' Atlas columns (divisor of 256; default 16)
    atlasRows AS LONG ' 256 \ atlasCols
    atlasFgColor AS _UNSIGNED LONG ' Default &HFFFFFFFF~&
    atlasBgColor AS _UNSIGNED LONG ' Default &H00000000~&
    swAtlas AS LONG ' Lazy software 32-bpp image handle (< -1 when valid)
    swDirty AS _BYTE ' _TRUE when full swAtlas rebuild is needed
    lastError AS LONG ' Last BITMAPFONT_ERR_* code
    meta AS BitmapFont_ImportMeta
END TYPE

''' @brief Initializes a blank 256-glyph bitmap font with the specified glyph dimensions.
''' @param fontData Font instance to initialize. Any existing atlas image is freed first.
''' @param glyphW Glyph width in pixels (must be >= 1).
''' @param glyphH Glyph height in pixels (must be >= 1).
''' @return _TRUE on success, otherwise _FALSE (check fontData.lastError).
DECLARE FUNCTION BitmapFont_Create (fontData AS BitmapFont, glyphW AS LONG, glyphH AS LONG) AS _BYTE

''' @brief Deep-copies canonical glyph data and metadata from srcFont into dstFont without sharing atlas handles.
''' @param srcFont Source font instance.
''' @param dstFont Destination font instance. Any existing atlas image in dstFont is freed. Safe when aliasing srcFont.
DECLARE SUB BitmapFont_Clone (srcFont AS BitmapFont, dstFont AS BitmapFont)

''' @brief Releases any allocated software atlas image and resets the font instance to an invalid empty state.
''' @param fontData Font instance to release. Safe to call repeatedly.
DECLARE SUB BitmapFont_Free (fontData AS BitmapFont)

''' @brief Loads a raw 256-glyph 8-pixel-wide VGA ROM font dump from disk.
''' @param fontData Font instance to populate.
''' @param fileName Path to the raw font file.
''' @return _TRUE on success, otherwise _FALSE (check fontData.lastError).
DECLARE FUNCTION BitmapFont_LoadRaw (fontData AS BitmapFont, fileName AS STRING) AS _BYTE

''' @brief Decodes a raw 256-glyph 8-pixel-wide VGA ROM font dump from an in-memory buffer.
''' @param fontData Font instance to populate.
''' @param buffer Raw font bytes (nonzero multiple of 256, height 1..255). Plain-text Unicode map files are rejected.
''' @return _TRUE on success, otherwise _FALSE (check fontData.lastError).
DECLARE FUNCTION BitmapFont_LoadRawMemory (fontData AS BitmapFont, buffer AS STRING) AS _BYTE

''' @brief Encodes a conforming 256-glyph font (width 8, height 1..255) to PSF1 binary format (mode 0, no Unicode table).
''' @param fontData Source font instance.
''' @param outBuffer Receives the encoded PSF1 bytes on success, or an empty string on failure.
''' @return _TRUE on success, otherwise _FALSE (check fontData.lastError).
DECLARE FUNCTION BitmapFont_EncodePSF1 (fontData AS BitmapFont, outBuffer AS STRING) AS _BYTE

''' @brief Saves a conforming 256-glyph font (width 8, height 1..255) to disk as a PSF1 file (mode 0, no Unicode table).
''' @param fontData Source font instance.
''' @param fileName Destination PSF1 file path.
''' @param overwrite _TRUE to overwrite an existing file, _FALSE to fail with BITMAPFONT_ERR_FILE_EXISTS.
''' @return _TRUE on success, otherwise _FALSE (check fontData.lastError).
DECLARE FUNCTION BitmapFont_SavePSF1 (fontData AS BitmapFont, fileName AS STRING, overwrite AS _BYTE) AS _BYTE

''' @brief Encodes any valid 256-glyph font to BDF 2.1 text using CP437-to-Unicode glyph encodings via _MAPUNICODE.
''' @param fontData Source font instance (any glyphW >= 1, glyphH >= 1).
''' @param fontName Optional XLFD family name (sanitized; defaults to "VGAFontEditor" when empty).
''' @param outBuffer Receives the LF-delimited BDF 2.1 text on success, or an empty string on failure.
''' @return _TRUE on success, otherwise _FALSE (check fontData.lastError).
DECLARE FUNCTION BitmapFont_EncodeBDF (fontData AS BitmapFont, fontName AS STRING, outBuffer AS STRING) AS _BYTE

''' @brief Saves any valid 256-glyph font to disk in BDF 2.1 format using CP437-to-Unicode glyph encodings.
''' @param fontData Source font instance (any glyphW >= 1, glyphH >= 1).
''' @param fileName Destination .bdf file path.
''' @param fontName Optional XLFD family name (defaults to file base name or "VGAFontEditor").
''' @param overwrite _TRUE to overwrite an existing file, _FALSE to fail with BITMAPFONT_ERR_FILE_EXISTS.
''' @return _TRUE on success, otherwise _FALSE (check fontData.lastError).
DECLARE FUNCTION BitmapFont_SaveBDF (fontData AS BitmapFont, fileName AS STRING, fontName AS STRING, overwrite AS _BYTE) AS _BYTE

''' @brief Returns the _LOADIMAGE requirements string for a BITMAPFONT_SCALER_* constant (empty string for NONE).
''' @param scaler Scaler constant (BITMAPFONT_SCALER_*).
''' @return Uppercase QB64-PE scaler name, or empty string for NONE.
DECLARE FUNCTION BitmapFont_GetScalerName (scaler AS _UNSIGNED _BYTE) AS STRING

''' @brief Returns the integer scale factor (1..4) for a BITMAPFONT_SCALER_* constant.
''' @param scaler Scaler constant (BITMAPFONT_SCALER_*).
''' @return Integer scale factor (1 for NONE, 2 for SXBR2/MMPX2/HQ2X*, 3 for SXBR3/HQ3X*, 4 for SXBR4).
DECLARE FUNCTION BitmapFont_GetScalerFactor (scaler AS _UNSIGNED _BYTE) AS LONG

''' @brief Creates a resized copy of all 256 glyphs by cropping or padding the canvas according to alignment.
''' @param srcFont Source font instance.
''' @param dstFont Destination font instance. Safe when aliasing srcFont.
''' @param newW Target glyph width in pixels (must be >= 1).
''' @param newH Target glyph height in pixels (must be >= 1).
''' @param alignX Horizontal alignment (BITMAPFONT_ALIGN_LEFT, _CENTER, or _RIGHT).
''' @param alignY Vertical alignment (BITMAPFONT_VALIGN_TOP, _CENTER, or _BOTTOM).
''' @return _TRUE on success, otherwise _FALSE (check dstFont.lastError).
DECLARE FUNCTION BitmapFont_ResizeCanvas (srcFont AS BitmapFont, dstFont AS BitmapFont, newW AS LONG, newH AS LONG, alignX AS _UNSIGNED _BYTE, alignY AS _UNSIGNED _BYTE) AS _BYTE

''' @brief Creates a resampled copy of all 256 glyphs using exact box-area coverage filtering.
''' @param srcFont Source font instance.
''' @param dstFont Destination font instance. Safe when aliasing srcFont.
''' @param newW Target glyph width in pixels (must be >= 1).
''' @param newH Target glyph height in pixels (must be >= 1).
''' @param threshold Coverage cutoff 1..255 (0 uses BITMAPFONT_DEFAULT_THRESHOLD).
''' @return _TRUE on success, otherwise _FALSE (check dstFont.lastError).
DECLARE FUNCTION BitmapFont_Resample (srcFont AS BitmapFont, dstFont AS BitmapFont, newW AS LONG, newH AS LONG, threshold AS _UNSIGNED _BYTE) AS _BYTE

''' @brief Returns the glyph width in pixels of the font, or 0 if invalid.
''' @param fontData Font instance.
''' @return Glyph width in pixels.
DECLARE FUNCTION BitmapFont_GetWidth (fontData AS BitmapFont) AS LONG

''' @brief Returns the glyph height in pixels of the font, or 0 if invalid.
''' @param fontData Font instance.
''' @return Glyph height in pixels.
DECLARE FUNCTION BitmapFont_GetHeight (fontData AS BitmapFont) AS LONG

''' @brief Returns the native pixel width of a string rendered with the font.
''' @param fontData Font instance.
''' @param text String to measure.
''' @return Width in pixels, or 0 if fontData is invalid.
DECLARE FUNCTION BitmapFont_GetStringWidth (fontData AS BitmapFont, text AS STRING) AS LONG

''' @brief Returns the scaled pixel width of a string rendered with the font.
''' @param fontData Font instance.
''' @param text String to measure.
''' @param scale Uniform scaling factor (must be > 0).
''' @return Rounded-up/integer pixel width, or 0 if invalid or scale <= 0.
DECLARE FUNCTION BitmapFont_GetStringWidthScaled (fontData AS BitmapFont, text AS STRING, scale AS SINGLE) AS LONG

''' @brief Returns the last BITMAPFONT_ERR_* status code recorded on the font instance.
''' @param fontData Font instance.
''' @return Last error code (BITMAPFONT_OK when no error occurred).
DECLARE FUNCTION BitmapFont_GetLastError (fontData AS BitmapFont) AS LONG

''' @brief Returns a human-readable message for a BITMAPFONT_ERR_* code.
''' @param errorCode Error code value.
''' @return Descriptive message string.
DECLARE FUNCTION BitmapFont_GetErrorText (errorCode AS LONG) AS STRING

''' @brief Reads a single pixel from a glyph in canonical MSB-first monochrome storage.
''' @param fontData Font instance.
''' @param glyphIdx Glyph index (0 to 255).
''' @param x Pixel column (0 to glyphW - 1).
''' @param y Pixel row (0 to glyphH - 1).
''' @return _TRUE if set, _FALSE if clear or out of bounds.
DECLARE FUNCTION BitmapFont_GetGlyphPixel (fontData AS BitmapFont, glyphIdx AS LONG, x AS LONG, y AS LONG) AS _BYTE

''' @brief Sets or clears a single pixel in a glyph and marks the atlas cell dirty when changed.
''' @param fontData Font instance to modify.
''' @param glyphIdx Glyph index (0 to 255).
''' @param x Pixel column (0 to glyphW - 1).
''' @param y Pixel row (0 to glyphH - 1).
''' @param isSet _TRUE to set the pixel, _FALSE to clear it.
DECLARE SUB BitmapFont_SetGlyphPixel (fontData AS BitmapFont, glyphIdx AS LONG, x AS LONG, y AS LONG, isSet AS _BYTE)

''' @brief Returns the packed MSB-first bitmap string for a single glyph.
''' @param fontData Font instance.
''' @param glyphIdx Glyph index (0 to 255).
''' @return Packed glyph bytes of length fontData.glyphBytes, or empty string if invalid/out of bounds.
DECLARE FUNCTION BitmapFont_GetGlyphBitmap (fontData AS BitmapFont, glyphIdx AS LONG) AS STRING

''' @brief Replaces the packed MSB-first bitmap data for a single glyph.
''' @param fontData Font instance to modify.
''' @param glyphIdx Glyph index (0 to 255).
''' @param glyphBitmap Packed bytes of exact length fontData.glyphBytes.
DECLARE SUB BitmapFont_SetGlyphBitmap (fontData AS BitmapFont, glyphIdx AS LONG, glyphBitmap AS STRING)

''' @brief Clears all pixels in the specified glyph to 0.
''' @param fontData Font instance to modify.
''' @param glyphIdx Glyph index (0 to 255).
DECLARE SUB BitmapFont_ClearGlyph (fontData AS BitmapFont, glyphIdx AS LONG)

''' @brief Sets all valid pixels in the specified glyph to 1 (leaving unused trailing bits cleared).
''' @param fontData Font instance to modify.
''' @param glyphIdx Glyph index (0 to 255).
DECLARE SUB BitmapFont_FillGlyph (fontData AS BitmapFont, glyphIdx AS LONG)

''' @brief Inverts all valid pixels in the specified glyph (leaving unused trailing bits cleared).
''' @param fontData Font instance to modify.
''' @param glyphIdx Glyph index (0 to 255).
DECLARE SUB BitmapFont_InvertGlyph (fontData AS BitmapFont, glyphIdx AS LONG)

''' @brief Mirrors the specified glyph horizontally.
''' @param fontData Font instance to modify.
''' @param glyphIdx Glyph index (0 to 255).
DECLARE SUB BitmapFont_FlipGlyphH (fontData AS BitmapFont, glyphIdx AS LONG)

''' @brief Mirrors the specified glyph vertically.
''' @param fontData Font instance to modify.
''' @param glyphIdx Glyph index (0 to 255).
DECLARE SUB BitmapFont_FlipGlyphV (fontData AS BitmapFont, glyphIdx AS LONG)

''' @brief Shifts all pixels in the specified glyph by (deltaX, deltaY).
''' @param fontData Font instance to modify.
''' @param glyphIdx Glyph index (0 to 255).
''' @param deltaX Horizontal shift in pixels (positive moves right).
''' @param deltaY Vertical shift in pixels (positive moves down).
''' @param wrapAround _TRUE to wrap shifted pixels modulo glyph dimensions, _FALSE to clip.
DECLARE SUB BitmapFont_ShiftGlyph (fontData AS BitmapFont, glyphIdx AS LONG, deltaX AS LONG, deltaY AS LONG, wrapAround AS _BYTE)

''' @brief Sets or clears an entire horizontal row in the specified glyph.
''' @param fontData Font instance to modify.
''' @param glyphIdx Glyph index (0 to 255).
''' @param rowY Row index (0 to glyphH - 1).
''' @param isSet _TRUE to fill the row, _FALSE to clear it.
DECLARE SUB BitmapFont_DrawGlyphLineH (fontData AS BitmapFont, glyphIdx AS LONG, rowY AS LONG, isSet AS _BYTE)

''' @brief Sets or clears an entire vertical column in the specified glyph.
''' @param fontData Font instance to modify.
''' @param glyphIdx Glyph index (0 to 255).
''' @param colX Column index (0 to glyphW - 1).
''' @param isSet _TRUE to fill the column, _FALSE to clear it.
DECLARE SUB BitmapFont_DrawGlyphLineV (fontData AS BitmapFont, glyphIdx AS LONG, colX AS LONG, isSet AS _BYTE)

''' @brief Copies the matching QB64-PE built-in CP437 glyph (8, 14, or 16) centered into the specified glyph.
''' @param fontData Font instance to modify.
''' @param glyphIdx Glyph index (0 to 255).
DECLARE SUB BitmapFont_SetGlyphBuiltin (fontData AS BitmapFont, glyphIdx AS LONG)

' Font probing & importing
''' @brief Probes the supported pixel height range for a _LOADFONT-compatible font file.
''' @param fileName Path to the font file.
''' @param fontIndex Collection index (0 for single fonts).
''' @param outMinSize Receives the minimum supported pixel height.
''' @param outMaxSize Receives the maximum supported pixel height.
''' @return _TRUE if a valid size range was found, otherwise _FALSE.
''' @note Scalable formats (.ttf, .ttc, .otf, .otc, .pfa, .pfb, .cid, .pfr, .t42, .woff) return BITMAPFONT_SCALABLE_SIZE_MIN..MAX without probing.
DECLARE FUNCTION BitmapFont_ProbeFontSizes (fileName AS STRING, fontIndex AS LONG, outMinSize AS LONG, outMaxSize AS LONG) AS _BYTE

''' @brief Probes both pixel height range (face 0) and maximum 0-based collection face index for a _LOADFONT font.
''' @param fileName Path to the font file.
''' @param outMinSize Receives the minimum supported pixel height for face 0.
''' @param outMaxSize Receives the maximum supported pixel height for face 0.
''' @param outMaxIndex Receives the highest valid 0-based font index (0 for single-face fonts).
''' @return _TRUE if face 0 loaded successfully, otherwise _FALSE.
DECLARE FUNCTION BitmapFont_ProbeFont (fileName AS STRING, outMinSize AS LONG, outMaxSize AS LONG, outMaxIndex AS LONG) AS _BYTE

''' @brief Loads a font from disk by auto-dispatching between _LOADFONT, bitmap atlas image, and raw VGA ROM dump.
''' @param fontData Font instance to populate.
''' @param fileName Path to the font file.
''' @param requestedHeight Desired pixel height for _LOADFONT sources (0 = auto-probe or default 16).
''' @return _TRUE on success, otherwise _FALSE (check fontData.lastError).
DECLARE FUNCTION BitmapFont_Load (fontData AS BitmapFont, fileName AS STRING, requestedHeight AS LONG) AS _BYTE

''' @brief Imports 256 glyphs (codepoints 0..255) through QB64-PE's _LOADFONT loader.
''' @param fontData Font instance to populate.
''' @param fileName Path to the font file.
''' @param options Import options (requestedHeight, fontIndex, threshold, clipToAscender).
''' @return _TRUE on success, otherwise _FALSE (check fontData.lastError).
DECLARE FUNCTION BitmapFont_ImportLoadFont (fontData AS BitmapFont, fileName AS STRING, options AS BitmapFont_LoadFontOptions) AS _BYTE

''' @brief Loads a bitmap font atlas image file from disk and extracts up to 256 monochrome glyphs.
''' @param fontData Font instance to populate.
''' @param fileName Path to the atlas image file.
''' @param options Grid, offset, padding, background detection, threshold, and polarity options.
''' @return _TRUE on success, otherwise _FALSE (check fontData.lastError).
DECLARE FUNCTION BitmapFont_ImportAtlas (fontData AS BitmapFont, fileName AS STRING, options AS BitmapFont_AtlasOptions) AS _BYTE

''' @brief Extracts up to 256 monochrome glyphs from an existing QB64-PE image handle without freeing it.
''' @param fontData Font instance to populate.
''' @param imgHandle Source image handle (never freed or modified by this function).
''' @param options Grid, offset, padding, background detection, threshold, and polarity options.
''' @return _TRUE on success, otherwise _FALSE (check fontData.lastError).
DECLARE FUNCTION BitmapFont_ImportAtlasImage (fontData AS BitmapFont, imgHandle AS LONG, options AS BitmapFont_AtlasOptions) AS _BYTE

' Lossless image atlas export
''' @brief Exports all 256 glyphs as a lossless bitmap atlas image using _SAVEIMAGE.
''' @param fontData Source font instance.
''' @param fileName Destination image path (extension must match imageFormat when provided).
''' @param imageFormat Format name: PNG (default when empty), BMP, GIF, QOI, TGA, or WEBP.
''' @param cols Number of columns per row (must divide 256 evenly: 1, 2, 4, 8, 16, 32, 64, 128, or 256).
''' @param fgColor Foreground ARGB color.
''' @param bgColor Background ARGB color.
''' @param scale Integer pixel scale factor (>= 1).
''' @param overwrite _TRUE to overwrite an existing file, _FALSE to fail with BITMAPFONT_ERR_FILE_EXISTS.
''' @return _TRUE on success, otherwise _FALSE (check fontData.lastError).
DECLARE FUNCTION BitmapFont_SaveAtlasImage (fontData AS BitmapFont, fileName AS STRING, imageFormat AS STRING, cols AS LONG, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG, scale AS LONG, overwrite AS _BYTE) AS _BYTE

' Software atlas lifecycle
''' @brief Sets the column layout used for the lazy software atlas (must divide 256 evenly).
''' @param fontData Font instance to configure.
''' @param cols Number of columns per row (1, 2, 4, 8, 16, 32, 64, 128, or 256).
DECLARE SUB BitmapFont_SetAtlasLayout (fontData AS BitmapFont, cols AS LONG)

''' @brief Sets foreground and background ARGB colors used when building the lazy software atlas.
''' @param fontData Font instance to configure.
''' @param fgColor Foreground ARGB color.
''' @param bgColor Background ARGB color.
DECLARE SUB BitmapFont_SetAtlasColors (fontData AS BitmapFont, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG)

''' @brief Allocates or updates the lazy 32-bpp software atlas image so it matches canonical glyphData.
''' @param fontData Font instance.
''' @return _TRUE if the software atlas is valid and up to date, otherwise _FALSE (check fontData.lastError).
DECLARE FUNCTION BitmapFont_EnsureSoftwareAtlas (fontData AS BitmapFont) AS _BYTE

''' @brief Returns a borrowed handle to the font's 32-bpp software atlas image (ensuring it is built).
''' @param fontData Font instance.
''' @return Borrowed image handle (< -1) on success, or 0 on failure. Do not pass this handle to _FREEIMAGE.
DECLARE FUNCTION BitmapFont_GetSoftwareAtlas (fontData AS BitmapFont) AS LONG

''' @brief Releases the font's software atlas image while keeping canonical glyphData intact.
''' @param fontData Font instance.
DECLARE SUB BitmapFont_ReleaseSoftwareAtlas (fontData AS BitmapFont)

' Software rendering & scaling
''' @brief Renders a single glyph at native 1:1 dimensions onto destImg.
''' @param fontData Font instance.
''' @param glyphIdx Glyph index (0 to 255).
''' @param x Left destination pixel coordinate.
''' @param y Top destination pixel coordinate.
''' @param destImg Destination image handle (0 for main screen, or < -1 for offscreen image).
''' @param fgColor Foreground ARGB color.
''' @param bgColor Background ARGB color (alpha 0 leaves background transparent).
DECLARE SUB BitmapFont_DrawGlyph (fontData AS BitmapFont, glyphIdx AS LONG, x AS LONG, y AS LONG, destImg AS LONG, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG)

''' @brief Renders a single glyph uniformly scaled by scale onto destImg.
''' @param fontData Font instance.
''' @param glyphIdx Glyph index (0 to 255).
''' @param x Left destination pixel coordinate.
''' @param y Top destination pixel coordinate.
''' @param scale Uniform scaling factor (> 0).
''' @param destImg Destination image handle (0 or < -1).
''' @param fgColor Foreground ARGB color.
''' @param bgColor Background ARGB color.
''' @param smooth _TRUE to apply bilinear filtering (_SMOOTH), _FALSE for crisp nearest-neighbor.
DECLARE SUB BitmapFont_DrawGlyphScaled (fontData AS BitmapFont, glyphIdx AS LONG, x AS LONG, y AS LONG, scale AS SINGLE, destImg AS LONG, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG, smooth AS _BYTE)

''' @brief Renders a single glyph scaled proportionally to match targetH pixels tall onto destImg.
''' @param fontData Font instance.
''' @param glyphIdx Glyph index (0 to 255).
''' @param x Left destination pixel coordinate.
''' @param y Top destination pixel coordinate.
''' @param targetH Desired glyph height in pixels (> 0).
''' @param destImg Destination image handle (0 or < -1).
''' @param fgColor Foreground ARGB color.
''' @param bgColor Background ARGB color.
''' @param smooth _TRUE to apply bilinear filtering (_SMOOTH), _FALSE for crisp nearest-neighbor.
DECLARE SUB BitmapFont_DrawGlyphAtHeight (fontData AS BitmapFont, glyphIdx AS LONG, x AS LONG, y AS LONG, targetH AS LONG, destImg AS LONG, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG, smooth AS _BYTE)

''' @brief Renders a single glyph into an explicit floating-point destination rectangle (supports non-uniform scaling).
''' @param fontData Font instance.
''' @param glyphIdx Glyph index (0 to 255).
''' @param x Left destination coordinate.
''' @param y Top destination coordinate.
''' @param destW Destination width in pixels (> 0).
''' @param destH Destination height in pixels (> 0).
''' @param destImg Destination image handle (0 or < -1).
''' @param fgColor Foreground ARGB color.
''' @param bgColor Background ARGB color.
''' @param smooth _TRUE to apply bilinear filtering (_SMOOTH), _FALSE for crisp nearest-neighbor.
DECLARE SUB BitmapFont_DrawGlyphEx (fontData AS BitmapFont, glyphIdx AS LONG, x AS SINGLE, y AS SINGLE, destW AS SINGLE, destH AS SINGLE, destImg AS LONG, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG, smooth AS _BYTE)

''' @brief Renders a string at native 1:1 dimensions onto destImg.
''' @param fontData Font instance.
''' @param text String to render (byte codes 0..255).
''' @param x Left destination pixel coordinate.
''' @param y Top destination pixel coordinate.
''' @param destImg Destination image handle (0 or < -1).
''' @param fgColor Foreground ARGB color.
''' @param bgColor Background ARGB color.
DECLARE SUB BitmapFont_DrawString (fontData AS BitmapFont, text AS STRING, x AS LONG, y AS LONG, destImg AS LONG, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG)

''' @brief Renders a string uniformly scaled by scale with optional pixel spacing onto destImg.
''' @param fontData Font instance.
''' @param text String to render.
''' @param x Left destination pixel coordinate.
''' @param y Top destination pixel coordinate.
''' @param scale Uniform scaling factor (> 0).
''' @param letterGap Extra horizontal pixels between glyphs (can be 0).
''' @param destImg Destination image handle (0 or < -1).
''' @param fgColor Foreground ARGB color.
''' @param bgColor Background ARGB color.
''' @param smooth _TRUE to apply bilinear filtering (_SMOOTH), _FALSE for crisp nearest-neighbor.
DECLARE SUB BitmapFont_DrawStringScaled (fontData AS BitmapFont, text AS STRING, x AS LONG, y AS LONG, scale AS SINGLE, letterGap AS LONG, destImg AS LONG, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG, smooth AS _BYTE)

''' @brief Renders a string scaled proportionally to targetH pixels tall onto destImg.
''' @param fontData Font instance.
''' @param text String to render.
''' @param x Left destination pixel coordinate.
''' @param y Top destination pixel coordinate.
''' @param targetH Desired glyph height in pixels (> 0).
''' @param letterGap Extra horizontal pixels between glyphs (can be 0).
''' @param destImg Destination image handle (0 or < -1).
''' @param fgColor Foreground ARGB color.
''' @param bgColor Background ARGB color.
''' @param smooth _TRUE to apply bilinear filtering (_SMOOTH), _FALSE for crisp nearest-neighbor.
DECLARE SUB BitmapFont_DrawStringAtHeight (fontData AS BitmapFont, text AS STRING, x AS LONG, y AS LONG, targetH AS LONG, letterGap AS LONG, destImg AS LONG, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG, smooth AS _BYTE)

''' @brief Renders a string with explicit per-glyph width/height and edge-aligned fractional spacing onto destImg.
''' @param fontData Font instance.
''' @param text String to render.
''' @param x Left destination coordinate.
''' @param y Top destination coordinate.
''' @param destW Destination glyph width in pixels (> 0).
''' @param destH Destination glyph height in pixels (> 0).
''' @param letterGap Extra horizontal space between glyphs in pixels.
''' @param destImg Destination image handle (0 or < -1).
''' @param fgColor Foreground ARGB color.
''' @param bgColor Background ARGB color.
''' @param smooth _TRUE to apply bilinear filtering (_SMOOTH), _FALSE for crisp nearest-neighbor.
DECLARE SUB BitmapFont_DrawStringEx (fontData AS BitmapFont, text AS STRING, x AS SINGLE, y AS SINGLE, destW AS SINGLE, destH AS SINGLE, letterGap AS SINGLE, destImg AS LONG, fgColor AS _UNSIGNED LONG, bgColor AS _UNSIGNED LONG, smooth AS _BYTE)
