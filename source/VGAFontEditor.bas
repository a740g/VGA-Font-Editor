'-----------------------------------------------------------------------------------------------------------------------
' VGA Font Editor
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

_DEFINE A-Z AS LONG
OPTION _EXPLICIT
OPTION BASE 1
'$STATIC

$VERSIONINFO:CompanyName='Samuel Gomes'
$VERSIONINFO:FileDescription='VGA Font Editor executable'
$VERSIONINFO:InternalName='VGAFontEditor'
$VERSIONINFO:LegalCopyright='Copyright (c) 2026 Samuel Gomes'
$VERSIONINFO:LegalTrademarks='All trademarks are property of their respective owners'
$VERSIONINFO:OriginalFilename='VGAFontEditor.exe'
$VERSIONINFO:ProductName='VGA Font Editor'
$VERSIONINFO:Web='https://github.com/a740g'
$VERSIONINFO:Comments='https://github.com/a740g'
$VERSIONINFO:FILEVERSION#=5,4,1,0
$VERSIONINFO:PRODUCTVERSION#=5,4,1,0
$EXEICON:'./VGAFontEditor.ico'

$RESIZE:SMOOTH

$COLOR:32

'$INCLUDE:'ANSIPrint.bm'
'$INCLUDE:'Asc.bm'
'$INCLUDE:'BitmapFont.bm'
'$INCLUDE:'Bounds2f.bm'
'$INCLUDE:'EditorUI.bm'
'$INCLUDE:'Input.bm'
'$INCLUDE:'Math.bm'
'$INCLUDE:'Pathname.bm'
'$INCLUDE:'String.bm'
'$INCLUDE:'Time.bm'
'$INCLUDE:'TUI.bm'
'$INCLUDE:'Vector2f.bm'

CONST __APP_FPS& = 60&
CONST __APP_BROWSER_EXTS = ".psf|.PSF|.psfu|.PSFU|.bdf|.BDF|.pcf|.PCF|.ttf|.TTF|.ttc|.TTC|.otf|.OTF|.otc|.OTC|.fnt|.FNT|.F16|.f16|.F14|.f14|.F08|.f08|.F07|.f07|.F06|.f06|.raw|.RAW|.png|.PNG|.bmp|.BMP|.gif|.GIF|.qoi|.QOI|.tga|.TGA|.webp|.WEBP"

DIM __Ed_State AS Editor_State
DIM __Ed_Undo(1 TO EDITOR_UNDO_MAX) AS Editor_UndoEntry
DIM __Ed_Stars(1 TO EDITOR_STAR_COUNT) AS Editor_Star
REDIM __Ed_BrowserFiles(1 TO 1) AS STRING

CHDIR _STARTDIR$
RANDOMIZE TIMER

SCREEN _NEWIMAGE(EDITOR_SCREEN_W, EDITOR_SCREEN_H, 32)
_ALLOWFULLSCREEN _SQUAREPIXELS , _SMOOTH
_CONTROLCHR OFF
_ACCEPTFILEDROP
_FONT 16

TUI_SetSurface 0, 16, 0, 0

__Ed_InitState
__Ed_HandleCommandLine
__Ed_UpdateWindowTitle

DIM AS _BYTE shouldQuit, strokeStart, frameModified, strokeModified, prevPainting, modalConfirm, pendingConfirm
DIM AS LONG actionCode, pendingAction, pendingDelay

DO
    TUI_Begin

    IF TUI_WindowShouldClose _ANDALSO pendingAction = EDITOR_ACT_NONE THEN
        pendingAction = EDITOR_ACT_QUIT
        pendingDelay = 1
    END IF

    ' Handle drag-and-drop file import (opens first dropped file)
    IF TUI_HasDroppedFiles THEN
        DIM droppedPath AS STRING: droppedPath = TUI_GetDroppedFile(1)
        IF LEN(droppedPath) > 0 _ANDALSO _FILEEXISTS(droppedPath) THEN
            __Ed_OpenPathInteractive droppedPath
        END IF
    END IF

    actionCode = EDITOR_ACT_NONE
    strokeStart = _FALSE
    frameModified = _FALSE
    modalConfirm = EDITOR_MODAL_NONE

    ' Background layer (either active workspace or animated ANSI starfield)
    IF __Ed_State.activeFont.isValid THEN
        actionCode = EditorUI_DrawWorkspace(__Ed_State, strokeStart, frameModified)
    ELSE
        actionCode = EditorUI_DrawEmptyState(__Ed_State, __Ed_Stars())
    END IF

    ' Track paint stroke transitions so each drag generates exactly 1 undo entry
    IF strokeStart THEN strokeModified = _FALSE
    IF frameModified THEN
        __Ed_State.isDirty = _TRUE
        strokeModified = _TRUE
    END IF
    IF prevPainting _ANDALSO NOT __Ed_State.isPaintingStroke _ANDALSO strokeModified THEN
        __Ed_PushUndoSnapshot
        strokeModified = _FALSE
        __Ed_UpdateWindowTitle
    END IF
    prevPainting = __Ed_State.isPaintingStroke

    ' Menu bar (drawn after workspace so popup overlays panels)
    DIM menuAct AS LONG: menuAct = EditorUI_DrawMenuBar(__Ed_State)
    IF menuAct <> EDITOR_ACT_NONE THEN actionCode = menuAct

    ' Modal dialog overlay
    EditorUI_DrawActiveModal __Ed_State, __Ed_BrowserFiles(), modalConfirm

    ' Status bar drawn last so modal and menu context help appear immediately
    EditorUI_DrawStatusBar __Ed_State

    TUI_End

    ' Defer blocking OS dialogs until a settled frame (closed menu, raised button) is displayed
    IF modalConfirm <> EDITOR_MODAL_NONE THEN
        IF modalConfirm = EDITOR_MODAL_EXPORT_ATLAS _ORELSE modalConfirm = EDITOR_MODAL_NEW _ORELSE modalConfirm = EDITOR_MODAL_IMPORT_ATLAS _ORELSE modalConfirm = EDITOR_MODAL_IMPORT_FONT THEN
            IF modalConfirm = EDITOR_MODAL_EXPORT_ATLAS THEN __Ed_State.modalId = EDITOR_MODAL_NONE
            pendingConfirm = modalConfirm
            pendingDelay = 1
        ELSE
            __Ed_HandleModalConfirm modalConfirm
        END IF
    END IF

    IF actionCode = EDITOR_ACT_NONE _ANDALSO pendingAction = EDITOR_ACT_NONE _ANDALSO pendingConfirm = EDITOR_MODAL_NONE THEN
        actionCode = __Ed_PollShortcuts
    END IF

    IF actionCode <> EDITOR_ACT_NONE THEN
        IF __Ed_IsBlockingAction(actionCode) THEN
            pendingAction = actionCode
            pendingDelay = 1
        ELSE
            __Ed_ExecuteAction actionCode, shouldQuit
        END IF
    END IF

    _DISPLAY

    IF pendingAction <> EDITOR_ACT_NONE _ORELSE pendingConfirm <> EDITOR_MODAL_NONE THEN
        IF pendingDelay > 0 THEN
            pendingDelay = pendingDelay - 1
        ELSE
            IF pendingAction <> EDITOR_ACT_NONE THEN
                DIM runAction AS LONG: runAction = pendingAction
                pendingAction = EDITOR_ACT_NONE
                __Ed_ExecuteAction runAction, shouldQuit
            ELSEIF pendingConfirm <> EDITOR_MODAL_NONE THEN
                DIM runConfirm AS _BYTE: runConfirm = pendingConfirm
                pendingConfirm = EDITOR_MODAL_NONE
                __Ed_HandleModalConfirm runConfirm
            END IF
        END IF
    END IF

    _LIMIT __APP_FPS
LOOP UNTIL shouldQuit

__Ed_Cleanup
SYSTEM

''' @brief Initializes editor state defaults, cached ANSI logo image, and starfield.
SUB __Ed_InitState ()
    SHARED __Ed_State AS Editor_State
    SHARED __Ed_Stars() AS Editor_Star

    __Ed_State.ansiLogoImg = EditorUI_CreateAnsiLogo
    EditorUI_InitStars __Ed_Stars()

    __Ed_State.selectedGlyph = ASC_UPPER_A
    __Ed_State.showGuides = _TRUE
    __Ed_State.showGridLines = _TRUE
    __Ed_State.wrapShift = _TRUE
    __Ed_State.previewScale = 1
    __Ed_State.fullPreviewScale = 2
    __Ed_State.sampleText = "The quick brown fox jumps 0123!"
    __Ed_State.newW = 8
    __Ed_State.newH = 16
    __Ed_State.newFillBuiltin = _TRUE
    __Ed_State.expFmtIdx = 1
    __Ed_State.expCols = 16
    __Ed_State.expScale = 1
    __Ed_State.expTransparent = _TRUE
    __Ed_State.psfThreshold = BITMAPFONT_DEFAULT_THRESHOLD
    __Ed_State.psfAlignX = BITMAPFONT_ALIGN_CENTER
    __Ed_State.lfOpts.threshold = BITMAPFONT_DEFAULT_THRESHOLD
    __Ed_State.impOpts.bgMode = BITMAPFONT_BG_AUTO
    __Ed_State.impOpts.threshold = BITMAPFONT_DEFAULT_THRESHOLD
END SUB

''' @brief Releases all allocated font and image handles on application exit.
SUB __Ed_Cleanup ()
    SHARED __Ed_State AS Editor_State

    BitmapFont_Free __Ed_State.activeFont
    BitmapFont_Free __Ed_State.previewFont
    IF __Ed_State.srcAtlasImg < _INVALID_IMAGE THEN _FREEIMAGE __Ed_State.srcAtlasImg
    IF __Ed_State.ansiLogoImg < _INVALID_IMAGE THEN _FREEIMAGE __Ed_State.ansiLogoImg
END SUB

''' @brief Handles command-line arguments (/? help flag or optional font path to open).
SUB __Ed_HandleCommandLine ()
    SHARED __Ed_State AS Editor_State

    IF COMMAND$(1) = "/?" _ORELSE COMMAND$(1) = "-?" THEN
        _MESSAGEBOX EDITOR_APP_NAME, EDITOR_APP_NAME + " v" + EDITOR_APP_VERSION + _CHR_CR + _
            "Syntax: VGAFontEditor [fontfile]" + _CHR_CR + _
            "    /?: Shows this message" + STRING$(2, _ASC_CR) + _
            "Copyright (c) 2026 Samuel Gomes" + _CHR_CR + _
            "https://github.com/a740g/", "info"
        __Ed_Cleanup
        SYSTEM
    END IF

    IF LEN(COMMAND$(1)) > 0 _ANDALSO _FILEEXISTS(COMMAND$(1)) THEN
        __Ed_OpenPathInteractive COMMAND$(1)
    END IF
END SUB

''' @brief Updates the native window title with the active font name and dirty marker.
SUB __Ed_UpdateWindowTitle ()
    SHARED __Ed_State AS Editor_State

    DIM titleText AS STRING
    IF __Ed_State.activeFont.isValid THEN
        IF LEN(__Ed_State.fontPath) > 0 THEN
            titleText = Pathname_GetFileName(__Ed_State.fontPath)
        ELSE
            titleText = "UNTITLED"
        END IF
        IF __Ed_State.isDirty THEN titleText = titleText + "*"
        titleText = titleText + " - " + EDITOR_APP_NAME
    ELSE
        titleText = EDITOR_APP_NAME
    END IF
    _TITLE titleText
END SUB

''' @brief Prompts the user before discarding unsaved edits.
''' @return _TRUE if safe to proceed, _FALSE if user cancelled.
FUNCTION __Ed_ConfirmDiscardOrQuit () AS _BYTE
    SHARED __Ed_State AS Editor_State

    IF NOT __Ed_State.activeFont.isValid _ORELSE NOT __Ed_State.isDirty THEN
        __Ed_ConfirmDiscardOrQuit = _TRUE
        EXIT FUNCTION
    END IF

    __Ed_ConfirmDiscardOrQuit = (_MESSAGEBOX(EDITOR_APP_NAME, "Discard unsaved changes?", "yesno", "question") = 1)
END FUNCTION

''' @brief Resets the undo/redo stack and stores the current active font as snapshot 1.
SUB __Ed_ResetUndo ()
    SHARED __Ed_State AS Editor_State
    SHARED __Ed_Undo() AS Editor_UndoEntry

    IF NOT __Ed_State.activeFont.isValid THEN
        __Ed_State.undoCount = 0
        __Ed_State.undoPos = 0
        EXIT SUB
    END IF

    __Ed_Undo(1).glyphW = __Ed_State.activeFont.glyphW
    __Ed_Undo(1).glyphH = __Ed_State.activeFont.glyphH
    __Ed_Undo(1).glyphData = __Ed_State.activeFont.glyphData
    __Ed_State.undoPos = 1
    __Ed_State.undoCount = 1
END SUB

''' @brief Appends the current active font state as a new undo snapshot, trimming any redo tail.
SUB __Ed_PushUndoSnapshot ()
    SHARED __Ed_State AS Editor_State
    SHARED __Ed_Undo() AS Editor_UndoEntry

    IF NOT __Ed_State.activeFont.isValid THEN EXIT SUB

    IF __Ed_State.undoPos >= EDITOR_UNDO_MAX THEN
        DIM i AS LONG
        FOR i = 1 TO EDITOR_UNDO_MAX - 1
            __Ed_Undo(i) = __Ed_Undo(i + 1)
        NEXT i
        __Ed_State.undoPos = EDITOR_UNDO_MAX - 1
    END IF

    __Ed_State.undoPos = __Ed_State.undoPos + 1
    __Ed_Undo(__Ed_State.undoPos).glyphW = __Ed_State.activeFont.glyphW
    __Ed_Undo(__Ed_State.undoPos).glyphH = __Ed_State.activeFont.glyphH
    __Ed_Undo(__Ed_State.undoPos).glyphData = __Ed_State.activeFont.glyphData
    __Ed_State.undoCount = __Ed_State.undoPos
END SUB

''' @brief Restores an undo snapshot into the active font and refreshes its atlas.
''' @param slotIdx 1-based snapshot index inside __Ed_Undo().
SUB __Ed_RestoreUndoSnapshot (slotIdx AS LONG)
    SHARED __Ed_State AS Editor_State
    SHARED __Ed_Undo() AS Editor_UndoEntry

    IF slotIdx < 1 _ORELSE slotIdx > __Ed_State.undoCount THEN EXIT SUB

    IF __Ed_State.activeFont.glyphW <> __Ed_Undo(slotIdx).glyphW _ORELSE __Ed_State.activeFont.glyphH <> __Ed_Undo(slotIdx).glyphH THEN
        IF NOT BitmapFont_Create(__Ed_State.activeFont, __Ed_Undo(slotIdx).glyphW, __Ed_Undo(slotIdx).glyphH) THEN EXIT SUB
    END IF

    __Ed_State.activeFont.glyphData = __Ed_Undo(slotIdx).glyphData
    __Ed_State.activeFont.swDirty = _TRUE
    __Ed_State.isDirty = _TRUE
    __Ed_State.cursorX = _CLAMP(__Ed_State.cursorX, 0, __Ed_State.activeFont.glyphW - 1)
    __Ed_State.cursorY = _CLAMP(__Ed_State.cursorY, 0, __Ed_State.activeFont.glyphH - 1)
    __Ed_UpdateWindowTitle
END SUB

''' @brief Opens a font path by dispatching images to Import Atlas, scalable/BDF/PCF to Import Font, and PSF/raw directly.
''' @param filePath Path to the selected or dropped file.
SUB __Ed_OpenPathInteractive (filePath AS STRING)
    SHARED __Ed_State AS Editor_State

    DIM ext AS STRING: ext = LCASE$(Pathname_GetFileExtension(filePath))
    SELECT CASE ext
        CASE ".png", ".bmp", ".gif", ".qoi", ".tga", ".webp", ".jpg", ".jpeg", ".pcx", ".psd", ".ico", ".hdr"
            __Ed_BeginImportAtlas filePath
            EXIT SUB
        CASE ".ttf", ".ttc", ".otf", ".otc", ".bdf", ".pcf"
            __Ed_BeginImportLoadFont filePath
            EXIT SUB
    END SELECT

    IF NOT __Ed_ConfirmDiscardOrQuit THEN EXIT SUB

    DIM loadedFont AS BitmapFont
    IF BitmapFont_Load(loadedFont, filePath, 0) THEN
        IF loadedFont.glyphW < EDITOR_GLYPH_W_MIN _ORELSE loadedFont.glyphW > EDITOR_GLYPH_W_MAX _ORELSE loadedFont.glyphH < EDITOR_GLYPH_H_MIN _ORELSE loadedFont.glyphH > EDITOR_GLYPH_H_MAX THEN
            DIM badDims AS STRING: badDims = _TRIM$(STR$(loadedFont.glyphW)) + "x" + _TRIM$(STR$(loadedFont.glyphH))
            __Ed_State.statusText = "Unsupported glyph size " + badDims + " (editor supports 3x4..32x64)"
            _MESSAGEBOX EDITOR_APP_NAME, "Cannot open " + Pathname_GetFileName(filePath) + _CHR_CR + "Glyph size " + badDims + " is outside the editor range (3x4..32x64).", "error"
            BitmapFont_Free loadedFont
            EXIT SUB
        END IF

        BitmapFont_Clone loadedFont, __Ed_State.activeFont
        BitmapFont_Free loadedFont
        __Ed_State.fontPath = filePath
        __Ed_State.isDirty = _FALSE
        __Ed_State.cursorX = 0
        __Ed_State.cursorY = 0
        __Ed_State.statusText = "Loaded: " + Pathname_GetFileName(filePath)
        __Ed_ResetUndo
        __Ed_UpdateWindowTitle
    ELSE
        __Ed_State.statusText = "Load failed: " + BitmapFont_GetErrorText(loadedFont.lastError)
        _MESSAGEBOX EDITOR_APP_NAME, "Failed to open " + Pathname_GetFileName(filePath) + _CHR_CR + BitmapFont_GetErrorText(loadedFont.lastError), "error"
        BitmapFont_Free loadedFont
    END IF
END SUB

''' @brief Opens the Import Atlas modal preloaded with the given image file.
''' @param filePath Path to the atlas image file.
SUB __Ed_BeginImportAtlas (filePath AS STRING)
    SHARED __Ed_State AS Editor_State

    IF __Ed_State.srcAtlasImg < _INVALID_IMAGE THEN
        _FREEIMAGE __Ed_State.srcAtlasImg
        __Ed_State.srcAtlasImg = 0
    END IF

    DIM img AS LONG: img = _LOADIMAGE(filePath, 32)
    IF img >= _INVALID_IMAGE THEN
        _MESSAGEBOX EDITOR_APP_NAME, "Failed to load atlas image: " + Pathname_GetFileName(filePath), "error"
        EXIT SUB
    END IF

    __Ed_State.srcAtlasImg = img
    __Ed_State.impPath = filePath
    __Ed_State.impOpts.gridCols = 0
    __Ed_State.impOpts.gridRows = 0
    __Ed_State.impOpts.cellOffsetX = 0
    __Ed_State.impOpts.cellOffsetY = 0
    __Ed_State.impOpts.cellPadX = 0
    __Ed_State.impOpts.cellPadY = 0
    __Ed_State.impOpts.firstGlyph = 0
    __Ed_State.impOpts.bgMode = BITMAPFONT_BG_AUTO
    __Ed_State.impOpts.threshold = BITMAPFONT_DEFAULT_THRESHOLD
    __Ed_State.impOpts.invertPolarity = _FALSE
    __Ed_State.impNeedsRefresh = _TRUE
    __Ed_State.modalId = EDITOR_MODAL_IMPORT_ATLAS
END SUB

''' @brief Opens the Import System Font (_LOADFONT) modal after probing supported pixel sizes.
''' @param filePath Path to the font file.
SUB __Ed_BeginImportLoadFont (filePath AS STRING)
    SHARED __Ed_State AS Editor_State

    DIM AS LONG minS, maxS
    IF NOT BitmapFont_ProbeFontSizes(filePath, 0, minS, maxS) THEN
        _MESSAGEBOX EDITOR_APP_NAME, "No supported sizes found via _LOADFONT for:" + _CHR_CR + Pathname_GetFileName(filePath), "error"
        EXIT SUB
    END IF

    __Ed_State.impPath = filePath
    __Ed_State.lfMinSize = minS
    __Ed_State.lfMaxSize = maxS
    __Ed_State.lfOpts.fontIndex = 0
    __Ed_State.lfOpts.threshold = BITMAPFONT_DEFAULT_THRESHOLD
    __Ed_State.lfOpts.clipToAscender = _FALSE

    DIM ext AS STRING: ext = LCASE$(Pathname_GetFileExtension(filePath))
    IF ext = ".ttf" _ORELSE ext = ".ttc" _ORELSE ext = ".otf" _ORELSE ext = ".otc" THEN
        __Ed_State.lfOpts.requestedHeight = 16
    ELSE
        IF minS > EDITOR_GLYPH_H_MAX _ORELSE maxS < EDITOR_GLYPH_H_MIN THEN
            _MESSAGEBOX EDITOR_APP_NAME, "Font size range " + _TRIM$(STR$(minS)) + ".." + _TRIM$(STR$(maxS)) + " px is outside the editor range (height 4..64).", "error"
            EXIT SUB
        END IF
        __Ed_State.lfOpts.requestedHeight = _CLAMP(minS, EDITOR_GLYPH_H_MIN, EDITOR_GLYPH_H_MAX)
    END IF

    __Ed_State.lfNeedsRefresh = _TRUE
    __Ed_State.modalId = EDITOR_MODAL_IMPORT_FONT
END SUB

''' @brief Saves the active font as PSF1, invoking the explicit conversion modal when non-conforming.
''' @param forceSaveAs _TRUE to always show the Save File dialog.
SUB __Ed_SavePSF1 (forceSaveAs AS _BYTE)
    SHARED __Ed_State AS Editor_State

    IF NOT __Ed_State.activeFont.isValid THEN EXIT SUB

    DIM targetPath AS STRING: targetPath = __Ed_State.fontPath
    IF forceSaveAs _ORELSE LEN(targetPath) = 0 _ORELSE LCASE$(Pathname_GetFileExtension(targetPath)) <> ".psf" THEN
        targetPath = _SAVEFILEDIALOG$(EDITOR_APP_NAME + ": Save PSF1", targetPath, "*.psf|*.PSF", "PSF1 Font Files")
        IF LEN(targetPath) = 0 THEN EXIT SUB
        IF LCASE$(Pathname_GetFileExtension(targetPath)) <> ".psf" THEN targetPath = targetPath + ".psf"
    END IF

    ' Require explicit conversion dialog when font dimensions are not valid for PSF1
    IF __Ed_State.activeFont.glyphW <> BITMAPFONT_PSF1_WIDTH _ORELSE __Ed_State.activeFont.glyphH < BITMAPFONT_PSF1_HEIGHT_MIN _ORELSE __Ed_State.activeFont.glyphH > BITMAPFONT_PSF1_HEIGHT_MAX THEN
        __Ed_State.psfPendingPath = targetPath
        __Ed_State.psfTargetH = _CLAMP(__Ed_State.activeFont.glyphH, EDITOR_GLYPH_H_MIN, EDITOR_GLYPH_H_MAX)
        __Ed_State.psfNeedsRefresh = _TRUE
        __Ed_State.modalId = EDITOR_MODAL_EXPORT_PSF1
        EXIT SUB
    END IF

    IF BitmapFont_SavePSF1(__Ed_State.activeFont, targetPath, _TRUE) THEN
        __Ed_State.fontPath = targetPath
        __Ed_State.isDirty = _FALSE
        __Ed_State.statusText = "Saved PSF1: " + Pathname_GetFileName(targetPath)
        __Ed_UpdateWindowTitle
    ELSE
        __Ed_State.statusText = "Save failed: " + BitmapFont_GetErrorText(__Ed_State.activeFont.lastError)
        _MESSAGEBOX EDITOR_APP_NAME, "Failed to save PSF1:" + _CHR_CR + BitmapFont_GetErrorText(__Ed_State.activeFont.lastError), "error"
    END IF
END SUB

''' @brief Executes confirmation logic for whichever modal dialog just returned a confirm code.
''' @param confirmCode Modal identifier constant (EDITOR_MODAL_*).
SUB __Ed_HandleModalConfirm (confirmCode AS _BYTE)
    SHARED __Ed_State AS Editor_State
    SHARED __Ed_BrowserFiles() AS STRING

    SELECT CASE confirmCode
        CASE EDITOR_MODAL_NEW
            IF NOT __Ed_ConfirmDiscardOrQuit THEN EXIT SUB
            IF BitmapFont_Create(__Ed_State.activeFont, _CLAMP(__Ed_State.newW, EDITOR_GLYPH_W_MIN, EDITOR_GLYPH_W_MAX), _CLAMP(__Ed_State.newH, EDITOR_GLYPH_H_MIN, EDITOR_GLYPH_H_MAX)) THEN
                IF __Ed_State.newFillBuiltin THEN
                    DIM g AS LONG
                    FOR g = 0 TO BITMAPFONT_GLYPH_COUNT - 1
                        BitmapFont_SetGlyphBuiltin __Ed_State.activeFont, g
                    NEXT g
                END IF
                __Ed_State.fontPath = _STR_EMPTY
                __Ed_State.isDirty = _TRUE
                __Ed_State.cursorX = 0
                __Ed_State.cursorY = 0
                __Ed_State.statusText = "Created " + _TRIM$(STR$(__Ed_State.newW)) + "x" + _TRIM$(STR$(__Ed_State.newH)) + " font"
                __Ed_ResetUndo
                __Ed_UpdateWindowTitle
            END IF
            __Ed_State.modalId = EDITOR_MODAL_NONE

        CASE EDITOR_MODAL_IMPORT_ATLAS
            IF __Ed_State.impLastOk _ANDALSO __Ed_ConfirmDiscardOrQuit THEN
                BitmapFont_Clone __Ed_State.previewFont, __Ed_State.activeFont
                __Ed_State.fontPath = _STR_EMPTY
                __Ed_State.isDirty = _TRUE
                __Ed_State.cursorX = 0
                __Ed_State.cursorY = 0
                __Ed_State.statusText = "Imported atlas: " + Pathname_GetFileName(__Ed_State.impPath)
                __Ed_ResetUndo
                __Ed_UpdateWindowTitle
            END IF
            __Ed_State.modalId = EDITOR_MODAL_NONE

        CASE EDITOR_MODAL_IMPORT_FONT
            IF __Ed_State.lfLastOk _ANDALSO __Ed_ConfirmDiscardOrQuit THEN
                BitmapFont_Clone __Ed_State.previewFont, __Ed_State.activeFont
                __Ed_State.fontPath = _STR_EMPTY
                __Ed_State.isDirty = _TRUE
                __Ed_State.cursorX = 0
                __Ed_State.cursorY = 0
                __Ed_State.statusText = "Imported font: " + Pathname_GetFileName(__Ed_State.impPath)
                __Ed_ResetUndo
                __Ed_UpdateWindowTitle
            END IF
            __Ed_State.modalId = EDITOR_MODAL_NONE

        CASE EDITOR_MODAL_EXPORT_PSF1
            IF LEN(__Ed_State.psfPendingPath) > 0 THEN
                IF BitmapFont_SavePSF1(__Ed_State.previewFont, __Ed_State.psfPendingPath, _TRUE) THEN
                    __Ed_State.statusText = "Exported converted PSF1: " + Pathname_GetFileName(__Ed_State.psfPendingPath)
                ELSE
                    _MESSAGEBOX EDITOR_APP_NAME, "Failed to export PSF1:" + _CHR_CR + BitmapFont_GetErrorText(__Ed_State.previewFont.lastError), "error"
                END IF
            ELSE
                BitmapFont_Clone __Ed_State.previewFont, __Ed_State.activeFont
                __Ed_State.isDirty = _TRUE
                __Ed_State.cursorX = _CLAMP(__Ed_State.cursorX, 0, __Ed_State.activeFont.glyphW - 1)
                __Ed_State.cursorY = _CLAMP(__Ed_State.cursorY, 0, __Ed_State.activeFont.glyphH - 1)
                __Ed_PushUndoSnapshot
                __Ed_UpdateWindowTitle
                __Ed_State.statusText = "Converted active font to " + _TRIM$(STR$(__Ed_State.activeFont.glyphW)) + "x" + _TRIM$(STR$(__Ed_State.activeFont.glyphH))
            END IF
            __Ed_State.modalId = EDITOR_MODAL_NONE

        CASE EDITOR_MODAL_EXPORT_ATLAS
            DIM fmtName AS STRING: fmtName = EditorUI_GetExportFormatName(__Ed_State.expFmtIdx)
            DIM extStr AS STRING: extStr = "." + LCASE$(fmtName)
            DIM savePath AS STRING: savePath = _SAVEFILEDIALOG$(EDITOR_APP_NAME + ": Export " + fmtName, , "*" + extStr, fmtName + " Image")
            IF LEN(savePath) > 0 THEN
                IF LCASE$(Pathname_GetFileExtension(savePath)) <> extStr THEN savePath = savePath + extStr
                DIM bgCol AS _UNSIGNED LONG
                IF __Ed_State.expTransparent THEN bgCol = &H00000000~& ELSE bgCol = &HFF000000~&
                IF BitmapFont_SaveAtlasImage(__Ed_State.activeFont, savePath, fmtName, __Ed_State.expCols, &HFFFFFFFF~&, bgCol, __Ed_State.expScale, _TRUE) THEN
                    __Ed_State.statusText = "Exported " + fmtName + " atlas: " + Pathname_GetFileName(savePath)
                ELSE
                    _MESSAGEBOX EDITOR_APP_NAME, "Failed to export atlas:" + _CHR_CR + BitmapFont_GetErrorText(__Ed_State.activeFont.lastError), "error"
                END IF
            END IF
            __Ed_State.modalId = EDITOR_MODAL_NONE

        CASE EDITOR_MODAL_BROWSER
            IF __Ed_State.browserSel >= 1 _ANDALSO __Ed_State.browserSel <= __Ed_State.browserCount THEN
                DIM chosen AS STRING: chosen = __Ed_BrowserFiles(__Ed_State.browserSel)
                __Ed_State.modalId = EDITOR_MODAL_NONE
                __Ed_OpenPathInteractive chosen
            END IF
    END SELECT
END SUB

''' @brief Scans fonts/ recursively once when opening the Font Browser modal.
SUB __Ed_OpenBrowser ()
    SHARED __Ed_State AS Editor_State
    SHARED __Ed_BrowserFiles() AS STRING

    IF NOT __Ed_State.browserScanned THEN
        IF _DIREXISTS("fonts") THEN
            REDIM __Ed_BrowserFiles(1 TO 1) AS STRING
            __Ed_State.browserCount = Pathname_BuildFileList("fonts", __APP_BROWSER_EXTS, __Ed_BrowserFiles())
            __Ed_State.browserSel = _IIF(__Ed_State.browserCount > 0, 1, 0)
            __Ed_State.browserScroll = 1
            __Ed_State.browserHScroll = 1
        ELSE
            __Ed_State.browserCount = 0
        END IF
        __Ed_State.browserScanned = _TRUE
    END IF

    __Ed_State.modalId = EDITOR_MODAL_BROWSER
END SUB

''' @brief Polls standard keyboard shortcuts through TUI_Shortcut.
''' @return Action code (EDITOR_ACT_*), or EDITOR_ACT_NONE.
FUNCTION __Ed_PollShortcuts () AS LONG
    SHARED __Ed_State AS Editor_State

    ' Global application shortcuts
    IF TUI_Shortcut(ASC_UPPER_N, TUI_MOD_CTRL) THEN __Ed_PollShortcuts = EDITOR_ACT_NEW: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_O, TUI_MOD_CTRL) THEN __Ed_PollShortcuts = EDITOR_ACT_OPEN: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_B, TUI_MOD_CTRL) THEN __Ed_PollShortcuts = EDITOR_ACT_BROWSE: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_I, TUI_MOD_CTRL OR TUI_MOD_SHIFT) THEN __Ed_PollShortcuts = EDITOR_ACT_IMPORT_FONT: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_I, TUI_MOD_CTRL) THEN __Ed_PollShortcuts = EDITOR_ACT_IMPORT_ATLAS: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_Q, TUI_MOD_CTRL) THEN __Ed_PollShortcuts = EDITOR_ACT_QUIT: EXIT FUNCTION
    IF TUI_Shortcut(TUI_KEY_F1, TUI_MOD_NONE) THEN __Ed_PollShortcuts = EDITOR_ACT_ABOUT: EXIT FUNCTION

    IF NOT __Ed_State.activeFont.isValid THEN EXIT FUNCTION

    ' Font-active standard shortcuts
    IF TUI_Shortcut(ASC_UPPER_S, TUI_MOD_CTRL OR TUI_MOD_SHIFT) THEN __Ed_PollShortcuts = EDITOR_ACT_SAVE_PSF1_AS: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_S, TUI_MOD_CTRL) THEN __Ed_PollShortcuts = EDITOR_ACT_SAVE_PSF1: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_E, TUI_MOD_CTRL) THEN __Ed_PollShortcuts = EDITOR_ACT_EXPORT_ATLAS: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_R, TUI_MOD_CTRL) THEN __Ed_PollShortcuts = EDITOR_ACT_RESIZE_CANVAS: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_Z, TUI_MOD_CTRL OR TUI_MOD_SHIFT) THEN __Ed_PollShortcuts = EDITOR_ACT_REDO: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_Z, TUI_MOD_CTRL) THEN __Ed_PollShortcuts = EDITOR_ACT_UNDO: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_Y, TUI_MOD_CTRL) THEN __Ed_PollShortcuts = EDITOR_ACT_REDO: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_X, TUI_MOD_CTRL) THEN __Ed_PollShortcuts = EDITOR_ACT_CUT: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_C, TUI_MOD_CTRL) THEN __Ed_PollShortcuts = EDITOR_ACT_COPY: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_V, TUI_MOD_CTRL) THEN __Ed_PollShortcuts = EDITOR_ACT_PASTE: EXIT FUNCTION
    IF TUI_Shortcut(TUI_KEY_F5, TUI_MOD_NONE) THEN __Ed_PollShortcuts = EDITOR_ACT_PREVIEW: EXIT FUNCTION

    ' Shift+Arrow shifts active glyph; Shift+H/V draw guide lines
    IF TUI_Shortcut(TUI_KEY_LEFT, TUI_MOD_SHIFT) THEN __Ed_PollShortcuts = EDITOR_ACT_SHIFT_L: EXIT FUNCTION
    IF TUI_Shortcut(TUI_KEY_RIGHT, TUI_MOD_SHIFT) THEN __Ed_PollShortcuts = EDITOR_ACT_SHIFT_R: EXIT FUNCTION
    IF TUI_Shortcut(TUI_KEY_UP, TUI_MOD_SHIFT) THEN __Ed_PollShortcuts = EDITOR_ACT_SHIFT_U: EXIT FUNCTION
    IF TUI_Shortcut(TUI_KEY_DOWN, TUI_MOD_SHIFT) THEN __Ed_PollShortcuts = EDITOR_ACT_SHIFT_D: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_H, TUI_MOD_SHIFT) THEN __Ed_PollShortcuts = EDITOR_ACT_LINE_H: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_V, TUI_MOD_SHIFT) THEN __Ed_PollShortcuts = EDITOR_ACT_LINE_V: EXIT FUNCTION

    ' Unmodified glyph editing & preview controls
    IF TUI_Shortcut(TUI_KEY_LEFT, TUI_MOD_NONE) THEN
        __Ed_State.cursorX = (__Ed_State.cursorX + __Ed_State.activeFont.glyphW - 1) MOD __Ed_State.activeFont.glyphW
    ELSEIF TUI_Shortcut(TUI_KEY_RIGHT, TUI_MOD_NONE) THEN
        __Ed_State.cursorX = (__Ed_State.cursorX + 1) MOD __Ed_State.activeFont.glyphW
    ELSEIF TUI_Shortcut(TUI_KEY_UP, TUI_MOD_NONE) THEN
        __Ed_State.cursorY = (__Ed_State.cursorY + __Ed_State.activeFont.glyphH - 1) MOD __Ed_State.activeFont.glyphH
    ELSEIF TUI_Shortcut(TUI_KEY_DOWN, TUI_MOD_NONE) THEN
        __Ed_State.cursorY = (__Ed_State.cursorY + 1) MOD __Ed_State.activeFont.glyphH
    ELSEIF TUI_Shortcut(TUI_KEY_SPACE, TUI_MOD_NONE) THEN
        BitmapFont_SetGlyphPixel __Ed_State.activeFont, __Ed_State.selectedGlyph, __Ed_State.cursorX, __Ed_State.cursorY, NOT BitmapFont_GetGlyphPixel(__Ed_State.activeFont, __Ed_State.selectedGlyph, __Ed_State.cursorX, __Ed_State.cursorY)
        __Ed_State.isDirty = _TRUE
        __Ed_PushUndoSnapshot
        __Ed_UpdateWindowTitle
    ELSEIF TUI_Shortcut(TUI_KEY_DELETE, TUI_MOD_NONE) THEN
        __Ed_PollShortcuts = EDITOR_ACT_CLEAR
    ELSEIF TUI_Shortcut(TUI_KEY_INSERT, TUI_MOD_NONE) THEN
        __Ed_PollShortcuts = EDITOR_ACT_FILL
    ELSEIF TUI_Shortcut(ASC_UPPER_H, TUI_MOD_NONE) THEN
        __Ed_PollShortcuts = EDITOR_ACT_FLIP_H
    ELSEIF TUI_Shortcut(ASC_UPPER_V, TUI_MOD_NONE) THEN
        __Ed_PollShortcuts = EDITOR_ACT_FLIP_V
    ELSEIF TUI_Shortcut(ASC_UPPER_I, TUI_MOD_NONE) THEN
        __Ed_PollShortcuts = EDITOR_ACT_INVERT
    ELSEIF TUI_Shortcut(ASC_1, TUI_MOD_NONE) THEN
        __Ed_State.previewScale = 1
    ELSEIF TUI_Shortcut(ASC_2, TUI_MOD_NONE) THEN
        __Ed_State.previewScale = 2
    ELSEIF TUI_Shortcut(ASC_3, TUI_MOD_NONE) THEN
        __Ed_State.previewScale = 3
    ELSEIF TUI_Shortcut(_ASC_LEFTSQUAREBRACKET, TUI_MOD_NONE) THEN
        __Ed_State.selectedGlyph = (__Ed_State.selectedGlyph + 255) AND 255
    ELSEIF TUI_Shortcut(_ASC_RIGHTSQUAREBRACKET, TUI_MOD_NONE) THEN
        __Ed_State.selectedGlyph = (__Ed_State.selectedGlyph + 1) AND 255
    END IF
END FUNCTION

''' @brief Reports whether an action opens a blocking native OS dialog and should wait for a settled UI frame.
''' @param actionCode Action constant (EDITOR_ACT_*).
''' @return _TRUE when the action invokes _OPENFILEDIALOG$, _SAVEFILEDIALOG$, or _MESSAGEBOX.
FUNCTION __Ed_IsBlockingAction (actionCode AS LONG) AS _BYTE
    SELECT CASE actionCode
        CASE EDITOR_ACT_OPEN, EDITOR_ACT_IMPORT_ATLAS, EDITOR_ACT_IMPORT_FONT, EDITOR_ACT_SAVE_PSF1, EDITOR_ACT_SAVE_PSF1_AS, EDITOR_ACT_QUIT
            __Ed_IsBlockingAction = _TRUE
    END SELECT
END FUNCTION

''' @brief Dispatches a chosen editor action code against application state and BitmapFont.
''' @param actionCode Action constant (EDITOR_ACT_*).
''' @param shouldQuit Set to _TRUE when user confirms exit.
SUB __Ed_ExecuteAction (actionCode AS LONG, shouldQuit AS _BYTE)
    SHARED __Ed_State AS Editor_State

    DIM picked AS STRING
    DIM edited AS _BYTE

    SELECT CASE actionCode
        CASE EDITOR_ACT_OPEN
            picked = _OPENFILEDIALOG$(EDITOR_APP_NAME + ": Open Font")
            IF LEN(picked) > 0 THEN __Ed_OpenPathInteractive picked

        CASE EDITOR_ACT_NEW
            __Ed_State.modalId = EDITOR_MODAL_NEW

        CASE EDITOR_ACT_IMPORT_ATLAS
            picked = _OPENFILEDIALOG$(EDITOR_APP_NAME + ": Import Atlas Image", , "*.png|*.bmp|*.gif|*.qoi|*.tga|*.webp", "Image Files")
            IF LEN(picked) > 0 THEN __Ed_BeginImportAtlas picked

        CASE EDITOR_ACT_IMPORT_FONT
            picked = _OPENFILEDIALOG$(EDITOR_APP_NAME + ": Import System Font", , "*.psf|*.psfu|*.bdf|*.pcf|*.ttf|*.ttc|*.otf|*.otc|*.fnt|*.fon", "Font Files")
            IF LEN(picked) > 0 THEN __Ed_BeginImportLoadFont picked

        CASE EDITOR_ACT_BROWSE
            __Ed_OpenBrowser

        CASE EDITOR_ACT_SAVE_PSF1
            __Ed_SavePSF1 _FALSE

        CASE EDITOR_ACT_SAVE_PSF1_AS
            __Ed_SavePSF1 _TRUE

        CASE EDITOR_ACT_EXPORT_ATLAS
            IF __Ed_State.activeFont.isValid THEN __Ed_State.modalId = EDITOR_MODAL_EXPORT_ATLAS

        CASE EDITOR_ACT_PREVIEW
            IF __Ed_State.activeFont.isValid THEN __Ed_State.modalId = EDITOR_MODAL_PREVIEW

        CASE EDITOR_ACT_ABOUT
            __Ed_State.modalId = EDITOR_MODAL_ABOUT

        CASE EDITOR_ACT_RESIZE_CANVAS
            IF __Ed_State.activeFont.isValid THEN
                __Ed_State.psfPendingPath = _STR_EMPTY
                __Ed_State.psfTargetH = _CLAMP(__Ed_State.activeFont.glyphH, EDITOR_GLYPH_H_MIN, EDITOR_GLYPH_H_MAX)
                __Ed_State.psfNeedsRefresh = _TRUE
                __Ed_State.modalId = EDITOR_MODAL_EXPORT_PSF1
            END IF

        CASE EDITOR_ACT_QUIT
            IF __Ed_ConfirmDiscardOrQuit THEN shouldQuit = _TRUE

        CASE EDITOR_ACT_UNDO
            IF __Ed_State.undoPos > 1 THEN
                __Ed_State.undoPos = __Ed_State.undoPos - 1
                __Ed_RestoreUndoSnapshot __Ed_State.undoPos
                __Ed_State.statusText = "Undo"
            END IF

        CASE EDITOR_ACT_REDO
            IF __Ed_State.undoPos < __Ed_State.undoCount THEN
                __Ed_State.undoPos = __Ed_State.undoPos + 1
                __Ed_RestoreUndoSnapshot __Ed_State.undoPos
                __Ed_State.statusText = "Redo"
            END IF

        CASE EDITOR_ACT_COPY
            IF __Ed_State.activeFont.isValid THEN
                __Ed_State.glyphClipboard = BitmapFont_GetGlyphBitmap(__Ed_State.activeFont, __Ed_State.selectedGlyph)
                __Ed_State.glyphClipboardW = __Ed_State.activeFont.glyphW
                __Ed_State.glyphClipboardH = __Ed_State.activeFont.glyphH
                __Ed_State.statusText = "Copied glyph #" + _TRIM$(STR$(__Ed_State.selectedGlyph))
            END IF

        CASE EDITOR_ACT_CUT
            IF __Ed_State.activeFont.isValid THEN
                __Ed_State.glyphClipboard = BitmapFont_GetGlyphBitmap(__Ed_State.activeFont, __Ed_State.selectedGlyph)
                __Ed_State.glyphClipboardW = __Ed_State.activeFont.glyphW
                __Ed_State.glyphClipboardH = __Ed_State.activeFont.glyphH
                BitmapFont_ClearGlyph __Ed_State.activeFont, __Ed_State.selectedGlyph
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_PASTE
            IF __Ed_State.activeFont.isValid _ANDALSO __Ed_State.glyphClipboardW = __Ed_State.activeFont.glyphW _ANDALSO __Ed_State.glyphClipboardH = __Ed_State.activeFont.glyphH THEN
                BitmapFont_SetGlyphBitmap __Ed_State.activeFont, __Ed_State.selectedGlyph, __Ed_State.glyphClipboard
                edited = _TRUE
            ELSEIF __Ed_State.activeFont.isValid THEN
                __Ed_State.statusText = "Clipboard size mismatch"
            END IF

        CASE EDITOR_ACT_CLEAR
            IF __Ed_State.activeFont.isValid THEN
                BitmapFont_ClearGlyph __Ed_State.activeFont, __Ed_State.selectedGlyph
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_FILL
            IF __Ed_State.activeFont.isValid THEN
                BitmapFont_FillGlyph __Ed_State.activeFont, __Ed_State.selectedGlyph
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_INVERT
            IF __Ed_State.activeFont.isValid THEN
                BitmapFont_InvertGlyph __Ed_State.activeFont, __Ed_State.selectedGlyph
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_FLIP_H
            IF __Ed_State.activeFont.isValid THEN
                BitmapFont_FlipGlyphH __Ed_State.activeFont, __Ed_State.selectedGlyph
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_FLIP_V
            IF __Ed_State.activeFont.isValid THEN
                BitmapFont_FlipGlyphV __Ed_State.activeFont, __Ed_State.selectedGlyph
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_SHIFT_L
            IF __Ed_State.activeFont.isValid THEN
                BitmapFont_ShiftGlyph __Ed_State.activeFont, __Ed_State.selectedGlyph, -1, 0, __Ed_State.wrapShift
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_SHIFT_R
            IF __Ed_State.activeFont.isValid THEN
                BitmapFont_ShiftGlyph __Ed_State.activeFont, __Ed_State.selectedGlyph, 1, 0, __Ed_State.wrapShift
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_SHIFT_U
            IF __Ed_State.activeFont.isValid THEN
                BitmapFont_ShiftGlyph __Ed_State.activeFont, __Ed_State.selectedGlyph, 0, -1, __Ed_State.wrapShift
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_SHIFT_D
            IF __Ed_State.activeFont.isValid THEN
                BitmapFont_ShiftGlyph __Ed_State.activeFont, __Ed_State.selectedGlyph, 0, 1, __Ed_State.wrapShift
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_LINE_H
            IF __Ed_State.activeFont.isValid THEN
                BitmapFont_DrawGlyphLineH __Ed_State.activeFont, __Ed_State.selectedGlyph, __Ed_State.cursorY, _TRUE
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_LINE_V
            IF __Ed_State.activeFont.isValid THEN
                BitmapFont_DrawGlyphLineV __Ed_State.activeFont, __Ed_State.selectedGlyph, __Ed_State.cursorX, _TRUE
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_BUILTIN_GLYPH
            IF __Ed_State.activeFont.isValid THEN
                BitmapFont_SetGlyphBuiltin __Ed_State.activeFont, __Ed_State.selectedGlyph
                edited = _TRUE
            END IF
    END SELECT

    IF edited THEN
        __Ed_State.isDirty = _TRUE
        __Ed_PushUndoSnapshot
        __Ed_UpdateWindowTitle
    END IF
END SUB
