'-----------------------------------------------------------------------------------------------------------------------
' PSF1 (PC Screen Font v1) VGA Font Library
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'Vector2i.bi'

' PSF1 file header magic bytes
CONST PSF1_MAGIC0~%% = &H36~%%
CONST PSF1_MAGIC1~%% = &H04~%%

' Fixed font glyph width in pixels
CONST PSF1_FONT_WIDTH& = 8&

' An in-memory PSF1 font representation
TYPE PSF1
    fontSize AS Vector2i ' font width and height in pixels
    bitmap AS STRING ' bitmap of all 256 glyphs in the font
END TYPE

''' @brief Draws a single character at the specified pixel coordinates using the active font.
''' @param codePoint Character code point (0 to 255).
''' @param x Left pixel coordinate.
''' @param y Top pixel coordinate.
DECLARE SUB PSF1_DrawCharacter (codePoint AS _UNSIGNED _BYTE, x AS LONG, y AS LONG)

''' @brief Draws a string at the specified pixel coordinates using the active font.
''' @param text String to render.
''' @param x Left pixel coordinate.
''' @param y Top pixel coordinate.
DECLARE SUB PSF1_DrawString (text AS STRING, x AS LONG, y AS LONG)

''' @brief Returns the active font glyph width in pixels.
''' @return Active font width in pixels.
DECLARE FUNCTION PSF1_GetFontWidth () AS _UNSIGNED _BYTE

''' @brief Returns the active font glyph height in pixels.
''' @return Active font height in pixels.
DECLARE FUNCTION PSF1_GetFontHeight () AS _UNSIGNED _BYTE

''' @brief Returns the rendered pixel width of a string in the active font.
''' @param text String to measure.
''' @return Rendered width in pixels.
DECLARE FUNCTION PSF1_GetDrawStringWidth (text AS STRING) AS LONG

''' @brief Replaces the active font with the provided PSF1 font.
''' @param fontData Font data to make active.
DECLARE SUB PSF1_SetCurrentFont (fontData AS PSF1)

''' @brief Loads a PSF1 font from an in-memory buffer.
''' @param buffer Raw PSF1 file contents.
''' @param fontData Receives the decoded PSF1 font.
''' @return _TRUE if loaded successfully, otherwise _FALSE.
''' @note Ignores the PSF1 mode byte. Sets the active font if none is currently loaded.
DECLARE FUNCTION PSF1_LoadFontFromMemory (buffer AS STRING, fontData AS PSF1) AS _BYTE

''' @brief Loads a PSF1 font from disk or URL.
''' @param fileName Path or URL of the PSF1 font file.
''' @param fontData Receives the decoded PSF1 font.
''' @return _TRUE if loaded successfully, otherwise _FALSE.
DECLARE FUNCTION PSF1_LoadFontFromFile (fileName AS STRING, fontData AS PSF1) AS _BYTE

''' @brief Changes the active font height and resets all glyphs to built-in defaults.
''' @param fontHeight New glyph height in pixels.
DECLARE SUB PSF1_SetFontHeight (fontHeight AS _UNSIGNED _BYTE)

''' @brief Returns the raw scanline bitmap of a single glyph in the active font.
''' @param codePoint Character code point (0 to 255).
''' @return Glyph bitmap string of length PSF1_GetFontHeight.
DECLARE FUNCTION PSF1_GetGlyphBitmap (codePoint AS _UNSIGNED _BYTE) AS STRING

''' @brief Returns the complete glyph bitmap buffer for the active font.
''' @return Bitmap string covering all 256 glyphs.
DECLARE FUNCTION PSF1_GetFont () AS STRING

''' @brief Replaces the raw scanline bitmap of a single glyph in the active font.
''' @param codePoint Character code point (0 to 255).
''' @param glyphBitmap Glyph bitmap string matching the active font height.
DECLARE SUB PSF1_SetGlyphBitmap (codePoint AS _UNSIGNED _BYTE, glyphBitmap AS STRING)

''' @brief Replaces the active font bitmap from raw 256-glyph data.
''' @param buffer Raw glyph bitmap buffer whose length is a nonzero multiple of 256.
''' @return _TRUE if applied successfully, otherwise _FALSE.
DECLARE FUNCTION PSF1_SetFont (buffer AS STRING) AS _BYTE

''' @brief Copies QB64-PE's matching built-in glyph bitmap into the active font.
''' @param codePoint Character code point (0 to 255).
DECLARE SUB PSF1_SetGlyphDefaultBitmap (codePoint AS _UNSIGNED _BYTE)

''' @brief Reads a single pixel bit from a glyph in the active font.
''' @param codePoint Character code point (0 to 255).
''' @param x Pixel column (0 to width - 1).
''' @param y Pixel row (0 to height - 1).
''' @return _TRUE if the pixel is set, otherwise _FALSE.
DECLARE FUNCTION PSF1_GetGlyphPixel (codePoint AS _UNSIGNED _BYTE, x AS LONG, y AS LONG) AS _BYTE

''' @brief Sets or clears a single pixel bit in a glyph of the active font.
''' @param codePoint Character code point (0 to 255).
''' @param x Pixel column (0 to width - 1).
''' @param y Pixel row (0 to height - 1).
''' @param isSet _TRUE to set the pixel, _FALSE to clear it.
DECLARE SUB PSF1_SetGlyphPixel (codePoint AS _UNSIGNED _BYTE, x AS LONG, y AS LONG, isSet AS _BYTE)

''' @brief Saves the active font to disk in PSF1 format.
''' @param fileName Destination file path. Existing files are overwritten.
''' @return _TRUE if saved successfully, otherwise _FALSE.
''' @note Writes mode byte 0. Caller is responsible for confirming overwrites.
DECLARE FUNCTION PSF1_SaveFont (fileName AS STRING) AS _BYTE
