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
$VERSIONINFO:FILEVERSION#=5,12,0,0
$VERSIONINFO:PRODUCTVERSION#=5,12,0,0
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

CONST APP_FPS& = 60&
CONST APP_OPEN_FILTER = "*.psf|*.psfu|*.bdf|*.pcf|*.ttf|*.ttc|*.otf|*.otc|*.pfa|*.pfb|*.cid|*.pfr|*.t42|*.woff|*.fon|*.fnt|*.png|*.bmp|*.dib|*.gif|*.qoi|*.tga|*.webp|*.jpg|*.jpeg|*.jpe|*.jfif|*.pcx|*.psd|*.ico|*.cur|*.hdr|*.pic|*.pnm|*.ppm|*.pgm|*.svg"
CONST APP_SAVE_FILTER = "*.psf|*.bdf|*.png|*.bmp|*.gif|*.qoi|*.tga|*.webp"

DIM App_State AS Editor_State
DIM App_Undo(1 TO EDITOR_UNDO_MAX) AS Editor_UndoEntry
DIM App_Stars(1 TO EDITOR_STAR_COUNT) AS Editor_Star
REDIM App_BrowserFiles(1 TO 1) AS STRING

CHDIR _STARTDIR$
RANDOMIZE TIMER

SCREEN _NEWIMAGE(EDITOR_SCREEN_W, EDITOR_SCREEN_H, 32)
_ALLOWFULLSCREEN _SQUAREPIXELS , _SMOOTH
_CONTROLCHR OFF
_ACCEPTFILEDROP
_FONT 16

TUI_SetSurface 0, 16, 0, 0

App_InitState
App_HandleCommandLine
App_UpdateWindowTitle

DIM AS _BYTE shouldQuit, strokeStart, frameModified, strokeModified, prevPainting, modalConfirm, pendingConfirm
DIM AS LONG actionCode, pendingAction, pendingDelay

DO
    TUI_Begin

    IF TUI_WindowShouldClose _ANDALSO pendingAction = EDITOR_ACT_NONE THEN
        pendingAction = EDITOR_ACT_QUIT
        pendingDelay = 1
    END IF

    ' Handle drag-and-drop file open (opens first dropped file)
    IF TUI_HasDroppedFiles THEN
        DIM droppedPath AS STRING: droppedPath = TUI_GetDroppedFile(1)
        IF LEN(droppedPath) > 0 _ANDALSO _FILEEXISTS(droppedPath) THEN
            App_OpenPathInteractive droppedPath
        END IF
    END IF

    actionCode = EDITOR_ACT_NONE
    strokeStart = _FALSE
    frameModified = _FALSE
    modalConfirm = EDITOR_MODAL_NONE

    ' Background layer (either active workspace or animated ANSI starfield)
    IF App_State.activeFont.isValid THEN
        actionCode = EditorUI_DrawWorkspace(App_State, strokeStart, frameModified)
    ELSE
        EditorUI_DrawEmptyState App_State, App_Stars()
    END IF

    ' Track paint stroke transitions so each drag generates exactly 1 undo entry
    IF strokeStart THEN strokeModified = _FALSE
    IF frameModified THEN
        App_State.isDirty = _TRUE
        strokeModified = _TRUE
    END IF
    IF prevPainting _ANDALSO NOT App_State.isPaintingStroke _ANDALSO strokeModified THEN
        App_PushUndoSnapshot
        strokeModified = _FALSE
        App_UpdateWindowTitle
    END IF
    prevPainting = App_State.isPaintingStroke

    ' Menu bar (drawn after workspace so popup overlays panels)
    DIM menuAct AS LONG: menuAct = EditorUI_DrawMenuBar(App_State)
    IF menuAct <> EDITOR_ACT_NONE THEN actionCode = menuAct

    ' Modal dialog overlay
    EditorUI_DrawActiveModal App_State, App_BrowserFiles(), modalConfirm

    ' Status bar drawn last so modal and menu context help appear immediately
    EditorUI_DrawStatusBar App_State

    TUI_End

    ' Defer blocking OS dialogs until a settled frame (closed menu, raised button) is displayed
    IF modalConfirm <> EDITOR_MODAL_NONE THEN
        IF modalConfirm = EDITOR_MODAL_NEW _ORELSE modalConfirm = EDITOR_MODAL_OPEN_ATLAS _ORELSE modalConfirm = EDITOR_MODAL_OPEN_FONT THEN
            pendingConfirm = modalConfirm
            pendingDelay = 1
        ELSE
            App_HandleModalConfirm modalConfirm
        END IF
    END IF

    IF actionCode = EDITOR_ACT_NONE _ANDALSO pendingAction = EDITOR_ACT_NONE _ANDALSO pendingConfirm = EDITOR_MODAL_NONE THEN
        actionCode = App_PollShortcuts
    END IF

    IF actionCode <> EDITOR_ACT_NONE THEN
        IF App_IsBlockingAction(actionCode) THEN
            pendingAction = actionCode
            pendingDelay = 1
        ELSE
            App_ExecuteAction actionCode, shouldQuit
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
                App_ExecuteAction runAction, shouldQuit
            ELSEIF pendingConfirm <> EDITOR_MODAL_NONE THEN
                DIM runConfirm AS _BYTE: runConfirm = pendingConfirm
                pendingConfirm = EDITOR_MODAL_NONE
                App_HandleModalConfirm runConfirm
            END IF
        END IF
    END IF

    _LIMIT APP_FPS
LOOP UNTIL shouldQuit

App_Cleanup
SYSTEM

''' @brief Initializes editor state defaults, cached ANSI logo image, and starfield.
SUB App_InitState ()
    SHARED App_State AS Editor_State
    SHARED App_Stars() AS Editor_Star

    App_State.ansiLogoImg = EditorUI_CreateAnsiLogo
    EditorUI_InitStars App_Stars()

    App_State.selectedGlyph = ASC_UPPER_A
    App_State.showGuides = _TRUE
    App_State.showGridLines = _TRUE
    App_State.wrapShift = _TRUE
    App_State.previewScale = 1
    App_State.fullPreviewScale = 2
    App_State.fullPreviewScrollX = 1
    App_State.fullPreviewScrollY = 1
    App_State.sampleText = "The quick brown fox jumps 0123!"
    App_State.newW = 8
    App_State.newH = 16
    App_State.newFillBuiltin = _TRUE
    App_State.expFmtIdx = 1
    App_State.expCols = 16
    App_State.expScale = 1
    App_State.expTransparent = _TRUE
    App_State.psfThreshold = BITMAPFONT_DEFAULT_THRESHOLD
    App_State.psfAlignX = BITMAPFONT_ALIGN_CENTER
    App_State.lfOpts.threshold = BITMAPFONT_DEFAULT_THRESHOLD
    App_State.impOpts.bgMode = BITMAPFONT_BG_AUTO
    App_State.impOpts.threshold = BITMAPFONT_DEFAULT_THRESHOLD
END SUB

''' @brief Releases all allocated font and image handles on application exit.
SUB App_Cleanup ()
    SHARED App_State AS Editor_State

    BitmapFont_Free App_State.activeFont
    BitmapFont_Free App_State.previewFont
    IF App_State.srcAtlasImg < _INVALID_IMAGE THEN _FREEIMAGE App_State.srcAtlasImg
    IF App_State.ansiLogoImg < _INVALID_IMAGE THEN _FREEIMAGE App_State.ansiLogoImg
END SUB

''' @brief Handles command-line arguments (/? help flag or optional font path to open).
SUB App_HandleCommandLine ()
    SHARED App_State AS Editor_State

    IF COMMAND$(1) = "/?" _ORELSE COMMAND$(1) = "-?" THEN
        _MESSAGEBOX EDITOR_APP_NAME, EDITOR_APP_NAME + " v" + EDITOR_APP_VERSION + _CHR_CR + _
            "Syntax: VGAFontEditor [fontfile]" + _CHR_CR + _
            "    /?: Shows this message" + STRING$(2, _ASC_CR) + _
            "Copyright (c) 2026 Samuel Gomes" + _CHR_CR + _
            "https://github.com/a740g/", "info"
        App_Cleanup
        SYSTEM
    END IF

    IF LEN(COMMAND$(1)) > 0 _ANDALSO _FILEEXISTS(COMMAND$(1)) THEN
        App_OpenPathInteractive COMMAND$(1)
    END IF
END SUB

''' @brief Updates the native window title with the active font name and dirty marker.
SUB App_UpdateWindowTitle ()
    SHARED App_State AS Editor_State

    DIM titleText AS STRING
    IF App_State.activeFont.isValid THEN
        IF LEN(App_State.fontPath) > 0 THEN
            titleText = Pathname_GetFileName(App_State.fontPath)
        ELSE
            titleText = "UNTITLED"
        END IF
        IF App_State.isDirty THEN titleText = titleText + "*"
        titleText = titleText + " - " + EDITOR_APP_NAME
    ELSE
        titleText = EDITOR_APP_NAME
    END IF
    _TITLE titleText
END SUB

''' @brief Prompts the user before discarding unsaved edits.
''' @return _TRUE if safe to proceed, _FALSE if user cancelled.
FUNCTION App_ConfirmDiscardOrQuit () AS _BYTE
    SHARED App_State AS Editor_State

    IF NOT App_State.activeFont.isValid _ORELSE NOT App_State.isDirty THEN
        App_ConfirmDiscardOrQuit = _TRUE
        EXIT FUNCTION
    END IF

    App_ConfirmDiscardOrQuit = (_MESSAGEBOX(EDITOR_APP_NAME, "Discard unsaved changes?", "yesno", "question") = 1)
END FUNCTION

''' @brief Resets the undo/redo stack and stores the current active font as snapshot 1.
SUB App_ResetUndo ()
    SHARED App_State AS Editor_State
    SHARED App_Undo() AS Editor_UndoEntry

    IF NOT App_State.activeFont.isValid THEN
        App_State.undoCount = 0
        App_State.undoPos = 0
        EXIT SUB
    END IF

    App_Undo(1).glyphW = App_State.activeFont.glyphW
    App_Undo(1).glyphH = App_State.activeFont.glyphH
    App_Undo(1).glyphData = App_State.activeFont.glyphData
    App_State.undoPos = 1
    App_State.undoCount = 1
END SUB

''' @brief Appends the current active font state as a new undo snapshot, trimming any redo tail.
SUB App_PushUndoSnapshot ()
    SHARED App_State AS Editor_State
    SHARED App_Undo() AS Editor_UndoEntry

    IF NOT App_State.activeFont.isValid THEN EXIT SUB

    IF App_State.undoPos >= EDITOR_UNDO_MAX THEN
        DIM i AS LONG
        FOR i = 1 TO EDITOR_UNDO_MAX - 1
            App_Undo(i) = App_Undo(i + 1)
        NEXT i
        App_State.undoPos = EDITOR_UNDO_MAX - 1
    END IF

    App_State.undoPos = App_State.undoPos + 1
    App_Undo(App_State.undoPos).glyphW = App_State.activeFont.glyphW
    App_Undo(App_State.undoPos).glyphH = App_State.activeFont.glyphH
    App_Undo(App_State.undoPos).glyphData = App_State.activeFont.glyphData
    App_State.undoCount = App_State.undoPos
END SUB

''' @brief Restores an undo snapshot into the active font and refreshes its atlas.
''' @param slotIdx 1-based snapshot index inside App_Undo().
SUB App_RestoreUndoSnapshot (slotIdx AS LONG)
    SHARED App_State AS Editor_State
    SHARED App_Undo() AS Editor_UndoEntry

    IF slotIdx < 1 _ORELSE slotIdx > App_State.undoCount THEN EXIT SUB

    IF App_State.activeFont.glyphW <> App_Undo(slotIdx).glyphW _ORELSE App_State.activeFont.glyphH <> App_Undo(slotIdx).glyphH THEN
        IF NOT BitmapFont_Create(App_State.activeFont, App_Undo(slotIdx).glyphW, App_Undo(slotIdx).glyphH) THEN EXIT SUB
    END IF

    App_State.activeFont.glyphData = App_Undo(slotIdx).glyphData
    App_State.activeFont.swDirty = _TRUE
    App_State.isDirty = _TRUE
    App_State.cursorX = _CLAMP(App_State.cursorX, 0, App_State.activeFont.glyphW - 1)
    App_State.cursorY = _CLAMP(App_State.cursorY, 0, App_State.activeFont.glyphH - 1)
    App_UpdateWindowTitle
END SUB

''' @brief Opens a font path by extension: _LOADIMAGE atlases, _LOADFONT fonts, or raw VGA ROM dumps for unknown extensions.
''' @param filePath Path to the selected, dropped, browsed, or CLI file.
SUB App_OpenPathInteractive (filePath AS STRING)
    SHARED App_State AS Editor_State

    DIM ext AS STRING: ext = LCASE$(Pathname_GetFileExtension(filePath))
    SELECT CASE ext
        CASE ".png", ".bmp", ".dib", ".gif", ".qoi", ".tga", ".webp", ".jpg", ".jpeg", ".jpe", ".jfif", ".pcx", ".psd", ".ico", ".cur", ".hdr", ".pic", ".pnm", ".ppm", ".pgm", ".svg"
            App_BeginOpenAtlas filePath
            EXIT SUB

        CASE ".psf", ".psfu"
            IF NOT App_ConfirmDiscardOrQuit THEN EXIT SUB
            DIM psfFont AS BitmapFont
            IF BitmapFont_Load(psfFont, filePath, 0) THEN
                IF psfFont.glyphW < EDITOR_GLYPH_W_MIN _ORELSE psfFont.glyphW > EDITOR_GLYPH_W_MAX _ORELSE psfFont.glyphH < EDITOR_GLYPH_H_MIN _ORELSE psfFont.glyphH > EDITOR_GLYPH_H_MAX THEN
                    DIM psfBad AS STRING: psfBad = _TOSTR$(psfFont.glyphW) + "x" + _TOSTR$(psfFont.glyphH)
                    App_State.statusText = "Unsupported glyph size " + psfBad + " (editor supports 3x4..32x64)"
                    _MESSAGEBOX EDITOR_APP_NAME, "Cannot open " + Pathname_GetFileName(filePath) + _CHR_CR + "Glyph size " + psfBad + " is outside the editor range (3x4..32x64).", "error"
                    BitmapFont_Free psfFont
                    EXIT SUB
                END IF
                BitmapFont_Clone psfFont, App_State.activeFont
                BitmapFont_Free psfFont
                App_State.fontPath = filePath
                App_State.isDirty = _FALSE
                IF ext = ".psf" _ANDALSO App_State.activeFont.meta.isPSF1Mode0 THEN
                    App_State.saveFormat = EDITOR_SAVE_PSF1
                ELSE
                    App_State.saveFormat = EDITOR_SAVE_NONE
                END IF
                App_State.cursorX = 0
                App_State.cursorY = 0
                App_State.statusText = "Opened: " + Pathname_GetFileName(filePath)
                App_ResetUndo
                App_UpdateWindowTitle
            ELSE
                App_State.statusText = "Open failed: " + BitmapFont_GetErrorText(psfFont.lastError)
                _MESSAGEBOX EDITOR_APP_NAME, "Failed to open " + Pathname_GetFileName(filePath) + _CHR_CR + BitmapFont_GetErrorText(psfFont.lastError), "error"
                BitmapFont_Free psfFont
            END IF
            EXIT SUB

        CASE ".bdf", ".pcf", ".ttf", ".ttc", ".otf", ".otc", ".pfa", ".pfb", ".cid", ".pfr", ".t42", ".woff", ".fon", ".fnt"
            DIM AS LONG minS, maxS, maxIdx
            IF BitmapFont_ProbeFont(filePath, minS, maxS, maxIdx) THEN
                DIM isScalable AS _BYTE
                SELECT CASE ext
                    CASE ".ttf", ".ttc", ".otf", ".otc", ".pfa", ".pfb", ".cid", ".pfr", ".t42", ".woff"
                        isScalable = _TRUE
                END SELECT

                IF NOT isScalable _ANDALSO minS = maxS _ANDALSO maxIdx = 0 THEN
                    ' Single-size, single-index bitmap font loads directly without a configuration dialog
                    IF NOT App_ConfirmDiscardOrQuit THEN EXIT SUB
                    DIM singleOpts AS BitmapFont_LoadFontOptions
                    singleOpts.requestedHeight = minS
                    singleOpts.fontIndex = 0
                    singleOpts.threshold = BITMAPFONT_DEFAULT_THRESHOLD
                    singleOpts.clipToAscender = _FALSE
                    DIM singleFont AS BitmapFont
                    IF BitmapFont_ImportLoadFont(singleFont, filePath, singleOpts) THEN
                        IF singleFont.glyphW < EDITOR_GLYPH_W_MIN _ORELSE singleFont.glyphW > EDITOR_GLYPH_W_MAX _ORELSE singleFont.glyphH < EDITOR_GLYPH_H_MIN _ORELSE singleFont.glyphH > EDITOR_GLYPH_H_MAX THEN
                            DIM sBad AS STRING: sBad = _TOSTR$(singleFont.glyphW) + "x" + _TOSTR$(singleFont.glyphH)
                            App_State.statusText = "Unsupported glyph size " + sBad + " (editor supports 3x4..32x64)"
                            _MESSAGEBOX EDITOR_APP_NAME, "Cannot open " + Pathname_GetFileName(filePath) + _CHR_CR + "Glyph size " + sBad + " is outside the editor range (3x4..32x64).", "error"
                            BitmapFont_Free singleFont
                            EXIT SUB
                        END IF
                        BitmapFont_Clone singleFont, App_State.activeFont
                        BitmapFont_Free singleFont
                        App_State.fontPath = filePath
                        App_State.isDirty = _FALSE
                        App_State.saveFormat = EDITOR_SAVE_NONE
                        App_State.cursorX = 0
                        App_State.cursorY = 0
                        App_State.statusText = "Opened: " + Pathname_GetFileName(filePath)
                        App_ResetUndo
                        App_UpdateWindowTitle
                    ELSE
                        App_State.statusText = "Open failed: " + BitmapFont_GetErrorText(singleFont.lastError)
                        _MESSAGEBOX EDITOR_APP_NAME, "Failed to open " + Pathname_GetFileName(filePath) + _CHR_CR + BitmapFont_GetErrorText(singleFont.lastError), "error"
                        BitmapFont_Free singleFont
                    END IF
                ELSE
                    App_BeginOpenFont filePath, minS, maxS, maxIdx, isScalable
                END IF
                EXIT SUB
            ELSEIF ext <> ".fnt" THEN
                _MESSAGEBOX EDITOR_APP_NAME, "No supported sizes found via _LOADFONT for:" + _CHR_CR + Pathname_GetFileName(filePath), "error"
                EXIT SUB
            END IF
    END SELECT

    ' Any other extension (or raw .fnt fallback) is validated and loaded as a raw VGA ROM dump
    IF NOT App_ConfirmDiscardOrQuit THEN EXIT SUB

    DIM loadedFont AS BitmapFont
    IF BitmapFont_LoadRaw(loadedFont, filePath) THEN
        IF loadedFont.glyphW < EDITOR_GLYPH_W_MIN _ORELSE loadedFont.glyphW > EDITOR_GLYPH_W_MAX _ORELSE loadedFont.glyphH < EDITOR_GLYPH_H_MIN _ORELSE loadedFont.glyphH > EDITOR_GLYPH_H_MAX THEN
            DIM badDims AS STRING: badDims = _TOSTR$(loadedFont.glyphW) + "x" + _TOSTR$(loadedFont.glyphH)
            App_State.statusText = "Unsupported glyph size " + badDims + " (editor supports 3x4..32x64)"
            _MESSAGEBOX EDITOR_APP_NAME, "Cannot open " + Pathname_GetFileName(filePath) + _CHR_CR + "Glyph size " + badDims + " is outside the editor range (3x4..32x64).", "error"
            BitmapFont_Free loadedFont
            EXIT SUB
        END IF

        BitmapFont_Clone loadedFont, App_State.activeFont
        BitmapFont_Free loadedFont
        App_State.fontPath = filePath
        App_State.isDirty = _FALSE
        App_State.saveFormat = EDITOR_SAVE_NONE
        App_State.cursorX = 0
        App_State.cursorY = 0
        App_State.statusText = "Opened: " + Pathname_GetFileName(filePath)
        App_ResetUndo
        App_UpdateWindowTitle
    ELSE
        App_State.statusText = "Open failed: " + BitmapFont_GetErrorText(loadedFont.lastError)
        _MESSAGEBOX EDITOR_APP_NAME, "Failed to open " + Pathname_GetFileName(filePath) + _CHR_CR + BitmapFont_GetErrorText(loadedFont.lastError), "error"
        BitmapFont_Free loadedFont
    END IF
END SUB

''' @brief Opens the Open Bitmap Atlas modal preloaded with the given image file.
''' @param filePath Path to the atlas image file.
SUB App_BeginOpenAtlas (filePath AS STRING)
    SHARED App_State AS Editor_State

    IF App_State.srcAtlasImg < _INVALID_IMAGE THEN
        _FREEIMAGE App_State.srcAtlasImg
        App_State.srcAtlasImg = 0
    END IF

    DIM img AS LONG: img = _LOADIMAGE(filePath, 32)
    IF img >= _INVALID_IMAGE THEN
        _MESSAGEBOX EDITOR_APP_NAME, "Failed to load atlas image: " + Pathname_GetFileName(filePath), "error"
        EXIT SUB
    END IF

    ' Record true opacity of the unscaled image so SXBR2/3/4 corner alpha never confuses BG: Auto
    DIM origHasAlpha AS _BYTE: origHasAlpha = _FALSE
    DIM srcMem AS _MEM: srcMem = _MEMIMAGE(img)
    IF srcMem.SIZE > 0 THEN
        DIM totalPx AS _INTEGER64: totalPx = _WIDTH(img)
        totalPx = totalPx * _HEIGHT(img)
        DIM pxIdx AS _INTEGER64
        DIM pxCol AS _UNSIGNED LONG
        FOR pxIdx = 0 TO totalPx - 1
            _MEMGET srcMem, srcMem.OFFSET + pxIdx * 4, pxCol
            IF _ALPHA32(pxCol) < 255 THEN
                origHasAlpha = _TRUE
                EXIT FOR
            END IF
        NEXT pxIdx
        _MEMFREE srcMem
    END IF

    App_State.srcAtlasImg = img
    App_State.impPath = filePath
    App_State.impOrigHasAlpha = origHasAlpha
    App_State.impOpts.gridCols = 0
    App_State.impOpts.gridRows = 0
    App_State.impOpts.cellOffsetX = 0
    App_State.impOpts.cellOffsetY = 0
    App_State.impOpts.cellPadX = 0
    App_State.impOpts.cellPadY = 0
    App_State.impOpts.firstGlyph = 0
    App_State.impOpts.bgMode = BITMAPFONT_BG_AUTO
    App_State.impOpts.threshold = BITMAPFONT_DEFAULT_THRESHOLD
    App_State.impOpts.invertPolarity = _FALSE
    App_State.impOpts.scaler = BITMAPFONT_SCALER_NONE
    App_State.impNeedsReloadImg = _FALSE
    App_State.impNeedsRefresh = _TRUE
    App_State.modalId = EDITOR_MODAL_OPEN_ATLAS
END SUB

''' @brief Opens the Open Font (_LOADFONT) modal for a multi-size or multi-index font file.
''' @param filePath Path to the font file.
''' @param minS Minimum supported pixel height for face 0.
''' @param maxS Maximum supported pixel height for face 0.
''' @param maxIdx Highest valid 0-based face index.
''' @param isScalable _TRUE for outline/scalable fonts.
SUB App_BeginOpenFont (filePath AS STRING, minS AS LONG, maxS AS LONG, maxIdx AS LONG, isScalable AS _BYTE)
    SHARED App_State AS Editor_State

    IF NOT isScalable _ANDALSO (minS > EDITOR_GLYPH_H_MAX _ORELSE maxS < EDITOR_GLYPH_H_MIN) THEN
        _MESSAGEBOX EDITOR_APP_NAME, "Font size range " + _TOSTR$(minS) + ".." + _TOSTR$(maxS) + " px is outside the editor range (height 4..64).", "error"
        EXIT SUB
    END IF

    App_State.impPath = filePath
    App_State.lfMinSize = minS
    App_State.lfMaxSize = maxS
    App_State.lfMaxIndex = maxIdx
    App_State.lfOpts.fontIndex = 0
    App_State.lfOpts.threshold = BITMAPFONT_DEFAULT_THRESHOLD
    App_State.lfOpts.clipToAscender = _FALSE

    IF isScalable THEN
        App_State.lfOpts.requestedHeight = 16
    ELSE
        App_State.lfOpts.requestedHeight = _CLAMP(minS, EDITOR_GLYPH_H_MIN, EDITOR_GLYPH_H_MAX)
    END IF

    App_State.lfNeedsRefresh = _TRUE
    App_State.modalId = EDITOR_MODAL_OPEN_FONT
END SUB

''' @brief Maps a lowercase image extension (with leading dot) to an atlas format index (1..6), or 0 if not lossless.
''' @param ext Lowercase file extension including leading dot.
''' @return 1=PNG, 2=BMP, 3=GIF, 4=QOI, 5=TGA, 6=WEBP, or 0 if unsupported/lossy.
FUNCTION App_ExtToAtlasFmtIdx (ext AS STRING) AS LONG
    SELECT CASE LCASE$(ext)
        CASE ".png": App_ExtToAtlasFmtIdx = 1
        CASE ".bmp": App_ExtToAtlasFmtIdx = 2
        CASE ".gif": App_ExtToAtlasFmtIdx = 3
        CASE ".qoi": App_ExtToAtlasFmtIdx = 4
        CASE ".tga": App_ExtToAtlasFmtIdx = 5
        CASE ".webp": App_ExtToAtlasFmtIdx = 6
    END SELECT
END FUNCTION

''' @brief Saves directly in place when the current file format is lossless, otherwise routes to Save As...
SUB App_Save ()
    SHARED App_State AS Editor_State

    IF NOT App_State.activeFont.isValid THEN EXIT SUB

    IF LEN(App_State.fontPath) = 0 _ORELSE App_State.saveFormat = EDITOR_SAVE_NONE THEN
        App_SaveAs
        EXIT SUB
    END IF

    SELECT CASE App_State.saveFormat
        CASE EDITOR_SAVE_PSF1
            IF App_State.activeFont.glyphW = BITMAPFONT_PSF1_WIDTH _ANDALSO App_State.activeFont.glyphH >= BITMAPFONT_PSF1_HEIGHT_MIN _ANDALSO App_State.activeFont.glyphH <= BITMAPFONT_PSF1_HEIGHT_MAX _ANDALSO App_State.activeFont.meta.isPSF1Mode0 THEN
                App_SavePSF1Path App_State.fontPath
            ELSE
                App_SaveAs
            END IF
        CASE EDITOR_SAVE_BDF
            App_SaveBDFPath App_State.fontPath
        CASE EDITOR_SAVE_ATLAS
            DIM bgCol AS _UNSIGNED LONG
            IF App_State.saveAtlasTransparent _ANDALSO App_State.saveAtlasFmt <> "BMP" THEN
                bgCol = &H00000000~&
            ELSE
                bgCol = &HFF000000~&
            END IF
            IF BitmapFont_SaveAtlasImage(App_State.activeFont, App_State.fontPath, App_State.saveAtlasFmt, App_State.saveAtlasCols, &HFFFFFFFF~&, bgCol, App_State.saveAtlasScale, _TRUE) THEN
                App_State.isDirty = _FALSE
                App_State.statusText = "Saved " + App_State.saveAtlasFmt + " atlas: " + Pathname_GetFileName(App_State.fontPath)
                App_UpdateWindowTitle
            ELSE
                App_State.statusText = "Save failed: " + BitmapFont_GetErrorText(App_State.activeFont.lastError)
                _MESSAGEBOX EDITOR_APP_NAME, "Failed to save atlas:" + _CHR_CR + BitmapFont_GetErrorText(App_State.activeFont.lastError), "error"
            END IF
        CASE ELSE
            App_SaveAs
    END SELECT
END SUB

''' @brief Returns the best default save extension for the active font (.psf when 8 x 1..255, otherwise .bdf).
''' @return ".psf" or ".bdf".
FUNCTION App_GetBestSaveExt () AS STRING
    SHARED App_State AS Editor_State

    IF App_State.activeFont.glyphW = BITMAPFONT_PSF1_WIDTH _ANDALSO App_State.activeFont.glyphH >= BITMAPFONT_PSF1_HEIGHT_MIN _ANDALSO App_State.activeFont.glyphH <= BITMAPFONT_PSF1_HEIGHT_MAX THEN
        App_GetBestSaveExt = ".psf"
    ELSE
        App_GetBestSaveExt = ".bdf"
    END IF
END FUNCTION

''' @brief Computes a safe default file path for Save As..., never suggesting non-saveable extensions such as .ttf.
''' @return Suggested file path with a supported lossless extension (.psf, .bdf, or current lossless atlas format).
FUNCTION App_GetDefaultSavePath () AS STRING
    SHARED App_State AS Editor_State

    DIM bestExt AS STRING: bestExt = App_GetBestSaveExt
    IF LEN(App_State.fontPath) = 0 THEN
        App_GetDefaultSavePath = "untitled" + bestExt
        EXIT FUNCTION
    END IF

    DIM curExt AS STRING: curExt = LCASE$(Pathname_GetFileExtension(App_State.fontPath))
    SELECT CASE App_State.saveFormat
        CASE EDITOR_SAVE_PSF1
            IF bestExt = ".psf" _ANDALSO curExt = ".psf" THEN
                App_GetDefaultSavePath = App_State.fontPath
            ELSE
                App_GetDefaultSavePath = Pathname_RemoveFileExtension(App_State.fontPath) + bestExt
            END IF
        CASE EDITOR_SAVE_BDF
            IF curExt = ".bdf" THEN
                App_GetDefaultSavePath = App_State.fontPath
            ELSE
                App_GetDefaultSavePath = Pathname_RemoveFileExtension(App_State.fontPath) + ".bdf"
            END IF
        CASE EDITOR_SAVE_ATLAS
            IF App_ExtToAtlasFmtIdx(curExt) > 0 THEN
                App_GetDefaultSavePath = App_State.fontPath
            ELSE
                App_GetDefaultSavePath = Pathname_RemoveFileExtension(App_State.fontPath) + bestExt
            END IF
        CASE ELSE
            App_GetDefaultSavePath = Pathname_RemoveFileExtension(App_State.fontPath) + bestExt
    END SELECT
END FUNCTION

''' @brief Prompts for a destination file path and dispatches to PSF1, BDF 2.1, or lossless atlas saving by extension.
SUB App_SaveAs ()
    SHARED App_State AS Editor_State

    IF NOT App_State.activeFont.isValid THEN EXIT SUB

    DIM bestExt AS STRING: bestExt = App_GetBestSaveExt
    DIM defaultPath AS STRING: defaultPath = App_GetDefaultSavePath
    DIM targetPath AS STRING: targetPath = _SAVEFILEDIALOG$(EDITOR_APP_NAME + ": Save Font As", defaultPath, APP_SAVE_FILTER, "Font & Lossless Image Files")
    IF LEN(targetPath) = 0 THEN EXIT SUB

    DIM ext AS STRING: ext = LCASE$(Pathname_GetFileExtension(targetPath))
    IF LEN(ext) = 0 THEN
        targetPath = targetPath + bestExt
        ext = bestExt
    END IF

    SELECT CASE ext
        CASE ".psf"
            App_SavePSF1Path targetPath
        CASE ".bdf"
            App_SaveBDFPath targetPath
        CASE ELSE
            DIM fmtIdx AS LONG: fmtIdx = App_ExtToAtlasFmtIdx(ext)
            IF fmtIdx > 0 THEN
                App_State.expPendingPath = targetPath
                App_State.expFmtIdx = fmtIdx
                IF App_State.saveFormat = EDITOR_SAVE_ATLAS _ANDALSO App_State.saveAtlasCols > 0 THEN
                    App_State.expCols = App_State.saveAtlasCols
                    App_State.expScale = _MAX(1, App_State.saveAtlasScale)
                    App_State.expTransparent = App_State.saveAtlasTransparent
                END IF
                IF fmtIdx = 2 THEN App_State.expTransparent = _FALSE
                App_State.modalId = EDITOR_MODAL_SAVE_ATLAS
            ELSE
                _MESSAGEBOX EDITOR_APP_NAME, "Unsupported save format: " + ext + _CHR_CR + "Use .psf, .bdf, .png, .bmp, .gif, .qoi, .tga, or .webp.", "error"
            END IF
    END SELECT
END SUB

''' @brief Saves the active font as PSF1 to targetPath, opening the conversion modal when non-conforming.
''' @param targetPath Destination .psf file path.
SUB App_SavePSF1Path (targetPath AS STRING)
    SHARED App_State AS Editor_State

    IF App_State.activeFont.glyphW <> BITMAPFONT_PSF1_WIDTH _ORELSE App_State.activeFont.glyphH < BITMAPFONT_PSF1_HEIGHT_MIN _ORELSE App_State.activeFont.glyphH > BITMAPFONT_PSF1_HEIGHT_MAX THEN
        App_State.psfPendingPath = targetPath
        App_State.psfTargetH = _CLAMP(App_State.activeFont.glyphH, EDITOR_GLYPH_H_MIN, EDITOR_GLYPH_H_MAX)
        App_State.psfNeedsRefresh = _TRUE
        App_State.modalId = EDITOR_MODAL_SAVE_PSF1
        EXIT SUB
    END IF

    IF BitmapFont_SavePSF1(App_State.activeFont, targetPath, _TRUE) THEN
        App_State.fontPath = targetPath
        App_State.saveFormat = EDITOR_SAVE_PSF1
        App_State.activeFont.meta.isPSF1Mode0 = _TRUE
        App_State.isDirty = _FALSE
        App_State.statusText = "Saved PSF1: " + Pathname_GetFileName(targetPath)
        App_UpdateWindowTitle
    ELSE
        App_State.statusText = "Save failed: " + BitmapFont_GetErrorText(App_State.activeFont.lastError)
        _MESSAGEBOX EDITOR_APP_NAME, "Failed to save PSF1:" + _CHR_CR + BitmapFont_GetErrorText(App_State.activeFont.lastError), "error"
    END IF
END SUB

''' @brief Saves the active font in BDF 2.1 format (CP437-mapped) to targetPath.
''' @param targetPath Destination .bdf file path.
SUB App_SaveBDFPath (targetPath AS STRING)
    SHARED App_State AS Editor_State

    IF BitmapFont_SaveBDF(App_State.activeFont, targetPath, _STR_EMPTY, _TRUE) THEN
        App_State.fontPath = targetPath
        App_State.saveFormat = EDITOR_SAVE_BDF
        App_State.isDirty = _FALSE
        App_State.statusText = "Saved BDF: " + Pathname_GetFileName(targetPath)
        App_UpdateWindowTitle
    ELSE
        App_State.statusText = "Save failed: " + BitmapFont_GetErrorText(App_State.activeFont.lastError)
        _MESSAGEBOX EDITOR_APP_NAME, "Failed to save BDF:" + _CHR_CR + BitmapFont_GetErrorText(App_State.activeFont.lastError), "error"
    END IF
END SUB

''' @brief Executes confirmation logic for whichever modal dialog just returned a confirm code.
''' @param confirmCode Modal identifier constant (EDITOR_MODAL_*).
SUB App_HandleModalConfirm (confirmCode AS _BYTE)
    SHARED App_State AS Editor_State
    SHARED App_BrowserFiles() AS STRING

    SELECT CASE confirmCode
        CASE EDITOR_MODAL_NEW
            IF NOT App_ConfirmDiscardOrQuit THEN EXIT SUB
            IF BitmapFont_Create(App_State.activeFont, _CLAMP(App_State.newW, EDITOR_GLYPH_W_MIN, EDITOR_GLYPH_W_MAX), _CLAMP(App_State.newH, EDITOR_GLYPH_H_MIN, EDITOR_GLYPH_H_MAX)) THEN
                IF App_State.newFillBuiltin THEN
                    DIM g AS LONG
                    FOR g = 0 TO BITMAPFONT_GLYPH_COUNT - 1
                        BitmapFont_SetGlyphBuiltin App_State.activeFont, g
                    NEXT g
                END IF
                App_State.fontPath = _STR_EMPTY
                App_State.saveFormat = EDITOR_SAVE_NONE
                App_State.isDirty = _TRUE
                App_State.cursorX = 0
                App_State.cursorY = 0
                App_State.statusText = "Created " + _TOSTR$(App_State.newW) + "x" + _TOSTR$(App_State.newH) + " font"
                App_ResetUndo
                App_UpdateWindowTitle
            END IF
            App_State.modalId = EDITOR_MODAL_NONE

        CASE EDITOR_MODAL_OPEN_ATLAS
            IF App_State.impLastOk _ANDALSO App_ConfirmDiscardOrQuit THEN
                BitmapFont_Clone App_State.previewFont, App_State.activeFont
                App_State.fontPath = App_State.impPath
                App_State.isDirty = _FALSE
                DIM atlasExtIdx AS LONG: atlasExtIdx = App_ExtToAtlasFmtIdx(Pathname_GetFileExtension(App_State.impPath))
                IF atlasExtIdx > 0 THEN
                    App_State.saveFormat = EDITOR_SAVE_ATLAS
                    App_State.saveAtlasFmt = EditorUI_GetAtlasFormatName(atlasExtIdx)
                    App_State.saveAtlasCols = App_State.previewFont.meta.detectedCols
                    App_State.saveAtlasScale = 1
                    App_State.saveAtlasTransparent = (atlasExtIdx <> 2 _ANDALSO App_State.previewFont.meta.detectedBgColor = &H00000000~&)
                ELSE
                    App_State.saveFormat = EDITOR_SAVE_NONE
                END IF
                App_State.cursorX = 0
                App_State.cursorY = 0
                App_State.statusText = "Opened atlas: " + Pathname_GetFileName(App_State.impPath)
                App_ResetUndo
                App_UpdateWindowTitle
            END IF
            App_State.modalId = EDITOR_MODAL_NONE

        CASE EDITOR_MODAL_OPEN_FONT
            IF App_State.lfLastOk _ANDALSO App_ConfirmDiscardOrQuit THEN
                BitmapFont_Clone App_State.previewFont, App_State.activeFont
                App_State.fontPath = App_State.impPath
                App_State.saveFormat = EDITOR_SAVE_NONE
                App_State.isDirty = _FALSE
                App_State.cursorX = 0
                App_State.cursorY = 0
                App_State.statusText = "Opened font: " + Pathname_GetFileName(App_State.impPath)
                App_ResetUndo
                App_UpdateWindowTitle
            END IF
            App_State.modalId = EDITOR_MODAL_NONE

        CASE EDITOR_MODAL_SAVE_PSF1
            IF LEN(App_State.psfPendingPath) > 0 THEN
                IF BitmapFont_SavePSF1(App_State.previewFont, App_State.psfPendingPath, _TRUE) THEN
                    App_State.statusText = "Saved converted PSF1: " + Pathname_GetFileName(App_State.psfPendingPath)
                ELSE
                    _MESSAGEBOX EDITOR_APP_NAME, "Failed to save PSF1:" + _CHR_CR + BitmapFont_GetErrorText(App_State.previewFont.lastError), "error"
                END IF
            ELSE
                BitmapFont_Clone App_State.previewFont, App_State.activeFont
                App_State.isDirty = _TRUE
                App_State.cursorX = _CLAMP(App_State.cursorX, 0, App_State.activeFont.glyphW - 1)
                App_State.cursorY = _CLAMP(App_State.cursorY, 0, App_State.activeFont.glyphH - 1)
                App_PushUndoSnapshot
                App_UpdateWindowTitle
                App_State.statusText = "Converted active font to " + _TOSTR$(App_State.activeFont.glyphW) + "x" + _TOSTR$(App_State.activeFont.glyphH)
            END IF
            App_State.modalId = EDITOR_MODAL_NONE

        CASE EDITOR_MODAL_SAVE_ATLAS
            DIM fmtName AS STRING: fmtName = EditorUI_GetAtlasFormatName(App_State.expFmtIdx)
            DIM bgCol AS _UNSIGNED LONG
            IF App_State.expTransparent _ANDALSO App_State.expFmtIdx <> 2 THEN
                bgCol = &H00000000~&
            ELSE
                bgCol = &HFF000000~&
            END IF
            IF BitmapFont_SaveAtlasImage(App_State.activeFont, App_State.expPendingPath, fmtName, App_State.expCols, &HFFFFFFFF~&, bgCol, App_State.expScale, _TRUE) THEN
                App_State.fontPath = App_State.expPendingPath
                App_State.saveFormat = EDITOR_SAVE_ATLAS
                App_State.saveAtlasFmt = fmtName
                App_State.saveAtlasCols = App_State.expCols
                App_State.saveAtlasScale = App_State.expScale
                App_State.saveAtlasTransparent = App_State.expTransparent
                App_State.isDirty = _FALSE
                App_State.statusText = "Saved " + fmtName + " atlas: " + Pathname_GetFileName(App_State.expPendingPath)
                App_UpdateWindowTitle
            ELSE
                _MESSAGEBOX EDITOR_APP_NAME, "Failed to save atlas:" + _CHR_CR + BitmapFont_GetErrorText(App_State.activeFont.lastError), "error"
            END IF
            App_State.modalId = EDITOR_MODAL_NONE

        CASE EDITOR_MODAL_BROWSER
            IF App_State.browserSel >= 1 _ANDALSO App_State.browserSel <= App_State.browserCount THEN
                DIM chosen AS STRING: chosen = App_BrowserFiles(App_State.browserSel)
                App_State.modalId = EDITOR_MODAL_NONE
                App_OpenPathInteractive chosen
            END IF
    END SELECT
END SUB

''' @brief Scans fonts/ recursively once when opening the Font Browser modal (all files included).
SUB App_OpenBrowser ()
    SHARED App_State AS Editor_State
    SHARED App_BrowserFiles() AS STRING

    IF NOT App_State.browserScanned THEN
        IF _DIREXISTS("fonts") THEN
            REDIM App_BrowserFiles(1 TO 1) AS STRING
            App_State.browserCount = Pathname_BuildFileList("fonts", _STR_EMPTY, App_BrowserFiles())
            App_State.browserSel = _IIF(App_State.browserCount > 0, 1, 0)
            App_State.browserScroll = 1
            App_State.browserHScroll = 1
        ELSE
            App_State.browserCount = 0
        END IF
        App_State.browserScanned = _TRUE
    END IF

    App_State.modalId = EDITOR_MODAL_BROWSER
END SUB

''' @brief Polls standard keyboard shortcuts through TUI_Shortcut.
''' @return Action code (EDITOR_ACT_*), or EDITOR_ACT_NONE.
FUNCTION App_PollShortcuts () AS LONG
    SHARED App_State AS Editor_State

    ' Global application shortcuts
    IF TUI_Shortcut(ASC_UPPER_N, TUI_MOD_CTRL) THEN App_PollShortcuts = EDITOR_ACT_NEW: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_O, TUI_MOD_CTRL) THEN App_PollShortcuts = EDITOR_ACT_OPEN: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_B, TUI_MOD_CTRL) THEN App_PollShortcuts = EDITOR_ACT_BROWSE: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_Q, TUI_MOD_CTRL) THEN App_PollShortcuts = EDITOR_ACT_QUIT: EXIT FUNCTION
    IF TUI_Shortcut(TUI_KEY_F1, TUI_MOD_NONE) THEN App_PollShortcuts = EDITOR_ACT_ABOUT: EXIT FUNCTION

    IF NOT App_State.activeFont.isValid THEN EXIT FUNCTION

    ' Font-active standard shortcuts
    IF TUI_Shortcut(ASC_UPPER_S, TUI_MOD_CTRL OR TUI_MOD_SHIFT) THEN App_PollShortcuts = EDITOR_ACT_SAVE_AS: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_S, TUI_MOD_CTRL) THEN App_PollShortcuts = EDITOR_ACT_SAVE: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_R, TUI_MOD_CTRL) THEN App_PollShortcuts = EDITOR_ACT_RESIZE_CANVAS: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_Z, TUI_MOD_CTRL OR TUI_MOD_SHIFT) THEN App_PollShortcuts = EDITOR_ACT_REDO: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_Z, TUI_MOD_CTRL) THEN App_PollShortcuts = EDITOR_ACT_UNDO: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_Y, TUI_MOD_CTRL) THEN App_PollShortcuts = EDITOR_ACT_REDO: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_X, TUI_MOD_CTRL) THEN App_PollShortcuts = EDITOR_ACT_CUT: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_C, TUI_MOD_CTRL) THEN App_PollShortcuts = EDITOR_ACT_COPY: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_V, TUI_MOD_CTRL) THEN App_PollShortcuts = EDITOR_ACT_PASTE: EXIT FUNCTION
    IF TUI_Shortcut(TUI_KEY_F5, TUI_MOD_NONE) THEN App_PollShortcuts = EDITOR_ACT_PREVIEW: EXIT FUNCTION

    ' Shift+Arrow shifts active glyph; Shift+H/V draw guide lines
    IF TUI_Shortcut(TUI_KEY_LEFT, TUI_MOD_SHIFT) THEN App_PollShortcuts = EDITOR_ACT_SHIFT_L: EXIT FUNCTION
    IF TUI_Shortcut(TUI_KEY_RIGHT, TUI_MOD_SHIFT) THEN App_PollShortcuts = EDITOR_ACT_SHIFT_R: EXIT FUNCTION
    IF TUI_Shortcut(TUI_KEY_UP, TUI_MOD_SHIFT) THEN App_PollShortcuts = EDITOR_ACT_SHIFT_U: EXIT FUNCTION
    IF TUI_Shortcut(TUI_KEY_DOWN, TUI_MOD_SHIFT) THEN App_PollShortcuts = EDITOR_ACT_SHIFT_D: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_H, TUI_MOD_SHIFT) THEN App_PollShortcuts = EDITOR_ACT_LINE_H: EXIT FUNCTION
    IF TUI_Shortcut(ASC_UPPER_V, TUI_MOD_SHIFT) THEN App_PollShortcuts = EDITOR_ACT_LINE_V: EXIT FUNCTION

    ' Unmodified glyph editing & preview controls
    IF TUI_Shortcut(TUI_KEY_LEFT, TUI_MOD_NONE) THEN
        App_State.cursorX = (App_State.cursorX + App_State.activeFont.glyphW - 1) MOD App_State.activeFont.glyphW
    ELSEIF TUI_Shortcut(TUI_KEY_RIGHT, TUI_MOD_NONE) THEN
        App_State.cursorX = (App_State.cursorX + 1) MOD App_State.activeFont.glyphW
    ELSEIF TUI_Shortcut(TUI_KEY_UP, TUI_MOD_NONE) THEN
        App_State.cursorY = (App_State.cursorY + App_State.activeFont.glyphH - 1) MOD App_State.activeFont.glyphH
    ELSEIF TUI_Shortcut(TUI_KEY_DOWN, TUI_MOD_NONE) THEN
        App_State.cursorY = (App_State.cursorY + 1) MOD App_State.activeFont.glyphH
    ELSEIF TUI_Shortcut(TUI_KEY_SPACE, TUI_MOD_NONE) THEN
        BitmapFont_SetGlyphPixel App_State.activeFont, App_State.selectedGlyph, App_State.cursorX, App_State.cursorY, NOT BitmapFont_GetGlyphPixel(App_State.activeFont, App_State.selectedGlyph, App_State.cursorX, App_State.cursorY)
        App_State.isDirty = _TRUE
        App_PushUndoSnapshot
        App_UpdateWindowTitle
    ELSEIF TUI_Shortcut(TUI_KEY_DELETE, TUI_MOD_NONE) THEN
        App_PollShortcuts = EDITOR_ACT_CLEAR
    ELSEIF TUI_Shortcut(TUI_KEY_INSERT, TUI_MOD_NONE) THEN
        App_PollShortcuts = EDITOR_ACT_FILL
    ELSEIF TUI_Shortcut(ASC_UPPER_H, TUI_MOD_NONE) THEN
        App_PollShortcuts = EDITOR_ACT_FLIP_H
    ELSEIF TUI_Shortcut(ASC_UPPER_V, TUI_MOD_NONE) THEN
        App_PollShortcuts = EDITOR_ACT_FLIP_V
    ELSEIF TUI_Shortcut(ASC_UPPER_I, TUI_MOD_NONE) THEN
        App_PollShortcuts = EDITOR_ACT_INVERT
    ELSEIF TUI_Shortcut(ASC_1, TUI_MOD_NONE) THEN
        App_State.previewScale = 1
    ELSEIF TUI_Shortcut(ASC_2, TUI_MOD_NONE) THEN
        App_State.previewScale = 2
    ELSEIF TUI_Shortcut(ASC_3, TUI_MOD_NONE) THEN
        App_State.previewScale = 3
    ELSEIF TUI_Shortcut(_ASC_LEFTSQUAREBRACKET, TUI_MOD_NONE) THEN
        App_State.selectedGlyph = (App_State.selectedGlyph + 255) AND 255
    ELSEIF TUI_Shortcut(_ASC_RIGHTSQUAREBRACKET, TUI_MOD_NONE) THEN
        App_State.selectedGlyph = (App_State.selectedGlyph + 1) AND 255
    END IF
END FUNCTION

''' @brief Reports whether an action opens a blocking native OS dialog and should wait for a settled UI frame.
''' @param actionCode Action constant (EDITOR_ACT_*).
''' @return _TRUE when the action invokes _OPENFILEDIALOG$, _SAVEFILEDIALOG$, or _MESSAGEBOX.
FUNCTION App_IsBlockingAction (actionCode AS LONG) AS _BYTE
    SELECT CASE actionCode
        CASE EDITOR_ACT_OPEN, EDITOR_ACT_SAVE, EDITOR_ACT_SAVE_AS, EDITOR_ACT_QUIT
            App_IsBlockingAction = _TRUE
    END SELECT
END FUNCTION

''' @brief Dispatches a chosen editor action code against application state and BitmapFont.
''' @param actionCode Action constant (EDITOR_ACT_*).
''' @param shouldQuit Set to _TRUE when user confirms exit.
SUB App_ExecuteAction (actionCode AS LONG, shouldQuit AS _BYTE)
    SHARED App_State AS Editor_State

    DIM picked AS STRING
    DIM edited AS _BYTE

    SELECT CASE actionCode
        CASE EDITOR_ACT_OPEN
            picked = _OPENFILEDIALOG$(EDITOR_APP_NAME + ": Open", , APP_OPEN_FILTER, "Supported Fonts & Images")
            IF LEN(picked) > 0 THEN App_OpenPathInteractive picked

        CASE EDITOR_ACT_NEW
            App_State.modalId = EDITOR_MODAL_NEW

        CASE EDITOR_ACT_BROWSE
            App_OpenBrowser

        CASE EDITOR_ACT_SAVE
            App_Save

        CASE EDITOR_ACT_SAVE_AS
            App_SaveAs

        CASE EDITOR_ACT_PREVIEW
            IF App_State.activeFont.isValid THEN
                App_State.fullPreviewScrollX = 1
                App_State.fullPreviewScrollY = 1
                App_State.modalId = EDITOR_MODAL_PREVIEW
            END IF

        CASE EDITOR_ACT_ABOUT
            App_State.modalId = EDITOR_MODAL_ABOUT

        CASE EDITOR_ACT_RESIZE_CANVAS
            IF App_State.activeFont.isValid THEN
                App_State.psfPendingPath = _STR_EMPTY
                App_State.psfTargetH = _CLAMP(App_State.activeFont.glyphH, EDITOR_GLYPH_H_MIN, EDITOR_GLYPH_H_MAX)
                App_State.psfNeedsRefresh = _TRUE
                App_State.modalId = EDITOR_MODAL_SAVE_PSF1
            END IF

        CASE EDITOR_ACT_QUIT
            IF App_ConfirmDiscardOrQuit THEN shouldQuit = _TRUE

        CASE EDITOR_ACT_UNDO
            IF App_State.undoPos > 1 THEN
                App_State.undoPos = App_State.undoPos - 1
                App_RestoreUndoSnapshot App_State.undoPos
                App_State.statusText = "Undo"
            END IF

        CASE EDITOR_ACT_REDO
            IF App_State.undoPos < App_State.undoCount THEN
                App_State.undoPos = App_State.undoPos + 1
                App_RestoreUndoSnapshot App_State.undoPos
                App_State.statusText = "Redo"
            END IF

        CASE EDITOR_ACT_COPY
            IF App_State.activeFont.isValid THEN
                App_State.glyphClipboard = BitmapFont_GetGlyphBitmap(App_State.activeFont, App_State.selectedGlyph)
                App_State.glyphClipboardW = App_State.activeFont.glyphW
                App_State.glyphClipboardH = App_State.activeFont.glyphH
                App_State.statusText = "Copied glyph #" + _TOSTR$(App_State.selectedGlyph)
            END IF

        CASE EDITOR_ACT_CUT
            IF App_State.activeFont.isValid THEN
                App_State.glyphClipboard = BitmapFont_GetGlyphBitmap(App_State.activeFont, App_State.selectedGlyph)
                App_State.glyphClipboardW = App_State.activeFont.glyphW
                App_State.glyphClipboardH = App_State.activeFont.glyphH
                BitmapFont_ClearGlyph App_State.activeFont, App_State.selectedGlyph
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_PASTE
            IF App_State.activeFont.isValid _ANDALSO App_State.glyphClipboardW = App_State.activeFont.glyphW _ANDALSO App_State.glyphClipboardH = App_State.activeFont.glyphH THEN
                BitmapFont_SetGlyphBitmap App_State.activeFont, App_State.selectedGlyph, App_State.glyphClipboard
                edited = _TRUE
            ELSEIF App_State.activeFont.isValid THEN
                App_State.statusText = "Clipboard size mismatch"
            END IF

        CASE EDITOR_ACT_CLEAR
            IF App_State.activeFont.isValid THEN
                BitmapFont_ClearGlyph App_State.activeFont, App_State.selectedGlyph
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_FILL
            IF App_State.activeFont.isValid THEN
                BitmapFont_FillGlyph App_State.activeFont, App_State.selectedGlyph
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_INVERT
            IF App_State.activeFont.isValid THEN
                BitmapFont_InvertGlyph App_State.activeFont, App_State.selectedGlyph
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_FLIP_H
            IF App_State.activeFont.isValid THEN
                BitmapFont_FlipGlyphH App_State.activeFont, App_State.selectedGlyph
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_FLIP_V
            IF App_State.activeFont.isValid THEN
                BitmapFont_FlipGlyphV App_State.activeFont, App_State.selectedGlyph
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_SHIFT_L
            IF App_State.activeFont.isValid THEN
                BitmapFont_ShiftGlyph App_State.activeFont, App_State.selectedGlyph, -1, 0, App_State.wrapShift
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_SHIFT_R
            IF App_State.activeFont.isValid THEN
                BitmapFont_ShiftGlyph App_State.activeFont, App_State.selectedGlyph, 1, 0, App_State.wrapShift
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_SHIFT_U
            IF App_State.activeFont.isValid THEN
                BitmapFont_ShiftGlyph App_State.activeFont, App_State.selectedGlyph, 0, -1, App_State.wrapShift
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_SHIFT_D
            IF App_State.activeFont.isValid THEN
                BitmapFont_ShiftGlyph App_State.activeFont, App_State.selectedGlyph, 0, 1, App_State.wrapShift
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_LINE_H
            IF App_State.activeFont.isValid THEN
                BitmapFont_DrawGlyphLineH App_State.activeFont, App_State.selectedGlyph, App_State.cursorY, _TRUE
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_LINE_V
            IF App_State.activeFont.isValid THEN
                BitmapFont_DrawGlyphLineV App_State.activeFont, App_State.selectedGlyph, App_State.cursorX, _TRUE
                edited = _TRUE
            END IF

        CASE EDITOR_ACT_BUILTIN_GLYPH
            IF App_State.activeFont.isValid THEN
                BitmapFont_SetGlyphBuiltin App_State.activeFont, App_State.selectedGlyph
                edited = _TRUE
            END IF
    END SELECT

    IF edited THEN
        App_State.isDirty = _TRUE
        App_PushUndoSnapshot
        App_UpdateWindowTitle
    END IF
END SUB
