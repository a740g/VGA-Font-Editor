'-----------------------------------------------------------------------------------------------------------------------
' ANSI Escape Sequence Emulator
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

''' @brief Initializes emulator global variables and color lookup tables.
''' @note Exits early when already initialized; call ANSIPrint_Reset to force reinitialization.
DECLARE SUB ANSIPrint_Initialize ()

''' @brief Resets the ANSI emulator to a clean initialized state.
DECLARE SUB ANSIPrint_Reset ()

''' @brief Processes a single byte according to the current ANSI parser state.
''' @param character Byte to process (0 to 255).
''' @return _TRUE to continue processing input, _FALSE when EOF (SUB) has been reached.
DECLARE FUNCTION ANSIPrint_PrintCharacter (character AS _UNSIGNED _BYTE) AS _BYTE

''' @brief Processes an ANSI string byte-by-byte until complete or EOF is encountered.
''' @param text ANSI string to render.
''' @return _TRUE if the full string was processed, _FALSE if EOF (SUB) stopped rendering early.
DECLARE FUNCTION ANSIPrint_PrintString (text AS STRING) AS _BYTE

''' @brief Resets the emulator, renders an ANSI string, and restores _CONTROLCHR and _PRINTMODE.
''' @param ansiText ANSI string to render.
DECLARE SUB ANSIPrint_Print (ansiText AS STRING)

''' @brief Sets the foreground or background color on the current text or graphics canvas.
''' @param colorValue Palette index when isLegacy is _TRUE, or 32-bit RGB color otherwise.
''' @param isBackground _TRUE to set the background color, _FALSE to set the foreground color.
''' @param isLegacy _TRUE to resolve colorValue through the 256-color ANSI palette table.
DECLARE SUB ANSIPrint_SetTextCanvasColor (colorValue AS _UNSIGNED LONG, isBackground AS _BYTE, isLegacy AS _BYTE)

''' @brief Returns the active canvas width in character columns.
''' @return Width in character cells.
DECLARE FUNCTION ANSIPrint_GetTextCanvasWidth () AS LONG

''' @brief Returns the active canvas height in character rows.
''' @return Height in character cells.
DECLARE FUNCTION ANSIPrint_GetTextCanvasHeight () AS LONG

''' @brief Clears a rectangular character cell region without moving the cursor or changing colors.
''' @param leftCol Left column (1-based).
''' @param topRow Top row (1-based).
''' @param rightCol Right column (1-based).
''' @param bottomRow Bottom row (1-based).
DECLARE SUB ANSIPrint_ClearTextCanvasArea (leftCol AS LONG, topRow AS LONG, rightCol AS LONG, bottomRow AS LONG)
