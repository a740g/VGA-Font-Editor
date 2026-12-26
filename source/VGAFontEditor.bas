'-----------------------------------------------------------------------------------------------------------------------
' VGA font editor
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
$VERSIONINFO:FILEVERSION#=4,2,4,0
$VERSIONINFO:PRODUCTVERSION#=4,2,4,0
$EXEICON:'./VGAFontEditor.ico'

$RESIZE:SMOOTH

$COLOR:32

'$INCLUDE:'ANSIPrint.bm'
'$INCLUDE:'Asc.bm'
'$INCLUDE:'Bounds2f.bm'
'$INCLUDE:'File.bm'
'$INCLUDE:'Input.bm'
'$INCLUDE:'Math.bm'
'$INCLUDE:'Pathname.bm'
'$INCLUDE:'PSF1.bm'
'$INCLUDE:'String.bm'
'$INCLUDE:'Time.bm'
'$INCLUDE:'TUI.bm'
'$INCLUDE:'Vector2f.bm'

CONST __APP_NAME = "VGA Font Editor"

' Program events
CONST __APP_EVENT_NONE%% = 0%%
CONST __APP_EVENT_QUIT%% = 1%%
CONST __APP_EVENT_COMMAND%% = 2%%
CONST __APP_EVENT_NEW%% = 3%%
CONST __APP_EVENT_LOAD%% = 4%%
CONST __APP_EVENT_CHOOSE%% = 5%%
CONST __APP_EVENT_EDIT%% = 6%%
CONST __APP_EVENT_PREVIEW%% = 7%%
CONST __APP_EVENT_SAVE%% = 8%%
CONST __APP_EVENT_IMPORT%% = 9%%

' Font metric limits
CONST __APP_FONT_HEIGHT_MIN& = 8&
CONST __APP_FONT_HEIGHT_MAX& = 32&

' Screen properties
CONST __APP_SCREEN_WIDTH& = 640&
CONST __APP_SCREEN_HEIGHT& = 480&

' Frame rate
CONST __APP_UPDATES_PER_SECOND& = 60&

' Selector blink interval in milliseconds
CONST __APP_BLINK_MS~&& = 300~&&

TYPE __App_Vector3f
    x AS SINGLE
    y AS SINGLE
    z AS SINGLE
END TYPE

TYPE __App_StateData
    fontFile AS STRING ' font file path currently open
    fontCharacter AS _UNSIGNED _BYTE ' glyph currently being edited
    fontChanged AS _BYTE ' whether the active font has unsaved changes
    glyphClipboard AS STRING ' clipboard holding a single glyph bitmap
END TYPE

DIM __App_State AS __App_StateData

CHDIR _STARTDIR$ ' change to the directory specified by the environment

SCREEN _NEWIMAGE(__APP_SCREEN_WIDTH, __APP_SCREEN_HEIGHT, 32) ' switch to graphics mode
_ALLOWFULLSCREEN _SQUAREPIXELS , _SMOOTH ' allow fullscreen with Alt+Enter
_CONTROLCHR OFF ' turn off control characters
__App_SetWindowTitle ' set app title

RANDOMIZE TIMER ' seed randomizer

DIM nextEvent AS _BYTE: nextEvent = __APP_EVENT_COMMAND ' start with command-line handling

' Event loop
DO
    SELECT CASE nextEvent
        CASE __APP_EVENT_COMMAND
            nextEvent = __App_OnCommandLine

        CASE __APP_EVENT_NEW
            nextEvent = __App_OnNewFont

        CASE __APP_EVENT_IMPORT
            nextEvent = __App_OnImportAtlas

        CASE __APP_EVENT_LOAD
            nextEvent = __App_OnLoadFont

        CASE __APP_EVENT_SAVE
            nextEvent = __App_OnSaveFont

        CASE __APP_EVENT_CHOOSE
            nextEvent = __App_OnChooseCharacter

        CASE __APP_EVENT_EDIT
            nextEvent = __App_OnEditCharacter

        CASE __APP_EVENT_PREVIEW
            nextEvent = __App_OnShowPreview

        CASE __APP_EVENT_QUIT
            IF __App_State.fontChanged THEN
                ' Attempt to save pending changes
                nextEvent = __App_OnSaveFont

                ' Confirm quit
                IF _MESSAGEBOX(__APP_NAME, "Are you sure you want to quit?", "yesno", "question") = 1 THEN
                    EXIT DO
                END IF
            ELSE
                EXIT DO
            END IF

        CASE ELSE
            nextEvent = __App_RunWelcomeScreen
    END SELECT
LOOP

SYSTEM

''' @brief Displays the animated welcome screen and menu until the user selects an action.
''' @return Next program event code.
FUNCTION __App_RunWelcomeScreen () AS _BYTE
    CONST __APP_LOGO_DATA = _
        "eJyVV91t4zAMfi/QCfKi28Cpk/Yho2SAAgd4N0fr0LZWOYmk+CPZMU4BKomkyI9/knt5DtPnR7BjvjzH" + _
        "4XH7mWJe/DxuwxT+Z/THnX7Lvj7GPEcAuDzFSiFnNiA1n4ZMW/IqS0IdyFhUKSC/cGIsqk4woJFJDpEZ" + _
        "D6HlMgRwg2CYg/5kPfv5YUXEyXGctiwwqqsr8joiVAKpSzgaIuvVs3K8WkeTX1ONNSNw22vH3THS0XaR" + _
        "7MPznoHfssQOCtjxgBL63gshlLBcfZx7ElSKg6xja/hefmW/96AXrGfx5k1uCIUNHmPYw+hFoBB8/RdN" + _
        "XRO32FvfUPHwsKAOKqRNxqFPzL9jMu428h2B8N19bzY+3cvMx2y9B1Unvnhtazh1TxJ25E2e7ta3vPgm" + _
        "KIH+Yingwl4YQpTZK2qNNJDOUPCR72kTi6tBgtdGGXkOm8VFYhiSAzQUkWPjebo5KMZn465d+rsUWh3H" + _
        "kZFQvLOPpFEisfLlobnna3LBwfVTRVhg42DVwK2NxG36/fuHTFo0zVujiRn0Zq5QysFhSk0sKh+ZbFlO" + _
        "EHUTuZ3nxZos7fA1cTNgC9TdWiWTFzEp2TRvnLH1yJy4mNXcpNliLxedAD8geydEkBiHhs9GeZTn+dJ/" + _
        "6dSx8DfHooPvEnzKeXO0lg1+C1w1S6jRPm1s4swb/IiAmOrACLFys6LHpjedEya2B/yLziVOL/KSY72F" + _
        "RIpJngzThWRCdXUB4QrWAEHcAwowm1KLrfEK7X0ikrOrH4gxvrL2Jf+ylRhSDyBHqUQ2YHmndJ4OJURY" + _
        "0pIJdNT5ymIOldlYK67YXIQxW0lTNIXKtJJlieVht5IYUUNhSmgShTX7S20HOktXHZi8zCGTTJrmNss+" + _
        "zyGEpqxU9CAIZDsCoSvZiJiTF3/SVw1BXq4QeRXn2lBsBDtF2yPOvaGKYzF9Cfwe53yGQEvKLGhgIdkN" + _
        "F40a00KFtG9Uy940UpBOKrsFI99AAC5q7uq+Z41H9uaKr1d1H2+/18s7Dnqu7uU9Tj72kfFgZQP/kBTl" + _
        "cTRjr5G6DnozIv+79A8QGpjU"
    CONST __APP_LOGO_SIZE& = 3737&
    CONST __APP_STAR_COUNT& = 1024&
    CONST __APP_SCREEN_HALF_WIDTH! = __APP_SCREEN_WIDTH / 2!
    CONST __APP_SCREEN_HALF_HEIGHT! = __APP_SCREEN_HEIGHT / 2!

    ' Save the current destination and print mode
    DIM oldDest AS LONG: oldDest = _DEST
    DIM oldPrintMode AS LONG: oldPrintMode = _PRINTMODE

    ' Allocate some extra height to avoid scrolling while rendering ANSI art
    DIM canvasImg AS LONG: canvasImg = _NEWIMAGE(80 * PSF1_FONT_WIDTH, 31 * 16, 32)

    ' Render the ANSI logo
    _DEST canvasImg
    ANSIPrint_Print _INFLATE$(_BASE64DECODE$(__APP_LOGO_DATA), __APP_LOGO_SIZE)

    ' Capture rendered image to another image
    DIM ansiImg AS LONG: ansiImg = _NEWIMAGE(80 * PSF1_FONT_WIDTH, 30 * 16, 32)
    _PUTIMAGE (0, 0), canvasImg, ansiImg ' excess height gets clipped
    _CLEARCOLOR Black, ansiImg ' treat black pixels as transparent

    ' Render the menu
    CLS , _RGBA32(255, 255, 255, 102) ' translucent white background
    _PRINTMODE _KEEPBACKGROUND
    COLOR , Black
    COLOR Lime: PRINT "F1";: COLOR LightGray: PRINT " ............";: COLOR Yellow: PRINT " LOAD"
    COLOR Lime: PRINT "F2";: COLOR LightGray: PRINT " .............";: COLOR Yellow: PRINT " NEW"
    COLOR Lime: PRINT "F3";: COLOR LightGray: PRINT " ..........";: COLOR Yellow: PRINT " IMPORT"
    COLOR Lime: PRINT "ENTER";: COLOR LightGray: PRINT " .......";: COLOR Yellow: PRINT " CHOOSE"
    COLOR Lime: PRINT "ESC";: COLOR LightGray: PRINT " ...........";: COLOR Yellow: PRINT " QUIT"

    ' Capture the rendered menu image
    DIM menuImg AS LONG: menuImg = _NEWIMAGE(20 * PSF1_FONT_WIDTH, 5 * 16, 32)
    _PUTIMAGE (0, 0), canvasImg, menuImg ' excess height gets clipped

    ' Restore print mode and destination
    SELECT CASE oldPrintMode
        CASE 1
            _PRINTMODE _KEEPBACKGROUND
        CASE 2
            _PRINTMODE _ONLYBACKGROUND
        CASE ELSE
            _PRINTMODE _FILLBACKGROUND
    END SELECT
    _DEST oldDest
    _FREEIMAGE canvasImg

    DIM starPos(1 TO __APP_STAR_COUNT) AS __App_Vector3f
    DIM starColor(1 TO __APP_STAR_COUNT) AS _UNSIGNED LONG
    DIM starAngle(1 TO __APP_STAR_COUNT) AS SINGLE
    DIM AS LONG i, keyCode
    DIM nextEvent AS _BYTE

    FOR i = 1 TO __APP_STAR_COUNT
        starPos(i).x = -1! ' triggers initialization on first frame
    NEXT i

    DO
        CLS , Black

        FOR i = 1 TO __APP_STAR_COUNT
            IF starPos(i).x < 0 _ORELSE starPos(i).x >= __APP_SCREEN_WIDTH _ORELSE starPos(i).y < 0 _ORELSE starPos(i).y >= __APP_SCREEN_HEIGHT THEN
                starPos(i).x = Math_GetRandomBetween(0, __APP_SCREEN_WIDTH - 1)
                starPos(i).y = Math_GetRandomBetween(0, __APP_SCREEN_HEIGHT - 1)
                starPos(i).z = 4096!
                starColor(i) = _RGB32(Math_GetRandomBetween(64, 255), Math_GetRandomBetween(64, 255), Math_GetRandomBetween(64, 255))
            END IF

            PSET (starPos(i).x, starPos(i).y), starColor(i)

            starPos(i).z = starPos(i).z + 0.5!
            starAngle(i) = starAngle(i) + 0.005!
            DIM zScale AS SINGLE: zScale = starPos(i).z / 4096!
            starPos(i).x = ((starPos(i).x - __APP_SCREEN_HALF_WIDTH) * zScale) + __APP_SCREEN_HALF_WIDTH + COS(starAngle(i) * 0.5!)
            starPos(i).y = ((starPos(i).y - __APP_SCREEN_HALF_HEIGHT) * zScale) + __APP_SCREEN_HALF_HEIGHT + SIN(starAngle(i) * 1.5!)
        NEXT i

        _PUTIMAGE (0, 0), ansiImg
        _PUTIMAGE (__APP_SCREEN_HALF_WIDTH - _WIDTH(menuImg) \ 2, __APP_SCREEN_HALF_HEIGHT - _HEIGHT(menuImg) \ 2), menuImg

        _LIMIT __APP_UPDATES_PER_SECOND
        _DISPLAY

        keyCode = _KEYHIT

        SELECT CASE keyCode
            CASE _KEY_F1
                nextEvent = __APP_EVENT_LOAD

            CASE _KEY_F2
                nextEvent = __APP_EVENT_NEW

            CASE _KEY_F3
                nextEvent = __APP_EVENT_IMPORT

            CASE _KEY_ENTER
                IF PSF1_GetFontHeight > 0 THEN nextEvent = __APP_EVENT_CHOOSE

            CASE _KEY_ESC
                nextEvent = __APP_EVENT_QUIT

            CASE ELSE
                nextEvent = __APP_EVENT_NONE
        END SELECT

        IF _EXIT > 0 THEN nextEvent = __APP_EVENT_QUIT
    LOOP WHILE nextEvent = __APP_EVENT_NONE

    _AUTODISPLAY

    _FREEIMAGE menuImg
    _FREEIMAGE ansiImg

    __App_RunWelcomeScreen = nextEvent
END FUNCTION

''' @brief Prompts for a font height and initializes a new unsaved font.
''' @return Next program event code.
FUNCTION __App_OnNewFont () AS _BYTE
    SHARED __App_State AS __App_StateData

    DIM fontHeight AS LONG

    ' Attempt to save pending changes first
    __App_OnNewFont = __App_OnSaveFont

    fontHeight = VAL(_INPUTBOX$(__APP_NAME, "Enter new font height in pixels (8 - 32):", STR$(fontHeight)))

    IF fontHeight < __APP_FONT_HEIGHT_MIN _ORELSE fontHeight > __APP_FONT_HEIGHT_MAX THEN
        IF PSF1_GetFontHeight <= 0 THEN
            __App_OnNewFont = __APP_EVENT_NONE
        ELSE
            _MESSAGEBOX __APP_NAME, "Enter a valid font height!", "error"
        END IF

        EXIT FUNCTION
    END IF

    __App_State.fontFile = _STR_EMPTY
    __App_State.fontChanged = _TRUE
    PSF1_SetFontHeight fontHeight
    __App_ResizeClipboard
    __App_SetWindowTitle
END FUNCTION

''' @brief Imports a font from a raw 256-glyph VGA ROM font dump.
''' @param fileName Path to the raw font file.
''' @return _TRUE if imported successfully, otherwise _FALSE.
FUNCTION __App_ImportRaw (fileName AS STRING) AS _BYTE
    SHARED __App_State AS __App_StateData

    DIM buffer AS STRING: buffer = File_Load(fileName)

    ' Set the font data (performs basic size check and updates font height)
    IF NOT PSF1_SetFont(buffer) THEN EXIT FUNCTION

    __App_ResizeClipboard
    __App_State.fontFile = _STR_EMPTY
    __App_State.fontChanged = _TRUE
    __App_SetWindowTitle

    __App_ImportRaw = _TRUE
END FUNCTION

''' @brief Prompts for an image atlas or raw ROM font dump and imports it into the editor.
''' @return Next program event code.
FUNCTION __App_OnImportAtlas () AS _BYTE
    SHARED __App_State AS __App_StateData

    ' Attempt to save pending changes first
    __App_OnImportAtlas = __App_OnSaveFont

    DIM imageFileName AS STRING: imageFileName = _OPENFILEDIALOG$(__APP_NAME + ": Import")
    IF LEN(imageFileName) = 0 THEN
        IF PSF1_GetFontHeight <= 0 THEN __App_OnImportAtlas = __APP_EVENT_NONE
        EXIT FUNCTION
    END IF

    DIM sourceImg AS LONG: sourceImg = _LOADIMAGE(imageFileName, 256) ' load as 8bpp image
    IF sourceImg >= -1 THEN
        ' Loading as an image failed; fall back to raw ROM font import
        IF NOT __App_ImportRaw(imageFileName) THEN
            _MESSAGEBOX __APP_NAME, "Failed to load image / raw font dump: " + imageFileName, "error"
        END IF

        IF PSF1_GetFontHeight <= 0 THEN __App_OnImportAtlas = __APP_EVENT_NONE
        EXIT FUNCTION
    END IF

    ' Calculate the optimal font height (font width is always 8)
    DIM fontHeight AS LONG: fontHeight = (_HEIGHT(sourceImg) * PSF1_FONT_WIDTH) / _WIDTH(sourceImg)

    ' Assume a 16 x 16 glyph atlas
    DIM glyphsW AS LONG: glyphsW = 16
    DIM glyphsH AS LONG: glyphsH = 16

    ' Retry as a 32 x 8 glyph atlas if height is out of range
    IF fontHeight < __APP_FONT_HEIGHT_MIN _ORELSE fontHeight > __APP_FONT_HEIGHT_MAX THEN
        glyphsW = 32
        glyphsH = 8
        fontHeight = (_HEIGHT(sourceImg) * PSF1_FONT_WIDTH * glyphsW) / (_WIDTH(sourceImg) * glyphsH)

        IF fontHeight < __APP_FONT_HEIGHT_MIN _ORELSE fontHeight > __APP_FONT_HEIGHT_MAX THEN
            _MESSAGEBOX __APP_NAME, "Font height" + STR$(fontHeight) + " not supported!", "error"
            _FREEIMAGE sourceImg
            IF PSF1_GetFontHeight <= 0 THEN __App_OnImportAtlas = __APP_EVENT_NONE
            EXIT FUNCTION
        END IF
    END IF

    ' Create the normalized atlas to sample from
    DIM atlasImg AS LONG: atlasImg = _NEWIMAGE(PSF1_FONT_WIDTH * glyphsW, fontHeight * glyphsH, 256)
    IF atlasImg >= -1 THEN
        _MESSAGEBOX __APP_NAME, "Failed to create font atlas image!", "error"
        _FREEIMAGE sourceImg
        IF PSF1_GetFontHeight <= 0 THEN __App_OnImportAtlas = __APP_EVENT_NONE
        EXIT FUNCTION
    END IF

    DIM oldSource AS LONG: oldSource = _SOURCE

    ' Treat the bottom-right pixel color as the transparent color key
    _SOURCE sourceImg
    _CLEARCOLOR POINT(_WIDTH(sourceImg) - 1, _HEIGHT(sourceImg) - 1), sourceImg

    _PUTIMAGE , sourceImg, atlasImg

    PSF1_SetFontHeight fontHeight
    __App_ResizeClipboard

    _SOURCE atlasImg

    ' Copy all 256 glyphs
    DIM AS LONG charIdx, startX, startY, x, y
    FOR charIdx = 0 TO 255
        startX = (charIdx MOD glyphsW) * PSF1_FONT_WIDTH
        startY = (charIdx \ glyphsW) * fontHeight
        FOR y = 0 TO fontHeight - 1
            FOR x = 0 TO PSF1_FONT_WIDTH - 1
                PSF1_SetGlyphPixel charIdx, x, y, POINT(startX + x, startY + y) <> 0
            NEXT x
        NEXT y
    NEXT charIdx

    _SOURCE oldSource
    _FREEIMAGE atlasImg
    _FREEIMAGE sourceImg

    __App_State.fontFile = _STR_EMPTY
    __App_State.fontChanged = _TRUE
    __App_SetWindowTitle
END FUNCTION

''' @brief Processes command-line arguments passed at startup.
''' @return Next program event code.
FUNCTION __App_OnCommandLine () AS _BYTE
    SHARED __App_State AS __App_StateData

    __App_OnCommandLine = __APP_EVENT_NONE

    ' Show help if requested
    IF COMMAND$(1) = "/?" _ORELSE COMMAND$(1) = "-?" THEN
        _MESSAGEBOX __APP_NAME, __APP_NAME + _CHR_CR + "Syntax: EDITFONT [fontfile.psf]" _
            + _CHR_CR + "    /?: Shows this message" _
            + STRING$(2, _ASC_CR) + "Copyright (c) 2026 Samuel Gomes" _
            + STRING$(2, _ASC_CR) + "https://github.com/a740g/", "info"
        __App_OnCommandLine = __APP_EVENT_QUIT
        EXIT FUNCTION
    END IF

    ' Fetch the file name from the command line
    __App_State.fontFile = COMMAND$(1)

    IF LEN(__App_State.fontFile) <> 0 THEN
        IF _FILEEXISTS(__App_State.fontFile) THEN
            DIM psfFont AS PSF1
            IF PSF1_LoadFontFromFile(__App_State.fontFile, psfFont) THEN
                PSF1_SetCurrentFont psfFont
                __App_ResizeClipboard
                __App_SetWindowTitle
            ELSE
                _MESSAGEBOX __APP_NAME, "Failed to load " + __App_State.fontFile + "!", "error"
                __App_State.fontFile = _STR_EMPTY
            END IF
        ELSE
            __App_OnCommandLine = __App_OnNewFont
        END IF
    END IF
END FUNCTION

''' @brief Prompts for a PSF1 font file and loads it into the editor.
''' @return Next program event code.
FUNCTION __App_OnLoadFont () AS _BYTE
    SHARED __App_State AS __App_StateData

    ' Attempt to save pending changes first
    __App_OnLoadFont = __App_OnSaveFont

    DIM selectedFile AS STRING: selectedFile = _OPENFILEDIALOG$(__APP_NAME + ": Open", , "*.psf|*.PSF|*.Psf", "PC Screen Font files")

    ' Exit if user canceled
    IF LEN(selectedFile) = 0 THEN
        IF PSF1_GetFontHeight <= 0 THEN __App_OnLoadFont = __APP_EVENT_NONE
        EXIT FUNCTION
    END IF

    DIM psfFont AS PSF1
    IF PSF1_LoadFontFromFile(selectedFile, psfFont) THEN
        PSF1_SetCurrentFont psfFont
        __App_ResizeClipboard
        __App_State.fontFile = selectedFile
        __App_State.fontChanged = _FALSE
        __App_SetWindowTitle
    ELSE
        _MESSAGEBOX __APP_NAME, "Failed to load " + selectedFile + "!", "error"
        __App_OnLoadFont = __APP_EVENT_NONE
    END IF
END FUNCTION

''' @brief Saves the active font if it has unsaved modifications.
''' @return Next program event code.
FUNCTION __App_OnSaveFont () AS _BYTE
    SHARED __App_State AS __App_StateData

    __App_OnSaveFont = __APP_EVENT_CHOOSE

    IF __App_State.fontChanged THEN
        IF LEN(__App_State.fontFile) = 0 THEN
            IF _MESSAGEBOX(__APP_NAME, "Do you want to save the new font?", "yesno", "question") = 0 THEN EXIT FUNCTION

            DIM selectedFile AS STRING: selectedFile = _SAVEFILEDIALOG$(__APP_NAME + ": Save", , "*.psf|*.PSF|*.Psf", "Font files")
            IF LEN(selectedFile) = 0 THEN EXIT FUNCTION

            __App_State.fontFile = selectedFile
        ELSE
            IF _MESSAGEBOX(__APP_NAME, "Font " + __App_State.fontFile + " has changed. Save it now?", "yesno", "question") = 0 THEN EXIT FUNCTION
        END IF

        IF PSF1_SaveFont(__App_State.fontFile) THEN
            __App_State.fontChanged = _FALSE
            __App_SetWindowTitle
        ELSE
            _MESSAGEBOX __APP_NAME, "Failed to save " + __App_State.fontFile + "!", "error"
        END IF
    END IF
END FUNCTION

''' @brief Runs the 256-glyph character selector screen.
''' @return Next program event code.
FUNCTION __App_OnChooseCharacter () AS _BYTE
    SHARED __App_State AS __App_StateData

    STATIC AS LONG charCol, charRow
    DIM lastTick AS _UNSIGNED _INTEGER64, blinkState AS _BYTE

    lastTick = Time_GetMilliseconds

    CLS , Black

    ' Controls panel
    COLOR Aqua, Navy
    __App_DrawTextBox 43, 1, 80, 30, "Controls"
    COLOR , Navy
    LOCATE 3, 47: COLOR Lime: PRINT "Left Arrow";: COLOR DimGray: PRINT " ......... ";: COLOR White: PRINT "Move left";
    LOCATE 5, 47: COLOR Lime: PRINT "Right Arrow";: COLOR DimGray: PRINT " ....... ";: COLOR White: PRINT "Move right";
    LOCATE 7, 47: COLOR Lime: PRINT "Up Arrow";: COLOR DimGray: PRINT " ............. ";: COLOR White: PRINT "Move up";
    LOCATE 9, 47: COLOR Lime: PRINT "Down Arrow";: COLOR DimGray: PRINT " ......... ";: COLOR White: PRINT "Move down";
    LOCATE 11, 47: COLOR Lime: PRINT "Mouse Pointer";: COLOR DimGray: PRINT " ......... ";: COLOR White: PRINT "Select";
    LOCATE 13, 47: COLOR Lime: PRINT "Left Button";: COLOR DimGray: PRINT " ... ";: COLOR White: PRINT "Edit character";
    LOCATE 15, 47: COLOR Lime: PRINT "Right Button";: COLOR DimGray: PRINT " .. ";: COLOR White: PRINT "Edit character";
    LOCATE 17, 47: COLOR Lime: PRINT "Enter";: COLOR DimGray: PRINT " ......... ";: COLOR White: PRINT "Edit character";
    LOCATE 19, 47: COLOR Lime: PRINT "F1";: COLOR DimGray: PRINT " ................. ";: COLOR White: PRINT "Load font";
    LOCATE 21, 47: COLOR Lime: PRINT "F2";: COLOR DimGray: PRINT " .................. ";: COLOR White: PRINT "New font";
    LOCATE 23, 47: COLOR Lime: PRINT "F9";: COLOR DimGray: PRINT " ................. ";: COLOR White: PRINT "Save font";
    LOCATE 25, 47: COLOR Lime: PRINT "F5";: COLOR DimGray: PRINT " .............. ";: COLOR White: PRINT "Show preview";
    LOCATE 27, 47: COLOR Lime: PRINT "Escape";: COLOR DimGray: PRINT " ............. ";: COLOR White: PRINT "Main menu";

    ' Character grid panel
    COLOR White, DimGray
    __App_DrawTextBox 1, 1, 42, 30, "Select a character to edit"

    DIM AS LONG x, y

    COLOR Yellow, Navy
    FOR y = 0 TO 7
        FOR x = 0 TO 31
            PSF1_DrawCharacter 32 * y + x, 9 + x * (PSF1_GetFontWidth + 2), 32 + y * (PSF1_GetFontHeight + 2)
        NEXT x
    NEXT y

    DIM keyCode AS LONG

    __App_ClearInput

    DO
        IF _MOUSEINPUT THEN
            IF __App_GetMouseOverCharPosition(x, y) THEN
                __App_DrawCharSelector charCol, charRow, DimGray
                charCol = x
                charRow = y
                __App_DrawCharSelector charCol, charRow, White

                IF _MOUSEBUTTON(1) _ORELSE _MOUSEBUTTON(2) THEN
                    __App_State.fontCharacter = 32 * charRow + charCol
                    __App_OnChooseCharacter = __APP_EVENT_EDIT
                    EXIT DO
                END IF
            END IF
        ELSE
            _LIMIT __APP_UPDATES_PER_SECOND
        END IF

        keyCode = _KEYHIT

        SELECT CASE keyCode
            CASE _KEY_LEFT
                __App_DrawCharSelector charCol, charRow, DimGray
                charCol = charCol - 1
                IF charCol < 0 THEN charCol = 31
                __App_DrawCharSelector charCol, charRow, White

            CASE _KEY_RIGHT
                __App_DrawCharSelector charCol, charRow, DimGray
                charCol = charCol + 1
                IF charCol > 31 THEN charCol = 0
                __App_DrawCharSelector charCol, charRow, White

            CASE _KEY_UP
                __App_DrawCharSelector charCol, charRow, DimGray
                charRow = charRow - 1
                IF charRow < 0 THEN charRow = 7
                __App_DrawCharSelector charCol, charRow, White

            CASE _KEY_DOWN
                __App_DrawCharSelector charCol, charRow, DimGray
                charRow = charRow + 1
                IF charRow > 7 THEN charRow = 0
                __App_DrawCharSelector charCol, charRow, White

            CASE _KEY_ENTER
                __App_State.fontCharacter = 32 * charRow + charCol
                __App_OnChooseCharacter = __APP_EVENT_EDIT
                EXIT DO

            CASE _KEY_F9
                __App_OnChooseCharacter = __APP_EVENT_SAVE
                EXIT DO

            CASE _KEY_F1
                __App_OnChooseCharacter = __APP_EVENT_LOAD
                EXIT DO

            CASE _KEY_F2
                __App_OnChooseCharacter = __APP_EVENT_NEW
                EXIT DO

            CASE _KEY_F5
                __App_OnChooseCharacter = __APP_EVENT_PREVIEW
                EXIT DO

            CASE _KEY_ESC
                __App_OnChooseCharacter = __APP_EVENT_NONE
                EXIT DO

            CASE ELSE
                IF Time_GetMilliseconds - lastTick > __APP_BLINK_MS THEN
                    lastTick = Time_GetMilliseconds
                    blinkState = NOT blinkState

                    IF blinkState THEN
                        __App_DrawCharSelector charCol, charRow, White
                    ELSE
                        __App_DrawCharSelector charCol, charRow, DimGray
                    END IF
                END IF
        END SELECT

        IF _EXIT > 0 THEN
            __App_OnChooseCharacter = __APP_EVENT_QUIT
            EXIT DO
        END IF
    LOOP
END FUNCTION

''' @brief Runs the interactive bitmap editor for the currently selected glyph.
''' @return Next program event code.
FUNCTION __App_OnEditCharacter () AS _BYTE
    SHARED __App_State AS __App_StateData

    DIM lastTick AS _UNSIGNED _INTEGER64, blinkState AS _BYTE

    lastTick = Time_GetMilliseconds

    CLS , Black

    ' Controls panel
    COLOR Aqua, Navy
    __App_DrawTextBox 43, 1, 80, 30, "Controls"
    COLOR , Navy
    LOCATE 4, 47: COLOR Lime: PRINT "Left Arrow";: COLOR DimGray: PRINT " ......... ";: COLOR White: PRINT "Move left"
    LOCATE 5, 47: COLOR Lime: PRINT "Right Arrow";: COLOR DimGray: PRINT " ....... ";: COLOR White: PRINT "Move right"
    LOCATE 6, 47: COLOR Lime: PRINT "Up Arrow";: COLOR DimGray: PRINT " ............. ";: COLOR White: PRINT "Move up"
    LOCATE 7, 47: COLOR Lime: PRINT "Down Arrow";: COLOR DimGray: PRINT " ......... ";: COLOR White: PRINT "Move down"
    LOCATE 8, 47: COLOR Lime: PRINT "Mouse Pointer";: COLOR DimGray: PRINT " ......... ";: COLOR White: PRINT "Select"
    LOCATE 9, 47: COLOR Lime: PRINT "Left Button";: COLOR DimGray: PRINT " ......... ";: COLOR White: PRINT "Pixel on"
    LOCATE 10, 47: COLOR Lime: PRINT "Right Button";: COLOR DimGray: PRINT " ....... ";: COLOR White: PRINT "Pixel off"
    LOCATE 11, 47: COLOR Lime: PRINT "Spacebar";: COLOR DimGray: PRINT " ........ ";: COLOR White: PRINT "Toggle pixel"
    LOCATE 12, 47: COLOR Lime: PRINT "Delete";: COLOR DimGray: PRINT " ................. ";: COLOR White: PRINT "Clear"
    LOCATE 13, 47: COLOR Lime: PRINT "Insert";: COLOR DimGray: PRINT " .................. ";: COLOR White: PRINT "Fill"
    LOCATE 14, 47: COLOR Lime: PRINT "X";: COLOR DimGray: PRINT " ........................ ";: COLOR White: PRINT "Cut"
    LOCATE 15, 47: COLOR Lime: PRINT "C";: COLOR DimGray: PRINT " ....................... ";: COLOR White: PRINT "Copy"
    LOCATE 16, 47: COLOR Lime: PRINT "P";: COLOR DimGray: PRINT " ...................... ";: COLOR White: PRINT "Paste"
    LOCATE 17, 47: COLOR Lime: PRINT "H";: COLOR DimGray: PRINT " ............ ";: COLOR White: PRINT "Flip horizontal"
    LOCATE 18, 47: COLOR Lime: PRINT "V";: COLOR DimGray: PRINT " .............. ";: COLOR White: PRINT "Flip vertical"
    LOCATE 19, 47: COLOR Lime: PRINT "I";: COLOR DimGray: PRINT " ..................... ";: COLOR White: PRINT "Invert"
    LOCATE 20, 47: COLOR Lime: PRINT "A";: COLOR DimGray: PRINT " ............ ";: COLOR White: PRINT "Horizontal line"
    LOCATE 21, 47: COLOR Lime: PRINT "W";: COLOR DimGray: PRINT " .............. ";: COLOR White: PRINT "Vertical line"
    LOCATE 22, 47: COLOR Lime: PRINT "Home";: COLOR DimGray: PRINT " .............. ";: COLOR White: PRINT "Slide left"
    LOCATE 23, 47: COLOR Lime: PRINT "End";: COLOR DimGray: PRINT " .............. ";: COLOR White: PRINT "Slide right"
    LOCATE 24, 47: COLOR Lime: PRINT "Page Up";: COLOR DimGray: PRINT " ............. ";: COLOR White: PRINT "Slide up"
    LOCATE 25, 47: COLOR Lime: PRINT "Page Down";: COLOR DimGray: PRINT " ......... ";: COLOR White: PRINT "Slide down"
    LOCATE 26, 47: COLOR Lime: PRINT "Enter";: COLOR DimGray: PRINT " .......... ";: COLOR White: PRINT "Save & return"
    LOCATE 27, 47: COLOR Lime: PRINT "Escape";: COLOR DimGray: PRINT " ....... ";: COLOR White: PRINT "Cancel & return"

    ' Editor panel
    COLOR White, DimGray
    __App_DrawTextBox 1, 1, 42, 30, _TRIM$(STR$(__App_State.fontCharacter) + ": " + CHR$(__App_State.fontCharacter))
    LOCATE 2, 27: COLOR Navy, Yellow: PRINT "Demonstration:";

    ' Save a copy of the original glyph bitmap for cancel/revert
    DIM savedBitmap AS STRING: savedBitmap = PSF1_GetGlyphBitmap(__App_State.fontCharacter)

    __App_DrawCharBitmap __App_State.fontCharacter
    __App_DrawDemo

    DIM AS LONG cellCol, cellRow, x, y, keyCode
    DIM buffer AS STRING, scanLine AS _UNSIGNED _BYTE

    __App_ClearInput

    DO
        IF _MOUSEINPUT THEN
            IF __App_GetMouseOverCellPosition(x, y) THEN
                __App_DrawCellSelector cellCol, cellRow, DimGray
                cellCol = x
                cellRow = y
                __App_DrawCellSelector cellCol, cellRow, White

                IF _MOUSEBUTTON(1) THEN
                    __App_State.fontChanged = _TRUE
                    PSF1_SetGlyphPixel __App_State.fontCharacter, cellCol, cellRow, _TRUE
                    __App_DrawCharBit __App_State.fontCharacter, cellCol, cellRow
                    __App_DrawDemo
                ELSEIF _MOUSEBUTTON(2) THEN
                    __App_State.fontChanged = _TRUE
                    PSF1_SetGlyphPixel __App_State.fontCharacter, cellCol, cellRow, _FALSE
                    __App_DrawCharBit __App_State.fontCharacter, cellCol, cellRow
                    __App_DrawDemo
                END IF
            END IF
        ELSE
            _LIMIT __APP_UPDATES_PER_SECOND
        END IF

        keyCode = _KEYHIT

        SELECT CASE keyCode
            CASE _KEY_LEFT ' Move left
                __App_DrawCellSelector cellCol, cellRow, DimGray
                cellCol = cellCol - 1
                IF cellCol < 0 THEN cellCol = PSF1_GetFontWidth - 1
                __App_DrawCellSelector cellCol, cellRow, White

            CASE _KEY_RIGHT ' Move right
                __App_DrawCellSelector cellCol, cellRow, DimGray
                cellCol = cellCol + 1
                IF cellCol >= PSF1_GetFontWidth THEN cellCol = 0
                __App_DrawCellSelector cellCol, cellRow, White

            CASE _KEY_UP ' Move up
                __App_DrawCellSelector cellCol, cellRow, DimGray
                cellRow = cellRow - 1
                IF cellRow < 0 THEN cellRow = PSF1_GetFontHeight - 1
                __App_DrawCellSelector cellCol, cellRow, White

            CASE _KEY_DOWN ' Move down
                __App_DrawCellSelector cellCol, cellRow, DimGray
                cellRow = cellRow + 1
                IF cellRow >= PSF1_GetFontHeight THEN cellRow = 0
                __App_DrawCellSelector cellCol, cellRow, White

            CASE INPUT_KEY_SPACE ' Toggle pixel
                __App_State.fontChanged = _TRUE
                PSF1_SetGlyphPixel __App_State.fontCharacter, cellCol, cellRow, NOT PSF1_GetGlyphPixel(__App_State.fontCharacter, cellCol, cellRow)
                __App_DrawCharBit __App_State.fontCharacter, cellCol, cellRow
                __App_DrawDemo

            CASE _KEY_DELETE ' Clear bitmap
                __App_State.fontChanged = _TRUE
                PSF1_SetGlyphBitmap __App_State.fontCharacter, STRING$(PSF1_GetFontHeight, _ASC_NUL)
                __App_DrawCharBitmap __App_State.fontCharacter
                __App_DrawDemo

            CASE _KEY_INSERT ' Fill bitmap
                __App_State.fontChanged = _TRUE
                PSF1_SetGlyphBitmap __App_State.fontCharacter, STRING$(PSF1_GetFontHeight, 255)
                __App_DrawCharBitmap __App_State.fontCharacter
                __App_DrawDemo

            CASE INPUT_KEY_LOWER_X, INPUT_KEY_UPPER_X ' Cut
                __App_State.fontChanged = _TRUE
                __App_State.glyphClipboard = PSF1_GetGlyphBitmap(__App_State.fontCharacter)
                PSF1_SetGlyphBitmap __App_State.fontCharacter, STRING$(PSF1_GetFontHeight, _ASC_NUL)
                __App_DrawCharBitmap __App_State.fontCharacter
                __App_DrawDemo

            CASE INPUT_KEY_LOWER_C, INPUT_KEY_UPPER_C ' Copy
                __App_State.glyphClipboard = PSF1_GetGlyphBitmap(__App_State.fontCharacter)

            CASE INPUT_KEY_LOWER_P, INPUT_KEY_UPPER_P ' Paste
                __App_State.fontChanged = _TRUE
                PSF1_SetGlyphBitmap __App_State.fontCharacter, __App_State.glyphClipboard
                __App_DrawCharBitmap __App_State.fontCharacter
                __App_DrawDemo

            CASE INPUT_KEY_LOWER_H, INPUT_KEY_UPPER_H ' Horizontal flip
                __App_State.fontChanged = _TRUE
                buffer = PSF1_GetGlyphBitmap(__App_State.fontCharacter)
                FOR y = 1 TO PSF1_GetFontHeight
                    ASC(buffer, y) = Math_ReverseBitsByte(ASC(buffer, y))
                NEXT y
                PSF1_SetGlyphBitmap __App_State.fontCharacter, buffer
                __App_DrawCharBitmap __App_State.fontCharacter
                __App_DrawDemo

            CASE INPUT_KEY_LOWER_V, INPUT_KEY_UPPER_V ' Vertical flip
                __App_State.fontChanged = _TRUE
                PSF1_SetGlyphBitmap __App_State.fontCharacter, String_Reverse(PSF1_GetGlyphBitmap(__App_State.fontCharacter))
                __App_DrawCharBitmap __App_State.fontCharacter
                __App_DrawDemo

            CASE INPUT_KEY_LOWER_I, INPUT_KEY_UPPER_I ' Invert
                __App_State.fontChanged = _TRUE
                buffer = PSF1_GetGlyphBitmap(__App_State.fontCharacter)
                FOR y = 1 TO PSF1_GetFontHeight
                    ASC(buffer, y) = 255 - ASC(buffer, y)
                NEXT y
                PSF1_SetGlyphBitmap __App_State.fontCharacter, buffer
                __App_DrawCharBitmap __App_State.fontCharacter
                __App_DrawDemo

            CASE INPUT_KEY_LOWER_A, INPUT_KEY_UPPER_A ' Horizontal line
                __App_State.fontChanged = _TRUE
                buffer = PSF1_GetGlyphBitmap(__App_State.fontCharacter)
                ASC(buffer, cellRow + 1) = 255
                PSF1_SetGlyphBitmap __App_State.fontCharacter, buffer
                __App_DrawCharBitmap __App_State.fontCharacter
                __App_DrawDemo

            CASE INPUT_KEY_LOWER_W, INPUT_KEY_UPPER_W ' Vertical line
                __App_State.fontChanged = _TRUE
                FOR y = 0 TO PSF1_GetFontHeight - 1
                    PSF1_SetGlyphPixel __App_State.fontCharacter, cellCol, y, _TRUE
                NEXT y
                __App_DrawCharBitmap __App_State.fontCharacter
                __App_DrawDemo

            CASE _KEY_HOME ' Slide left
                __App_State.fontChanged = _TRUE
                buffer = PSF1_GetGlyphBitmap(__App_State.fontCharacter)
                FOR y = 1 TO PSF1_GetFontHeight
                    scanLine = ASC(buffer, y)
                    ASC(buffer, y) = _ROL(scanLine, 1)
                NEXT y
                PSF1_SetGlyphBitmap __App_State.fontCharacter, buffer
                __App_DrawCharBitmap __App_State.fontCharacter
                __App_DrawDemo

            CASE _KEY_END ' Slide right
                __App_State.fontChanged = _TRUE
                buffer = PSF1_GetGlyphBitmap(__App_State.fontCharacter)
                FOR y = 1 TO PSF1_GetFontHeight
                    scanLine = ASC(buffer, y)
                    ASC(buffer, y) = _ROR(scanLine, 1)
                NEXT y
                PSF1_SetGlyphBitmap __App_State.fontCharacter, buffer
                __App_DrawCharBitmap __App_State.fontCharacter
                __App_DrawDemo

            CASE _KEY_PAGEUP ' Slide up
                __App_State.fontChanged = _TRUE
                buffer = PSF1_GetGlyphBitmap(__App_State.fontCharacter)
                scanLine = ASC(buffer, 1)
                FOR y = 1 TO PSF1_GetFontHeight - 1
                    ASC(buffer, y) = ASC(buffer, y + 1)
                NEXT y
                ASC(buffer, PSF1_GetFontHeight) = scanLine
                PSF1_SetGlyphBitmap __App_State.fontCharacter, buffer
                __App_DrawCharBitmap __App_State.fontCharacter
                __App_DrawDemo

            CASE _KEY_PAGEDOWN ' Slide down
                __App_State.fontChanged = _TRUE
                buffer = PSF1_GetGlyphBitmap(__App_State.fontCharacter)
                scanLine = ASC(buffer, PSF1_GetFontHeight)
                FOR y = PSF1_GetFontHeight - 1 TO 1 STEP -1
                    ASC(buffer, y + 1) = ASC(buffer, y)
                NEXT y
                ASC(buffer, 1) = scanLine
                PSF1_SetGlyphBitmap __App_State.fontCharacter, buffer
                __App_DrawCharBitmap __App_State.fontCharacter
                __App_DrawDemo

            CASE _KEY_ENTER ' Save & return
                __App_OnEditCharacter = __APP_EVENT_CHOOSE
                EXIT DO

            CASE _KEY_ESC ' Cancel & return
                PSF1_SetGlyphBitmap __App_State.fontCharacter, savedBitmap
                __App_OnEditCharacter = __APP_EVENT_CHOOSE
                EXIT DO

            CASE ELSE
                IF Time_GetMilliseconds - lastTick > __APP_BLINK_MS THEN
                    lastTick = Time_GetMilliseconds
                    blinkState = NOT blinkState

                    IF blinkState THEN
                        __App_DrawCellSelector cellCol, cellRow, White
                        IF __App_State.fontChanged THEN __App_SetWindowTitle
                    ELSE
                        __App_DrawCellSelector cellCol, cellRow, DimGray
                    END IF
                END IF
        END SELECT

        IF _EXIT > 0 THEN
            __App_OnEditCharacter = __APP_EVENT_QUIT
            EXIT DO
        END IF
    LOOP
END FUNCTION

''' @brief Renders a sample text preview using the active font and waits for user input.
''' @return Next program event code.
FUNCTION __App_OnShowPreview () AS _BYTE
    CLS , Black

    __App_ClearInput

    COLOR Aqua, Navy
    __App_DrawTextBox 1, 1, 80, 30, "Preview"

    COLOR White, Navy
    PSF1_DrawString "This Fox has a longing for grapes:", PSF1_GetFontWidth * 2, PSF1_GetFontHeight * 3
    PSF1_DrawString "He jumps, but the bunch still escapes.", PSF1_GetFontWidth * 2, PSF1_GetFontHeight * 4
    PSF1_DrawString "So he goes away sour;", PSF1_GetFontWidth * 2, PSF1_GetFontHeight * 5
    PSF1_DrawString "And, 'tis said, to this hour", PSF1_GetFontWidth * 2, PSF1_GetFontHeight * 6
    PSF1_DrawString "Declares that he's no taste for grapes.", PSF1_GetFontWidth * 2, PSF1_GetFontHeight * 7
    PSF1_DrawString "     /\                   ,'|", PSF1_GetFontWidth * 45, PSF1_GetFontHeight * 3
    PSF1_DrawString " o--'O `.                /  /", PSF1_GetFontWidth * 45, PSF1_GetFontHeight * 4
    PSF1_DrawString "  `--.   `-----------._,' ,'", PSF1_GetFontWidth * 45, PSF1_GetFontHeight * 5
    PSF1_DrawString "      \              ,---'", PSF1_GetFontWidth * 45, PSF1_GetFontHeight * 6
    PSF1_DrawString "       ) )    _,--(  |", PSF1_GetFontWidth * 45, PSF1_GetFontHeight * 7
    PSF1_DrawString "      /,^.---'     )/\\", PSF1_GetFontWidth * 45, PSF1_GetFontHeight * 8
    PSF1_DrawString "     ((   \\      ((  \\", PSF1_GetFontWidth * 45, PSF1_GetFontHeight * 9
    PSF1_DrawString "      \)   \)      \) (/", PSF1_GetFontWidth * 45, PSF1_GetFontHeight * 10

    __App_WaitInput

    IF _EXIT > 0 THEN __App_OnShowPreview = __APP_EVENT_QUIT ELSE __App_OnShowPreview = __APP_EVENT_CHOOSE
END FUNCTION

''' @brief Updates the application window title based on the active file and dirty flag.
SUB __App_SetWindowTitle ()
    $CHECKING:OFF
    SHARED __App_State AS __App_StateData

    DIM windowTitle AS STRING

    IF LEN(__App_State.fontFile) <> 0 THEN
        windowTitle = Pathname_GetFileName(__App_State.fontFile)
    ELSEIF __App_State.fontChanged _ANDALSO LEN(__App_State.fontFile) = 0 THEN
        windowTitle = "UNTITLED"
    END IF

    IF __App_State.fontChanged THEN windowTitle = windowTitle + "*"

    windowTitle = _IIF(LEN(windowTitle), windowTitle + " - " + __APP_NAME, __APP_NAME + _CHR_SPACE + _OS$)

    _TITLE windowTitle
    $CHECKING:ON
END SUB

''' @brief Resizes the glyph clipboard buffer to match the active font height.
SUB __App_ResizeClipboard ()
    SHARED __App_State AS __App_StateData

    __App_State.glyphClipboard = LEFT$(__App_State.glyphClipboard + STRING$(PSF1_GetFontHeight, _ASC_NUL), PSF1_GetFontHeight)
END SUB

''' @brief Tests whether the mouse cursor lies over a glyph in the character selector grid.
''' @param mouseCol Receives the hovered glyph column (0 to 31) on hit.
''' @param mouseRow Receives the hovered glyph row (0 to 7) on hit.
''' @return _TRUE when hovering a glyph cell, otherwise _FALSE.
FUNCTION __App_GetMouseOverCharPosition (mouseCol AS LONG, mouseRow AS LONG) AS _BYTE
    $CHECKING:OFF
    DIM AS LONG x, y, fontW, fontH
    fontW = PSF1_GetFontWidth
    fontH = PSF1_GetFontHeight
    FOR y = 0 TO 7
        FOR x = 0 TO 31
            IF __App_PointInRect(_MOUSEX, _MOUSEY, 8 + x * (fontW + 2), 31 + y * (fontH + 2), 9 + fontW + x * (fontW + 2), 32 + fontH + y * (fontH + 2)) THEN
                mouseCol = x
                mouseRow = y
                __App_GetMouseOverCharPosition = _TRUE
                EXIT FUNCTION
            END IF
        NEXT x
    NEXT y
    $CHECKING:ON
END FUNCTION

''' @brief Draws the selection rectangle around a glyph in the character selector grid.
''' @param charCol Glyph column (0 to 31).
''' @param charRow Glyph row (0 to 7).
''' @param borderColor Outline color.
SUB __App_DrawCharSelector (charCol AS LONG, charRow AS LONG, borderColor AS _UNSIGNED LONG)
    $CHECKING:OFF
    DIM fontW AS LONG: fontW = PSF1_GetFontWidth
    DIM fontH AS LONG: fontH = PSF1_GetFontHeight
    LINE (8 + charCol * (fontW + 2), 31 + charRow * (fontH + 2))-(9 + fontW + charCol * (fontW + 2), 32 + fontH + charRow * (fontH + 2)), borderColor, B
    $CHECKING:ON
END SUB

''' @brief Tests whether the mouse cursor lies over a pixel cell in the glyph editor grid.
''' @param mouseCol Receives the hovered pixel column on hit.
''' @param mouseRow Receives the hovered pixel row on hit.
''' @return _TRUE when hovering a pixel cell, otherwise _FALSE.
FUNCTION __App_GetMouseOverCellPosition (mouseCol AS LONG, mouseRow AS LONG) AS _BYTE
    $CHECKING:OFF
    DIM AS LONG x, y, fontW, fontH, offsetX, offsetY
    fontW = PSF1_GetFontWidth
    fontH = PSF1_GetFontHeight
    y = 0
    WHILE y < fontH
        offsetY = y * 14
        x = 0
        WHILE x < fontW
            offsetX = x * 14
            IF __App_PointInRect(_MOUSEX, _MOUSEY, 8 + offsetX, 19 + offsetY, 22 + offsetX, 33 + offsetY) THEN
                mouseCol = x
                mouseRow = y
                __App_GetMouseOverCellPosition = _TRUE
                EXIT FUNCTION
            END IF
            x = x + 1
        WEND
        y = y + 1
    WEND
    $CHECKING:ON
END FUNCTION

''' @brief Draws the selection rectangle around a pixel cell in the glyph editor grid.
''' @param cellCol Pixel column.
''' @param cellRow Pixel row.
''' @param borderColor Outline color.
SUB __App_DrawCellSelector (cellCol AS LONG, cellRow AS LONG, borderColor AS _UNSIGNED LONG)
    $CHECKING:OFF
    DIM offsetX AS LONG: offsetX = cellCol * 14
    DIM offsetY AS LONG: offsetY = cellRow * 14
    LINE (8 + offsetX, 19 + offsetY)-(22 + offsetX, 33 + offsetY), borderColor, B
    $CHECKING:ON
END SUB

''' @brief Draws a single magnified pixel cell for a glyph in the editor grid.
''' @param character Glyph code point (0 to 255).
''' @param cellCol Pixel column.
''' @param cellRow Pixel row.
SUB __App_DrawCharBit (character AS _UNSIGNED _BYTE, cellCol AS LONG, cellRow AS LONG)
    $CHECKING:OFF
    DIM pixelX AS LONG: pixelX = 9 + cellCol * 14
    DIM pixelY AS LONG: pixelY = 20 + cellRow * 14
    IF PSF1_GetGlyphPixel(character, cellCol, cellRow) THEN
        LINE (pixelX, pixelY)-(pixelX + 12, pixelY + 12), Yellow, BF
    ELSE
        LINE (pixelX, pixelY)-(pixelX + 12, pixelY + 12), Navy, BF
    END IF
    $CHECKING:ON
END SUB

''' @brief Draws all magnified pixel cells for a glyph in the editor grid.
''' @param character Glyph code point (0 to 255).
SUB __App_DrawCharBitmap (character AS _UNSIGNED _BYTE)
    $CHECKING:OFF
    DIM AS LONG x, y, fontW, fontH
    fontW = PSF1_GetFontWidth
    fontH = PSF1_GetFontHeight
    y = 0
    WHILE y < fontH
        x = 0
        WHILE x < fontW
            __App_DrawCharBit character, x, y
            x = x + 1
        WEND
        y = y + 1
    WEND
    $CHECKING:ON
END SUB

''' @brief Draws a repeated tile grid of the active glyph for visual preview in the editor.
SUB __App_DrawDemo ()
    $CHECKING:OFF
    SHARED __App_State AS __App_StateData

    DIM AS LONG x, y, fontW, fontH
    fontW = PSF1_GetFontWidth
    fontH = PSF1_GetFontHeight
    COLOR White, Black
    FOR y = 32 TO 32 + 12 * fontH STEP fontH
        FOR x = 208 TO 208 + 13 * fontW STEP fontW
            PSF1_DrawCharacter __App_State.fontCharacter, x, y
        NEXT x
    NEXT y
    $CHECKING:ON
END SUB

''' @brief Draws a single-line box-drawing frame with an optional centered caption.
''' @param leftCol Left column (1-based).
''' @param topRow Top row (1-based).
''' @param rightCol Right column (1-based).
''' @param bottomRow Bottom row (1-based).
''' @param caption Optional title displayed on the top border.
SUB __App_DrawTextBox (leftCol AS LONG, topRow AS LONG, rightCol AS LONG, bottomRow AS LONG, caption AS STRING)
    DIM innerWidth AS LONG: innerWidth = rightCol - leftCol - 1

    ' Top border
    DIM horizontalLine AS STRING: horizontalLine = STRING$(innerWidth, 196)
    LOCATE topRow, leftCol: PRINT CHR$(218); horizontalLine; CHR$(191);

    ' Side borders
    DIM blankRow AS STRING: blankRow = SPACE$(innerWidth)
    DIM row AS LONG
    FOR row = topRow + 1 TO bottomRow - 1
        LOCATE row, leftCol: PRINT CHR$(179); blankRow; CHR$(179);
    NEXT row

    ' Bottom border
    LOCATE bottomRow, leftCol: PRINT CHR$(192); horizontalLine; CHR$(217);

    ' Caption
    IF LEN(caption) <> 0 THEN
        COLOR _BACKGROUNDCOLOR, _DEFAULTCOLOR ' reverse colors
        LOCATE topRow, leftCol + innerWidth \ 2 - LEN(caption) \ 2
        PRINT _CHR_SPACE; caption; _CHR_SPACE;
        COLOR _BACKGROUNDCOLOR, _DEFAULTCOLOR ' restore colors
    END IF
END SUB

''' @brief Tests whether a point lies inside an inclusive rectangle.
''' @param pointX Point X coordinate.
''' @param pointY Point Y coordinate.
''' @param leftX Left edge X coordinate.
''' @param topY Top edge Y coordinate.
''' @param rightX Right edge X coordinate.
''' @param bottomY Bottom edge Y coordinate.
''' @return _TRUE when the point is inside or on the border, otherwise _FALSE.
FUNCTION __App_PointInRect (pointX AS LONG, pointY AS LONG, leftX AS LONG, topY AS LONG, rightX AS LONG, bottomY AS LONG) AS _BYTE
    $CHECKING:OFF
    __App_PointInRect = (pointX >= leftX _ANDALSO pointX <= rightX _ANDALSO pointY >= topY _ANDALSO pointY <= bottomY)
    $CHECKING:ON
END FUNCTION

''' @brief Blocks until a key press or mouse button press occurs.
SUB __App_WaitInput ()
    DO
        WHILE _MOUSEINPUT
            IF _MOUSEBUTTON(1) _ORELSE _MOUSEBUTTON(2) _ORELSE _MOUSEBUTTON(3) THEN EXIT DO
        WEND
        _LIMIT __APP_UPDATES_PER_SECOND
    LOOP WHILE _KEYHIT <= 0
END SUB

''' @brief Drains pending mouse and keyboard input events.
SUB __App_ClearInput ()
    WHILE _MOUSEINPUT
    WEND
    _KEYCLEAR
END SUB
