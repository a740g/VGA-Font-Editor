'-----------------------------------------------------------------------------------------------------------------------
' EditorUI - 32-bpp TUI workspace, modals, empty-state ANSI starfield, and dialogs for VGA Font Editor
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'BitmapFont.bi'
'$INCLUDE:'TUI.bi'

CONST EDITOR_APP_NAME = "VGA Font Editor"
CONST EDITOR_APP_VERSION = "5.12.0"

CONST EDITOR_SCREEN_W& = 1280&
CONST EDITOR_SCREEN_H& = 720&
CONST EDITOR_COLS& = 160&
CONST EDITOR_ROWS& = 45&

CONST EDITOR_UNDO_MAX& = 64&
CONST EDITOR_STAR_COUNT& = 512&

' Editor GUI glyph dimension bounds (BitmapFont itself allows any >= 1)
CONST EDITOR_GLYPH_W_MIN& = 3&
CONST EDITOR_GLYPH_W_MAX& = 32&
CONST EDITOR_GLYPH_H_MIN& = 4&
CONST EDITOR_GLYPH_H_MAX& = 64&

' Modal dialog identifiers
CONST EDITOR_MODAL_NONE%% = 0%%
CONST EDITOR_MODAL_NEW%% = 1%%
CONST EDITOR_MODAL_OPEN_ATLAS%% = 2%%
CONST EDITOR_MODAL_OPEN_FONT%% = 3%%
CONST EDITOR_MODAL_SAVE_PSF1%% = 4%%
CONST EDITOR_MODAL_SAVE_ATLAS%% = 5%%
CONST EDITOR_MODAL_BROWSER%% = 6%%
CONST EDITOR_MODAL_PREVIEW%% = 7%%
CONST EDITOR_MODAL_ABOUT%% = 8%%

' Direct-save target formats (EDITOR_SAVE_NONE redirects Save -> Save As...)
CONST EDITOR_SAVE_NONE%% = 0%%
CONST EDITOR_SAVE_PSF1%% = 1%%
CONST EDITOR_SAVE_BDF%% = 2%%
CONST EDITOR_SAVE_ATLAS%% = 3%%

' Menu indices
CONST EDITOR_MENU_COUNT& = 5&
CONST EDITOR_MENU_FILE& = 1&
CONST EDITOR_MENU_EDIT& = 2&
CONST EDITOR_MENU_VIEW& = 3&
CONST EDITOR_MENU_FONT& = 4&
CONST EDITOR_MENU_HELP& = 5&

' App action codes returned by UI routines
CONST EDITOR_ACT_NONE& = 0&
CONST EDITOR_ACT_OPEN& = 1&
CONST EDITOR_ACT_NEW& = 2&
CONST EDITOR_ACT_BROWSE& = 3&
CONST EDITOR_ACT_SAVE& = 4&
CONST EDITOR_ACT_SAVE_AS& = 5&
CONST EDITOR_ACT_QUIT& = 6&
CONST EDITOR_ACT_UNDO& = 7&
CONST EDITOR_ACT_REDO& = 8&
CONST EDITOR_ACT_CUT& = 9&
CONST EDITOR_ACT_COPY& = 10&
CONST EDITOR_ACT_PASTE& = 11&
CONST EDITOR_ACT_CLEAR& = 12&
CONST EDITOR_ACT_FILL& = 13&
CONST EDITOR_ACT_INVERT& = 14&
CONST EDITOR_ACT_FLIP_H& = 15&
CONST EDITOR_ACT_FLIP_V& = 16&
CONST EDITOR_ACT_SHIFT_L& = 17&
CONST EDITOR_ACT_SHIFT_R& = 18&
CONST EDITOR_ACT_SHIFT_U& = 19&
CONST EDITOR_ACT_SHIFT_D& = 20&
CONST EDITOR_ACT_LINE_H& = 21&
CONST EDITOR_ACT_LINE_V& = 22&
CONST EDITOR_ACT_BUILTIN_GLYPH& = 23&
CONST EDITOR_ACT_RESIZE_CANVAS& = 24&
CONST EDITOR_ACT_RESAMPLE& = 25&
CONST EDITOR_ACT_PREVIEW& = 26&
CONST EDITOR_ACT_ABOUT& = 27&

TYPE Editor_UndoEntry
    glyphW AS LONG
    glyphH AS LONG
    glyphData AS STRING
END TYPE

TYPE Editor_Star
    x AS SINGLE
    y AS SINGLE
    z AS SINGLE
    prevZ AS SINGLE
    speed AS SINGLE
    phase AS SINGLE
    baseR AS _UNSIGNED _BYTE
    baseG AS _UNSIGNED _BYTE
    baseB AS _UNSIGNED _BYTE
END TYPE

TYPE Editor_State
    activeFont AS BitmapFont
    previewFont AS BitmapFont
    srcAtlasImg AS LONG
    ansiLogoImg AS LONG
    fontPath AS STRING
    isDirty AS _BYTE
    selectedGlyph AS LONG
    cursorX AS LONG
    cursorY AS LONG
    glyphClipboard AS STRING
    glyphClipboardW AS LONG
    glyphClipboardH AS LONG
    isPaintingStroke AS _BYTE
    strokeButton AS LONG
    wrapShift AS _BYTE
    showGuides AS _BYTE
    showGridLines AS _BYTE
    previewScale AS LONG
    previewSmooth AS _BYTE
    sampleText AS STRING
    statusText AS STRING
    openMenu AS LONG
    menuSelIdx AS LONG
    modalId AS _BYTE
    undoCount AS LONG
    undoPos AS LONG
    ' New Font modal fields
    newW AS LONG
    newH AS LONG
    newFillBuiltin AS _BYTE
    ' Direct Save metadata
    saveFormat AS _UNSIGNED _BYTE ' EDITOR_SAVE_*
    saveAtlasFmt AS STRING ' Uppercase lossless image format (PNG/BMP/GIF/QOI/TGA/WEBP)
    saveAtlasCols AS LONG ' Columns per row used on open or last Save As
    saveAtlasScale AS LONG ' Atlas pixel scale factor
    saveAtlasTransparent AS _BYTE ' _TRUE when saving RGBA transparency
    ' Open Atlas modal fields
    impPath AS STRING
    impOpts AS BitmapFont_AtlasOptions
    impOrigHasAlpha AS _BYTE
    impNeedsReloadImg AS _BYTE
    impNeedsRefresh AS _BYTE
    impLastOk AS _BYTE
    ' Open Font modal fields
    lfOpts AS BitmapFont_LoadFontOptions
    lfMinSize AS LONG
    lfMaxSize AS LONG
    lfMaxIndex AS LONG
    lfNeedsRefresh AS _BYTE
    lfLastOk AS _BYTE
    ' Save PSF1 conversion modal fields
    psfConvMode AS _BYTE ' 0 = crop/pad, 1 = resample
    psfAlignX AS _UNSIGNED _BYTE
    psfTargetH AS LONG
    psfThreshold AS _UNSIGNED _BYTE
    psfPendingPath AS STRING
    psfNeedsRefresh AS _BYTE
    ' Save Atlas layout modal fields
    expPendingPath AS STRING
    expFmtIdx AS LONG ' 1=PNG, 2=BMP, 3=GIF, 4=QOI, 5=TGA, 6=WEBP
    expCols AS LONG
    expScale AS LONG
    expTransparent AS _BYTE
    ' Font Browser modal fields
    browserCount AS LONG
    browserSel AS LONG
    browserScroll AS LONG
    browserHScroll AS LONG
    browserScanned AS _BYTE
    ' Full-screen preview modal
    fullPreviewScale AS LONG
    fullPreviewSmooth AS _BYTE
    fullPreviewScrollX AS LONG
    fullPreviewScrollY AS LONG
END TYPE

''' @brief Renders the friend's embedded base64 ANSI art logo once onto a cached 32-bpp software image.
''' @return Image handle (< -1) with black background made transparent, or 0 on allocation failure.
DECLARE FUNCTION EditorUI_CreateAnsiLogo () AS LONG

''' @brief Initializes starfield particle positions and colors for the empty-state animation.
''' @param stars() 1-based star array of length EDITOR_STAR_COUNT.
DECLARE SUB EditorUI_InitStars (stars() AS Editor_Star)

''' @brief Updates and draws the animated starfield with the cached ANSI logo centered inside the workspace area.
''' @param edState Editor state holding ansiLogoImg.
''' @param stars() 1-based star array updated in place.
DECLARE SUB EditorUI_DrawEmptyState (edState AS Editor_State, stars() AS Editor_Star)

''' @brief Draws the top menu bar, optional popup menu, and handles menu actions.
''' @param edState Editor state.
''' @return Action code chosen from a menu item, or EDITOR_ACT_NONE.
DECLARE FUNCTION EditorUI_DrawMenuBar (edState AS Editor_State) AS LONG

''' @brief Draws the active 3-column editing workspace (glyph grid, zoomed editor, tools, info, previews).
''' @param edState Editor state (updated for mouse selection, cursor, toggles, text input).
''' @param outStrokeStart Receives _TRUE when a paint stroke began this frame (caller pushes undo entry).
''' @param outModified Receives _TRUE when glyph pixels were changed this frame.
''' @return Action code triggered by tool buttons, or EDITOR_ACT_NONE.
DECLARE FUNCTION EditorUI_DrawWorkspace (edState AS Editor_State, outStrokeStart AS _BYTE, outModified AS _BYTE) AS LONG

''' @brief Draws whichever modal dialog is currently active in edState.modalId.
''' @param edState Editor state.
''' @param browserFiles() Dynamic array of discovered font file paths for the Font Browser modal.
''' @param outConfirmCode Receives non-zero modal confirmation code when the user confirms a dialog.
DECLARE SUB EditorUI_DrawActiveModal (edState AS Editor_State, browserFiles() AS STRING, outConfirmCode AS _BYTE)

''' @brief Draws the bottom status bar with contextual status text and undo/redo summary.
''' @param edState Editor state.
DECLARE SUB EditorUI_DrawStatusBar (edState AS Editor_State)

''' @brief Helper drawing a 256-glyph scaled preview grid of a BitmapFont inside a pixel rectangle.
''' @param fontData Font to render.
''' @param px Left pixel X.
''' @param py Top pixel Y.
''' @param areaW Available width in pixels.
''' @param areaH Available height in pixels.
''' @param fgCol Foreground ARGB color.
''' @param bgCol Background ARGB color.
''' @param selectedIdx Highlighted glyph index (0..255), or -1 for none.
''' @param hoverIdx Hovered glyph index (0..255), or -1 for none.
''' @param outCellW Receives cell slot width in pixels (including 2px margin).
''' @param outCellH Receives cell slot height in pixels (including 2px margin).
''' @param outGridX Receives centered grid left pixel X.
''' @param outGridY Receives centered grid top pixel Y.
DECLARE SUB EditorUI_DrawGlyphSheet (fontData AS BitmapFont, px AS LONG, py AS LONG, areaW AS LONG, areaH AS LONG, fgCol AS _UNSIGNED LONG, bgCol AS _UNSIGNED LONG, selectedIdx AS LONG, hoverIdx AS LONG, outCellW AS LONG, outCellH AS LONG, outGridX AS LONG, outGridY AS LONG)

''' @brief Maps a lossless atlas format index (1..6) to its uppercase format string.
''' @param fmtIdx 1=PNG, 2=BMP, 3=GIF, 4=QOI, 5=TGA, 6=WEBP.
''' @return Uppercase format name string.
DECLARE FUNCTION EditorUI_GetAtlasFormatName (fmtIdx AS LONG) AS STRING
