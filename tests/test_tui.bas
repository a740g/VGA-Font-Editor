'-----------------------------------------------------------------------------------------------------------------------
' Automated unit tests for 32-bpp TUI surface, coordinate conversion, click hit-testing, and modal trapping
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$LET TEST_STRICT = TRUE
$LET TEST_CONSOLE_ONLY = TRUE

'$INCLUDE:'Catch.bi'
'$INCLUDE:'../source/Bounds2f.bi'
'$INCLUDE:'../source/Input.bi'
'$INCLUDE:'../source/TUI.bi'

TEST_BEGIN_ALL

Test_SurfaceCoordConversion
Test_CellSpaceClickHitTest
Test_ModalFocusTrapping
Test_ContextHelpPriority
Test_DisabledMenuAndControls
Test_Accelerators
Test_InitialAndDisabledFocus
Test_EditableNumberSpinner
Test_SliderAndProgressBounds
Test_ListViewWindowsBehavior

TEST_END_ALL

''' @brief Verifies TUI_SetSurface, CellToPixel, and PixelToCell conversions with non-zero origin offsets.
SUB Test_SurfaceCoordConversion ()
    TEST_CASE_BEGIN "Surface coordinate conversions"

    DIM surf AS LONG: surf = _NEWIMAGE(640, 480, 32)
    TEST_REQUIRE surf < _INVALID_IMAGE, "create 32-bpp surface"
    IF TEST_ABORTED THEN
        TEST_CASE_END
        EXIT SUB
    END IF

    TUI_SetSurface surf, 16, 12, 20
    TEST_CHECK TUI_CellToPixelX(1) = 12, "cell X=1 -> originX=12"
    TEST_CHECK TUI_CellToPixelY(1) = 20, "cell Y=1 -> originY=20"
    TEST_CHECK TUI_CellToPixelX(5) = 12 + 4 * 8, "cell X=5 -> 44"
    TEST_CHECK TUI_CellToPixelY(3) = 20 + 2 * 16, "cell Y=3 -> 52"

    TEST_CHECK TUI_PixelToCellX(12!) = 1, "px 12 -> cell 1"
    TEST_CHECK TUI_PixelToCellX(19.9!) = 1, "px 19.9 -> cell 1"
    TEST_CHECK TUI_PixelToCellX(20!) = 2, "px 20 -> cell 2"
    TEST_CHECK TUI_PixelToCellY(20!) = 1, "py 20 -> cell 1"
    TEST_CHECK TUI_PixelToCellY(35.9!) = 1, "py 35.9 -> cell 1"
    TEST_CHECK TUI_PixelToCellY(36!) = 2, "py 36 -> cell 2"

    ' Verify negative offsets clamp predictably into <= 0 cell indices
    TEST_CHECK TUI_PixelToCellX(4!) = 0, "px 4 -> cell 0"
    TEST_CHECK TUI_PixelToCellY(4!) = 0, "py 4 -> cell 0"

    ' Round-trip across cells
    DIM cx AS LONG: cx = 17
    DIM cy AS LONG: cy = 9
    TEST_CHECK TUI_PixelToCellX(TUI_CellToPixelX(cx)) = cx, "X round-trip"
    TEST_CHECK TUI_PixelToCellY(TUI_CellToPixelY(cy)) = cy, "Y round-trip"

    _FREEIMAGE surf
    TEST_CASE_END
END SUB

''' @brief Verifies cell-space TUI_IsMouseClickedInRect uses mouseDownCell/mouseUpCell and respects modal blocking.
SUB Test_CellSpaceClickHitTest ()
    SHARED __TUI AS __TUI_Context
    TEST_CASE_BEGIN "Cell-space click hit testing"

    DIM surf AS LONG: surf = _NEWIMAGE(320, 240, 32)
    TEST_REQUIRE surf < _INVALID_IMAGE, "create surface"
    IF TEST_ABORTED THEN
        TEST_CASE_END
        EXIT SUB
    END IF

    TUI_SetSurface surf, 16, 0, 0
    TUI_SetModalState _FALSE, 0, 0, 0, 0
    __TUI.mouseClickedL = _TRUE

    ' Both press and release inside (5, 3)-(10, 6)
    Vector2f_Set 6, 4, __TUI.mouseDownCell
    Vector2f_Set 9, 5, __TUI.mouseUpCell
    TEST_CHECK TUI_IsMouseClickedInRect(5, 3, 10, 6), "click inside cell rect"
    TEST_CHECK_FALSE TUI_IsMouseClickedInRect(11, 3, 15, 6), "click outside cell rect"

    ' Press inside, release outside -> must reject drag-out click
    Vector2f_Set 6, 4, __TUI.mouseDownCell
    Vector2f_Set 20, 4, __TUI.mouseUpCell
    TEST_CHECK_FALSE TUI_IsMouseClickedInRect(5, 3, 10, 6), "reject press-in release-out"

    ' Blocked when modal is active and not inside TUI_ModalBegin/End
    Vector2f_Set 6, 4, __TUI.mouseDownCell
    Vector2f_Set 6, 4, __TUI.mouseUpCell
    TUI_SetModalState _TRUE, 1, 1, 20, 10
    TEST_CHECK_FALSE TUI_IsMouseClickedInRect(5, 3, 10, 6), "blocked outside modal"

    TUI_ModalBegin
    TEST_CHECK TUI_IsMouseClickedInRect(5, 3, 10, 6), "allowed inside modal"
    TUI_ModalEnd
    TEST_CHECK_FALSE __TUI.mouseClickedL, "ModalEnd consumes unhandled click"

    TUI_SetModalState _FALSE, 0, 0, 0, 0
    _FREEIMAGE surf
    TEST_CASE_END
END SUB

''' @brief Verifies modal widget ID bounds clamp focus inside active modal during TUI_End.
SUB Test_ModalFocusTrapping ()
    SHARED __TUI AS __TUI_Context
    TEST_CASE_BEGIN "Modal focus trapping and surface restore"

    DIM surf AS LONG: surf = _NEWIMAGE(320, 240, 32)
    DIM callerDest AS LONG: callerDest = _DEST
    TEST_REQUIRE surf < _INVALID_IMAGE, "create surface"
    IF TEST_ABORTED THEN
        TEST_CASE_END
        EXIT SUB
    END IF

    TUI_SetSurface surf, 16, 0, 0
    TUI_Begin
    TUI_SetModalState _TRUE, 2, 2, 30, 12

    ' Simulate 2 background widgets
    __TUI.widgetCount = 2
    TUI_ModalBegin
    ' Simulate 3 modal widgets (IDs 3..5)
    __TUI.widgetCount = 5
    TUI_ModalEnd

    __TUI.focusedId = 1 ' Attempt focus outside modal
    __TUI.navNext = _FALSE
    __TUI.navPrev = _FALSE
    TUI_End

    TEST_CHECK __TUI.focusedId = 3, "focus clamped up to first modal widget"
    TEST_CHECK _DEST = callerDest, "TUI_End restores caller _DEST"

    ' Wrap Prev from first modal widget -> last modal widget
    TUI_Begin
    TUI_SetModalState _TRUE, 2, 2, 30, 12
    __TUI.widgetCount = 2
    TUI_ModalBegin
    __TUI.widgetCount = 5
    TUI_ModalEnd
    __TUI.focusedId = 2
    __TUI.navPrev = _TRUE
    __TUI.navNext = _FALSE
    TUI_End
    TEST_CHECK __TUI.focusedId = 5, "Shift+Tab wraps to last modal widget"

    TUI_SetModalState _FALSE, 0, 0, 0, 0
    _FREEIMAGE surf
    TEST_CASE_END
END SUB

''' @brief Verifies context-sensitive help priority (hover beats focus) and modal isolation.
SUB Test_ContextHelpPriority ()
    SHARED __TUI AS __TUI_Context
    TEST_CASE_BEGIN "Context-sensitive help priority and modal isolation"

    DIM surf AS LONG: surf = _NEWIMAGE(320, 240, 32)
    TEST_REQUIRE surf < _INVALID_IMAGE, "create surface"
    IF TEST_ABORTED THEN
        TEST_CASE_END
        EXIT SUB
    END IF

    TUI_SetSurface surf, 16, 0, 0
    TUI_Begin
    TEST_CHECK LEN(TUI_GetHelp) = 0, "help cleared at frame start"

    ' Widget 1 is hovered, widget 2 is keyboard-focused -> hover must win
    __TUI.hasNavFocus = _TRUE
    __TUI.widgetCount = 1
    __TUI.hotId = 1
    TUI_SetLastControlHelp "Hovered help"
    TEST_CHECK TUI_GetHelp = "Hovered help", "hovered widget sets help"

    __TUI.widgetCount = 2
    __TUI.focusedId = 2
    TUI_SetLastControlHelp "Focused help"
    TEST_CHECK TUI_GetHelp = "Hovered help", "focus does not override hover help"

    ' ModalBegin clears background help
    TUI_SetModalState _TRUE, 1, 1, 20, 10
    TUI_ModalBegin
    TEST_CHECK LEN(TUI_GetHelp) = 0, "ModalBegin clears background help"
    TUI_SetHelp "Modal help"
    TEST_CHECK TUI_GetHelp = "Modal help", "modal can set its own help"
    TUI_ModalEnd

    ' Focus persists across passive mouse movement without clicks
    TUI_SetModalState _FALSE, 0, 0, 0, 0
    TUI_End
    __TUI.hasNavFocus = _TRUE
    __TUI.mousePressedL = _FALSE
    __TUI.mousePressedR = _FALSE
    Vector2f_Set 10, 10, __TUI.mousePos
    TUI_Begin
    TEST_CHECK __TUI.hasNavFocus, "moving mouse without clicking preserves keyboard focus"
    TUI_End

    _FREEIMAGE surf
    TEST_CASE_END
END SUB

''' @brief Verifies disabled menu items cannot be selected/clicked and disabled buttons do not steal previous help.
SUB Test_DisabledMenuAndControls ()
    SHARED __TUI AS __TUI_Context
    TEST_CASE_BEGIN "Disabled menu items and control help isolation"

    DIM surf AS LONG: surf = _NEWIMAGE(320, 240, 32)
    TEST_REQUIRE surf < _INVALID_IMAGE, "create surface"
    IF TEST_ABORTED THEN
        TEST_CASE_END
        EXIT SUB
    END IF

    TUI_SetSurface surf, 16, 0, 0
    TUI_Begin

    ' Verify disabled button does not overwrite or attach help to previous enabled widget
    __TUI.widgetCount = 1
    __TUI.hotId = 1
    __TUI.lastWidgetDisabled = _FALSE
    DIM dummyBtn AS _BYTE: dummyBtn = TUI_Button(1, 1, 10, "Disabled", _TRUE)
    TUI_SetLastControlHelp "Should not attach"
    TEST_CHECK __TUI.lastWidgetDisabled, "disabled button sets lastWidgetDisabled"
    TEST_CHECK LEN(TUI_GetHelp) = 0, "disabled control help is ignored"

    ' Verify TUI_MenuPopup skips disabled item 1 and selects first enabled item (3), and rejects click on disabled item 1
    DIM items(1 TO 3) AS STRING
    items(1) = "Disabled One"
    items(2) = "-"
    items(3) = "Enabled Item"
    DIM sel AS LONG: sel = 1
    DIM mask AS _UNSIGNED LONG: mask = _SHL(1~&, 0) ' disable item 1

    __TUI.mouseClickedL = _TRUE
    Vector2f_Set 4, 3, __TUI.mousePos ' inside row 3 (item 1)
    Vector2f_Set 4, 3, __TUI.mouseDownCell
    Vector2f_Set 4, 3, __TUI.mouseUpCell
    DIM res AS LONG: res = TUI_MenuPopup(2, 2, items(), 3, sel, mask)
    TEST_CHECK res = 0, "clicking disabled menu item returns 0"
    TEST_CHECK sel = 3, "selection skips disabled item and separator to item 3"
    TEST_CHECK __TUI.menuOpen, "menuOpen flag set while popup active"

    ' Press on item 1 (row 3), drag & release on enabled item 3 (row 5) must NOT trigger item 3
    __TUI.mouseClickedL = _TRUE
    Vector2f_Set 4, 5, __TUI.mousePos
    Vector2f_Set 4, 3, __TUI.mouseDownCell
    Vector2f_Set 4, 5, __TUI.mouseUpCell
    res = TUI_MenuPopup(2, 2, items(), 3, sel, 0~&)
    TEST_CHECK res = 0, "press-drag-release across menu items does not click target"
    TEST_CHECK_FALSE __TUI.mouseClickedL, "mismatched drag click is consumed"

    ' Press and release both inside enabled item 3 (row 5) MUST trigger item 3
    __TUI.mouseClickedL = _TRUE
    Vector2f_Set 4, 5, __TUI.mousePos
    Vector2f_Set 4, 5, __TUI.mouseDownCell
    Vector2f_Set 4, 5, __TUI.mouseUpCell
    res = TUI_MenuPopup(2, 2, items(), 3, sel, 0~&)
    TEST_CHECK res = 3, "press and release inside enabled item selects item 3"

    ' Shortcut must yield while menuOpen is active
    TEST_CHECK_FALSE TUI_Shortcut(TUI_KEY_F1, TUI_MOD_NONE), "shortcut gated while menu open"

    TUI_End
    _FREEIMAGE surf
    TEST_CASE_END
END SUB

''' @brief Verifies accelerator parsing, Alt-only reveal gating, pendingFocusNext handoff, prevMenuOpen blocking, and popup plain-key activation.
SUB Test_Accelerators ()
    SHARED __TUI AS __TUI_Context
    TEST_CASE_BEGIN "Accelerator parsing, visibility, focus routing, and popup keys"

    DIM surf AS LONG: surf = _NEWIMAGE(320, 240, 32)
    TEST_REQUIRE surf < _INVALID_IMAGE, "create surface"
    IF TEST_ABORTED THEN
        TEST_CASE_END
        EXIT SUB
    END IF

    TUI_SetSurface surf, 16, 0, 0

    ' Parsing edge cases
    DIM disp AS STRING
    DIM aKey AS LONG, aPos AS LONG

    __TUI_ParseAccel "&File", disp, aKey, aPos
    TEST_CHECK disp = "File", "strip leading &"
    TEST_CHECK aKey = ASC_UPPER_F, "leading &F -> ASC_UPPER_F"
    TEST_CHECK aPos = 1, "leading &F -> pos 1"

    __TUI_ParseAccel "F&ont", disp, aKey, aPos
    TEST_CHECK disp = "Font", "strip inner &"
    TEST_CHECK aKey = ASC_UPPER_O, "inner &o -> ASC_UPPER_O"
    TEST_CHECK aPos = 2, "inner &o -> pos 2"

    __TUI_ParseAccel "C&onvert && Save", disp, aKey, aPos
    TEST_CHECK disp = "Convert & Save", "unescape && after mnemonic"
    TEST_CHECK aKey = ASC_UPPER_O, "Convert && Save key O"
    TEST_CHECK aPos = 2, "Convert && Save pos 2"

    __TUI_ParseAccel "Drag & drop", disp, aKey, aPos
    TEST_CHECK disp = "Drag & drop", "& before space stays literal"
    TEST_CHECK aKey = 0, "& before space yields no key"
    TEST_CHECK aPos = 0, "& before space yields pos 0"

    __TUI_ParseAccel "End&", disp, aKey, aPos
    TEST_CHECK disp = "End&", "trailing & stays literal"
    TEST_CHECK aKey = 0, "trailing & yields no key"

    __TUI_ParseAccel "8x1&4", disp, aKey, aPos
    TEST_CHECK disp = "8x14", "digit mnemonic stripped"
    TEST_CHECK aKey = ASC_4, "digit mnemonic key 4"
    TEST_CHECK aPos = 4, "digit mnemonic pos 4"

    __TUI_ParseAccel "&First &Second", disp, aKey, aPos
    TEST_CHECK disp = "First Second", "subsequent & markers stripped"
    TEST_CHECK aKey = ASC_UPPER_F, "first mnemonic wins"
    TEST_CHECK aPos = 1, "first mnemonic pos 1"

    TEST_CHECK TUI_StripAccel("&&&Test") = "&Test", "TUI_StripAccel unescapes && before mnemonic"

    ' Visibility gating: hidden unless Alt is held, except open popup menus always show mnemonics
    TUI_Begin
    __TUI.showAccel = _FALSE
    __TUI.prevMenuOpen = _FALSE
    __TUI.menuOpen = _FALSE
    TEST_CHECK_FALSE __TUI_ShouldShowAccel(_FALSE), "hidden when Alt not held"
    TEST_CHECK __TUI_ShouldShowAccel(_TRUE), "popup always shows mnemonics even without Alt"

    __TUI.showAccel = _TRUE
    TEST_CHECK __TUI_ShouldShowAccel(_FALSE), "revealed while Alt is held"

    __TUI.prevMenuOpen = _TRUE
    TEST_CHECK_FALSE __TUI_ShouldShowAccel(_FALSE), "background suppressed while popup open on previous frame"

    ' pendingFocusNext skips disabled button and activates next TUI_TextInput
    __TUI.prevMenuOpen = _FALSE
    __TUI.menuOpen = _FALSE
    __TUI.pendingFocusNext = _TRUE
    DIM disBtn AS _BYTE: disBtn = TUI_Button(1, 1, 10, "&Disabled", _TRUE)
    TEST_CHECK __TUI.pendingFocusNext, "disabled control does not consume pendingFocusNext"

    DIM txt AS STRING: txt = "abc"
    DIM submitted AS _BYTE
    DIM dummyMod AS _BYTE: dummyMod = TUI_TextInput(1, 5, 12, txt, 20, submitted)
    TEST_CHECK_FALSE __TUI.pendingFocusNext, "TUI_TextInput consumes pendingFocusNext"
    TEST_CHECK __TUI.focusedId = __TUI.widgetCount, "TUI_TextInput receives focusedId"
    TEST_CHECK __TUI.hasNavFocus, "TUI_TextInput enables hasNavFocus"
    TEST_CHECK __TUI.textInputActive, "TUI_TextInput enters edit mode"
    TEST_CHECK __TUI.activeTextInputId = __TUI.widgetCount, "activeTextInputId matches TUI_TextInput"

    ' ModalBegin, ModalEnd, and TUI_End clear pendingFocusNext
    TUI_SetModalState _TRUE, 1, 1, 20, 10
    __TUI.pendingFocusNext = _TRUE
    TUI_ModalBegin
    TEST_CHECK_FALSE __TUI.pendingFocusNext, "ModalBegin clears pendingFocusNext"
    __TUI.pendingFocusNext = _TRUE
    TUI_ModalEnd
    TEST_CHECK_FALSE __TUI.pendingFocusNext, "ModalEnd clears pendingFocusNext"
    TUI_SetModalState _FALSE, 0, 0, 0, 0
    __TUI.pendingFocusNext = _TRUE
    TUI_End
    TEST_CHECK_FALSE __TUI.pendingFocusNext, "TUI_End clears pendingFocusNext"

    ' Menu popup plain-key activation skips disabled items and ignores disabled keys
    TUI_Begin
    DIM mItems(1 TO 3) AS STRING
    mItems(1) = "&Disabled"
    mItems(2) = "-"
    mItems(3) = "&Enabled"
    DIM mSel AS LONG: mSel = 1
    DIM mMask AS _UNSIGNED LONG: mMask = _SHL(1~&, 0)

    Test_SetKey ASC_LOWER_D
    DIM mRes AS LONG: mRes = TUI_MenuPopup(2, 2, mItems(), 3, mSel, mMask)
    TEST_CHECK mRes = 0, "disabled menu item ignores its mnemonic key"

    Test_SetKey ASC_LOWER_E
    mRes = TUI_MenuPopup(2, 2, mItems(), 3, mSel, mMask)
    TEST_CHECK mRes = 3, "enabled menu item activates via lowercase mnemonic key"
    TEST_CHECK Test_GetKey = 0, "menu mnemonic consumes key"

    ' prevMenuOpen blocks background __TUI_MatchAccel even when menuOpen was just reset in TUI_Begin
    __TUI.prevMenuOpen = _TRUE
    __TUI.menuOpen = _FALSE
    Test_SetKey ASC_LOWER_E
    TEST_CHECK_FALSE __TUI_MatchAccel(ASC_UPPER_E, _FALSE, _FALSE), "prevMenuOpen blocks non-popup accel"
    Test_SetKey 0

    TUI_End
    _FREEIMAGE surf
    TEST_CASE_END
END SUB

''' @brief Verifies initial focus on newly opened modals, single-control focus, and skipping disabled/non-focusable controls.
SUB Test_InitialAndDisabledFocus ()
    SHARED __TUI AS __TUI_Context
    TEST_CASE_BEGIN "Initial modal focus, single-control focus, and disabled focus skipping"

    DIM surf AS LONG: surf = _NEWIMAGE(320, 240, 32)
    TEST_REQUIRE surf < _INVALID_IMAGE, "create surface"
    IF TEST_ABORTED THEN
        TEST_CASE_END
        EXIT SUB
    END IF

    TUI_SetSurface surf, 16, 0, 0
    TUI_SetModalState _FALSE, 0, 0, 0, 0

    ' Opening a modal with a single button immediately focuses it on frame 1
    TUI_Begin
    __TUI.hasNavFocus = _FALSE
    __TUI.focusedId = 0
    TUI_SetModalState _TRUE, 1, 1, 30, 12
    TUI_ModalBegin
    DIM dummyClose AS _BYTE: dummyClose = TUI_Button(5, 5, 12, "&Close", _FALSE)
    TEST_CHECK __TUI.focusedId = 1, "single modal button focused immediately on open"
    TEST_CHECK __TUI.hasNavFocus, "single modal button activates nav focus immediately"
    TUI_ModalEnd
    TUI_End

    TUI_SetModalState _FALSE, 0, 0, 0, 0

    ' Non-modal screen with multiple disabled buttons and 1 enabled button gives it focus
    TUI_Begin
    __TUI.hasNavFocus = _FALSE
    __TUI.focusedId = 0
    DIM d1 AS _BYTE: d1 = TUI_Button(1, 1, 10, "Dis1", _TRUE)
    DIM d2 AS _BYTE: d2 = TUI_Button(1, 5, 10, "Dis2", _TRUE)
    DIM e1 AS _BYTE: e1 = TUI_Button(1, 9, 10, "Only", _FALSE)
    TUI_End
    TEST_CHECK __TUI.focusedId = 1, "single enabled control receives focus"
    TEST_CHECK __TUI.hasNavFocus, "single enabled control turns on nav focus"

    ' Focus sitting on a disabled scrollbar advances forward to next enabled focusable control
    TUI_Begin
    __TUI.hasNavFocus = _TRUE
    __TUI.focusedId = 2
    __TUI.navPrev = _FALSE
    DIM b1 AS _BYTE: b1 = TUI_Button(1, 1, 10, "First", _FALSE) ' ID 1
    DIM sb AS LONG: sb = TUI_ScrollBarV(20, 1, 5, 1, 5, 3, 20, 1) ' ID 2 (disabled: total <= page)
    DIM b2 AS _BYTE: b2 = TUI_Button(1, 5, 10, "Next", _FALSE) ' ID 3
    TUI_End
    TEST_CHECK __TUI.focusedId = 3, "focus skips disabled scrollbar forward to next enabled control"

    ' When focused past the last enabled focusable control, focus wraps to the first enabled control
    TUI_Begin
    __TUI.hasNavFocus = _TRUE
    __TUI.focusedId = 3
    __TUI.navPrev = _FALSE
    b1 = TUI_Button(1, 1, 10, "First", _FALSE) ' ID 1
    b2 = TUI_Button(1, 5, 10, "Second", _FALSE) ' ID 2
    sb = TUI_ScrollBarV(20, 1, 5, 1, 5, 3, 20, 1) ' ID 3 (disabled)
    TUI_End
    TEST_CHECK __TUI.focusedId = 1, "focus past last enabled control wraps to first enabled control"

    ' With Shift+Tab (navPrev) on disabled scrollbar between two enabled buttons, focus moves back to First
    TUI_Begin
    __TUI.hasNavFocus = _TRUE
    __TUI.focusedId = 2
    __TUI.navPrev = _TRUE
    b1 = TUI_Button(1, 1, 10, "First", _FALSE) ' ID 1
    sb = TUI_ScrollBarV(20, 1, 5, 1, 5, 3, 20, 1) ' ID 2 (disabled)
    b2 = TUI_Button(1, 5, 10, "Second", _FALSE) ' ID 3
    TUI_End
    TEST_CHECK __TUI.focusedId = 1, "Shift+Tab skips disabled scrollbar backward to previous enabled control"

    ' Open popup menu (prevMenuOpen = _TRUE) blocks background TUI_Canvas, TUI_Button, and help text
    TUI_Begin
    __TUI.prevMenuOpen = _TRUE
    __TUI.menuOpen = _FALSE
    __TUI.mousePressedL = _TRUE
    __TUI.mouseClickedL = _TRUE
    Vector2f_Set 2, 2, __TUI.mousePos
    Vector2f_Set 2, 2, __TUI.mouseDownCell
    Vector2f_Set 2, 2, __TUI.mouseUpCell
    DIM AS LONG cLX, cLY
    DIM AS _BYTE cPL, cDL, cPR, cDR
    TEST_CHECK_FALSE TUI_Canvas(0, 0, 100, 100, cLX, cLY, cPL, cDL, cPR, cDR), "TUI_Canvas blocked while prevMenuOpen"
    TEST_CHECK_FALSE cPL, "TUI_Canvas does not leak mouse press while prevMenuOpen"
    DIM bgBtn AS _BYTE: bgBtn = TUI_Button(1, 1, 10, "Behind", _FALSE)
    TEST_CHECK_FALSE bgBtn, "background button cannot click while prevMenuOpen"
    TUI_SetLastControlHelp "Behind help"
    TEST_CHECK LEN(TUI_GetHelp) = 0, "background help suppressed while prevMenuOpen"
    TEST_CHECK_FALSE TUI_Shortcut(TUI_KEY_F1, TUI_MOD_NONE), "TUI_Shortcut blocked while prevMenuOpen"
    TUI_End

    ' Backward focus transfer via click or __TUI_SetFocus (e.g. Alt+W from Height back to Width spinner) must stick across TUI_End
    TUI_SetModalState _TRUE, 1, 1, 40, 14
    TUI_Begin
    TUI_ModalBegin
    DIM spW AS LONG: spW = TUI_NumberSpinner(17, 3, 11, 8, 3, 32, 1) ' ID 1
    DIM spH AS LONG: spH = TUI_NumberSpinner(17, 5, 11, 16, 4, 64, 1) ' ID 2
    TUI_ModalEnd
    TUI_End
    TEST_CHECK __TUI.focusedId = 1, "modal starts focused on Width spinner"

    ' Simulate moving focus to Height (ID 2), then clicking Width's [-] button at cell (17, 3)
    TUI_Begin
    __TUI.focusedId = 2
    __TUI.hasNavFocus = _TRUE
    __TUI.mouseClickedL = _TRUE
    Vector2f_Set 17, 3, __TUI.mousePos
    Vector2f_Set 17, 3, __TUI.mouseDownCell
    Vector2f_Set 17, 3, __TUI.mouseUpCell
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK spW = 7, "backward click on Width [-] decrements value"
    TEST_CHECK __TUI.focusedId = 1, "backward click on Width spinner sticks after TUI_End"

    ' Simulate Alt+W accelerator focusing ID 1 after ID 1 registered while focusedId was 2
    TUI_Begin
    __TUI.focusedId = 2
    __TUI.hasNavFocus = _TRUE
    __TUI.mouseClickedL = _FALSE
    TUI_ModalBegin
    __TUI.widgetCount = __TUI.widgetCount + 1
    __TUI_RegisterFocusable 1, _FALSE
    __TUI_SetFocus 1, _TRUE
    __TUI.widgetCount = __TUI.widgetCount + 1
    __TUI_RegisterFocusable 2, _FALSE
    TUI_ModalEnd
    TUI_End
    TEST_CHECK __TUI.focusedId = 1, "backward __TUI_SetFocus (Alt+W) sticks after TUI_End"
    TEST_CHECK __TUI.hasNavFocus, "backward __TUI_SetFocus keeps nav focus active"

    TUI_SetModalState _FALSE, 0, 0, 0, 0

    _FREEIMAGE surf
    TEST_CASE_END
END SUB

''' @brief Verifies editable TUI_NumberSpinner input, replace-on-first-digit, clamping, Escape revert, blur commit, and negatives.
SUB Test_EditableNumberSpinner ()
    SHARED __TUI AS __TUI_Context
    TEST_CASE_BEGIN "Editable TUI_NumberSpinner input and clamping"

    DIM surf AS LONG: surf = _NEWIMAGE(320, 240, 32)
    TEST_REQUIRE surf < _INVALID_IMAGE, "create surface"
    IF TEST_ABORTED THEN
        TEST_CASE_END
        EXIT SUB
    END IF

    TUI_SetSurface surf, 16, 0, 0
    TUI_SetModalState _TRUE, 1, 1, 40, 14

    DIM spW AS LONG: spW = 8
    DIM spH AS LONG: spH = 16
    DIM spNeg AS LONG: spNeg = 0

    ' Frame 1: open modal -> Width spinner (ID 1) gets focus
    TUI_Begin
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1) ' dec=17..19, val=20..24, inc=25..27
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1) ' ID 2
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1) ' ID 3
    TUI_ModalEnd
    TUI_End
    TEST_CHECK __TUI.focusedId = 1, "initial focus on Width spinner"

    ' Click Width value field -> enters edit mode with select-to-replace
    TUI_Begin
    __TUI.mousePressedL = _TRUE
    __TUI.mouseClickedL = _FALSE
    Vector2f_Set 21, 3, __TUI.mousePos
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK __TUI.spinnerEditId = 1, "clicking value field starts edit mode"
    TEST_CHECK __TUI.spinnerEditReplace, "clicking value field arms replace-on-first-digit"

    ' Type '9', '9', Enter -> clamps 99 to maxVal 32
    TUI_Begin
    __TUI.mousePressedL = _FALSE
    Test_SetKey INPUT_KEY_9
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK __TUI.spinnerEditText = "9", "first digit replaces existing value"

    TUI_Begin
    Test_SetKey INPUT_KEY_9
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK __TUI.spinnerEditText = "99", "second digit appends"

    TUI_Begin
    Test_SetKey INPUT_KEY_ENTER
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK spW = 32, "Enter commits and clamps 99 to max 32"
    TEST_CHECK __TUI.spinnerEditId = 0, "Enter exits edit mode"

    ' Direct digit typing while focused (no click) -> type '1', Enter -> clamps 1 to min 3
    TUI_Begin
    Test_SetKey INPUT_KEY_1
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK __TUI.spinnerEditId = 1, "digit on focused spinner enters edit mode"
    TEST_CHECK __TUI.spinnerEditText = "1", "direct digit starts new edit text"

    TUI_Begin
    Test_SetKey INPUT_KEY_ENTER
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK spW = 3, "Enter commits and clamps 1 to min 3"

    ' Escape reverts uncommitted edit and consumes Escape key
    TUI_Begin
    Test_SetKey INPUT_KEY_2
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_Begin
    Test_SetKey INPUT_KEY_ESCAPE
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK spW = 3, "Escape reverts to original value 3"
    TEST_CHECK Test_GetKey = 0, "Escape consumed while exiting spinner edit mode"

    ' Clicking outside commits and clamps, and clicking [-] commits before stepping
    TUI_Begin
    Test_SetKey INPUT_KEY_9
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_Begin
    Test_SetKey INPUT_KEY_9
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_Begin
    __TUI.mouseClickedL = _TRUE
    __TUI.mousePressedL = _FALSE
    Vector2f_Set 17, 3, __TUI.mousePos
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK spW = 31, "clicking [-] commits clamped 32 then steps to 31"

    ' Tab commits and clamps while moving focus away
    TUI_Begin
    __TUI.mouseClickedL = _FALSE
    Test_SetKey INPUT_KEY_2
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_Begin
    ' Simulate TUI_Begin having consumed INPUT_KEY_TAB and advanced focus to Height (ID 2)
    __TUI.navNext = _TRUE
    __TUI.focusedId = 2
    __TUI.hasNavFocus = _TRUE
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK spW = 3, "Tab commits and clamps 2 to min 3"
    TEST_CHECK __TUI.focusedId = 2, "Tab moves focus to Height spinner"

    ' Clicking outside an editing spinner commits and clamps its pending text
    TUI_Begin
    __TUI.focusedId = 1
    __TUI.hasNavFocus = _TRUE
    Test_SetKey INPUT_KEY_9
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_Begin
    Test_SetKey INPUT_KEY_9
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_Begin
    __TUI.mousePressedL = _TRUE
    Vector2f_Set 1, 1, __TUI.mousePos
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK spW = 32, "click outside commits and clamps 99 to max 32"
    TEST_CHECK __TUI.spinnerEditId = 0, "click outside exits spinner edit mode"

    ' External value change (e.g. preset button via Alt+8) discards abandoned edit buffer instead of reverting
    TUI_Begin
    __TUI.focusedId = 1
    Test_SetKey INPUT_KEY_5
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_ClearTextInputFocus
    spW = 8
    TUI_Begin
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK spW = 8, "external value change discards abandoned spinner edit buffer"

    ' Negative range spinner accepts '-', clamps '-99' to -20
    TUI_Begin
    __TUI.focusedId = 3
    __TUI.hasNavFocus = _TRUE
    Test_SetKey INPUT_KEY_MINUS
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_Begin
    Test_SetKey INPUT_KEY_9
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_Begin
    Test_SetKey INPUT_KEY_9
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_Begin
    Test_SetKey INPUT_KEY_ENTER
    TUI_ModalBegin
    spW = TUI_NumberSpinner(17, 3, 11, spW, 3, 32, 1)
    spH = TUI_NumberSpinner(17, 5, 11, spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(17, 7, 11, spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK spNeg = -20, "negative spinner clamps -99 to -20"

    TUI_SetModalState _FALSE, 0, 0, 0, 0
    Test_SetKey 0
    _FREEIMAGE surf
    TEST_CASE_END
END SUB

''' @brief Verifies pure label-less TUI_Slider, TUI_ProgressBar, and TUI_NumberSpinner stay strictly inside [x .. x + w - 1].
SUB Test_SliderAndProgressBounds ()
    SHARED __TUI AS __TUI_Context
    TEST_CASE_BEGIN "Slider, ProgressBar, and NumberSpinner strict bounds"

    DIM surf AS LONG: surf = _NEWIMAGE(400, 160, 32)
    TEST_REQUIRE surf < _INVALID_IMAGE, "create surface"
    IF TEST_ABORTED THEN
        TEST_CASE_END
        EXIT SUB
    END IF

    CONST SENTINEL~& = &HFFFF00FF~&
    DIM oldDest AS LONG: oldDest = _DEST
    _DEST surf
    TUI_SetSurface surf, 16, 0, 0

    ' Pure TUI_Slider(5, 2, 20, 128!, 1!, 255!, 1!) -> strictly cols 5..24 (left stepper at 5, right stepper at 24)
    CLS , SENTINEL
    TUI_Begin
    DIM sVal AS SINGLE: sVal = TUI_Slider(5, 2, 20, 128!, 1!, 255!, 1!)
    TUI_End
    _SOURCE surf
    TEST_CHECK POINT(TUI_CellToPixelX(4) + 7, TUI_CellToPixelY(2) + 8) = SENTINEL, "slider does not draw left of x"
    TEST_CHECK POINT(TUI_CellToPixelX(25), TUI_CellToPixelY(2) + 8) = SENTINEL, "slider does not draw right of x+w-1"
    TEST_CHECK POINT(TUI_CellToPixelX(5) + 4, TUI_CellToPixelY(2) + 8) <> SENTINEL, "slider left stepper draws at x"
    TEST_CHECK POINT(TUI_CellToPixelX(24) + 4, TUI_CellToPixelY(2) + 8) <> SENTINEL, "slider right stepper draws at x+w-1"

    ' Minimum valid TUI_Slider(5, 2, 5, 50!, 0!, 100!, 0!) -> strictly cols 5..9
    CLS , SENTINEL
    TUI_Begin
    sVal = TUI_Slider(5, 2, 5, 50!, 0!, 100!, 0!)
    TUI_End
    _SOURCE surf
    TEST_CHECK POINT(TUI_CellToPixelX(4) + 7, TUI_CellToPixelY(2) + 8) = SENTINEL, "min slider does not draw left of x"
    TEST_CHECK POINT(TUI_CellToPixelX(10), TUI_CellToPixelY(2) + 8) = SENTINEL, "min slider does not draw right of x+w-1"

    ' Pure TUI_ProgressBar(5, 4, 20, 50!, 100!) -> strictly cols 5..24
    CLS , SENTINEL
    TUI_Begin
    DIM pbVal AS LONG: pbVal = TUI_ProgressBar(5, 4, 20, 50!, 100!)
    TUI_End
    _SOURCE surf
    TEST_CHECK POINT(TUI_CellToPixelX(4) + 7, TUI_CellToPixelY(4) + 8) = SENTINEL, "progress bar does not draw left of x"
    TEST_CHECK POINT(TUI_CellToPixelX(25), TUI_CellToPixelY(4) + 8) = SENTINEL, "progress bar does not draw right of x+w-1"
    TEST_CHECK POINT(TUI_CellToPixelX(24) + 4, TUI_CellToPixelY(4) + 8) <> SENTINEL, "progress bar right cap draws at x+w-1"

    ' Pure TUI_NumberSpinner(5, 6, 11, 16, 4, 64, 1) -> strictly cols 5..15
    CLS , SENTINEL
    TUI_Begin
    DIM spVal AS LONG: spVal = TUI_NumberSpinner(5, 6, 11, 16, 4, 64, 1)
    TUI_End
    _SOURCE surf
    TEST_CHECK POINT(TUI_CellToPixelX(4) + 7, TUI_CellToPixelY(6) + 8) = SENTINEL, "spinner does not draw left of x"
    TEST_CHECK POINT(TUI_CellToPixelX(16), TUI_CellToPixelY(6) + 8) = SENTINEL, "spinner does not draw right of x+w-1"

    ' Verify explicit stepSize = 2 nudges TUI_Slider by exactly 2 on Right arrow
    TUI_Begin
    __TUI.focusedId = 1
    __TUI.hasNavFocus = _TRUE
    Test_SetKey _KEY_RIGHT
    sVal = TUI_Slider(5, 2, 20, 10!, 0!, 100!, 2!)
    TUI_End
    TEST_CHECK sVal = 12!, "slider explicit stepSize=2 advances 10 to 12"
    Test_SetKey 0

    _DEST oldDest
    _FREEIMAGE surf
    TEST_CASE_END
END SUB

''' @brief Verifies Windows-style TUI_ListView behavior and Input double-click pairing helpers.
SUB Test_ListViewWindowsBehavior ()
    SHARED __TUI AS __TUI_Context
    TEST_CASE_BEGIN "Windows-style TUI_ListView and Input double-click"

    DIM surf AS LONG: surf = _NEWIMAGE(320, 200, 32)
    TEST_REQUIRE surf < _INVALID_IMAGE, "create surface"
    IF TEST_ABORTED THEN
        TEST_CASE_END
        EXIT SUB
    END IF

    TUI_SetSurface surf, 16, 0, 0
    TUI_SetModalState _FALSE, 0, 0, 0, 0

    DIM items(1 TO 4) AS STRING
    items(1) = "Alpha"
    items(2) = "Beta"
    items(3) = "Gamma"
    items(4) = "Delta"
    DIM mask(1 TO 1) AS _BYTE
    DIM opts AS TUI_ListOptions
    opts.hoverSelect = _FALSE
    opts.gapWidth = 1

    DIM AS LONG sel, scrollOff, hOff, act
    sel = 1: scrollOff = 1: hOff = 1

    ' Verify Input double-click pairing (time, distance, triple-click guard, consume, hitbox bounds)
    Input_ConsumeMouseButtonDoubleClick INPUT_MOUSE_BUTTON_LEFT
    TEST_CHECK_FALSE Test_SimMouseClick(INPUT_MOUSE_BUTTON_LEFT, 40, 40, 1000&&), "first click is not double-click"
    TEST_CHECK_FALSE Test_SimMouseClick(INPUT_MOUSE_BUTTON_LEFT, 40, 50, 1200&&), "click >4px away is not double-click"
    TEST_CHECK_FALSE Test_SimMouseClick(INPUT_MOUSE_BUTTON_LEFT, 40, 50, 1800&&), "click >500ms later is not double-click"
    TEST_CHECK Test_SimMouseClick(INPUT_MOUSE_BUTTON_LEFT, 42, 52, 2100&&), "click within 4px and 500ms is double-click"
    TEST_CHECK Input_IsMouseDoubleClickInRect(INPUT_MOUSE_BUTTON_LEFT, 35, 45, 50, 60), "Input hitbox accepts when both clicks are inside"
    TEST_CHECK_FALSE Input_IsMouseDoubleClickInRect(INPUT_MOUSE_BUTTON_LEFT, 41, 51, 50, 60), "Input hitbox rejects when first click was outside"
    TEST_CHECK Input_GetMouseButtonDoubleClicked(INPUT_MOUSE_BUTTON_LEFT), "Get returns true once"
    TEST_CHECK_FALSE Input_WasMouseButtonDoubleClicked(INPUT_MOUSE_BUTTON_LEFT), "Get consumes double-click flag"
    TEST_CHECK_FALSE Test_SimMouseClick(INPUT_MOUSE_BUTTON_LEFT, 42, 52, 2200&&), "third click does not re-fire double-click"

    ' Input hitbox rejects when first click dragged in from outside the target rect
    Input_ConsumeMouseButtonDoubleClick INPUT_MOUSE_BUTTON_LEFT
    TEST_CHECK_FALSE Test_SimMouseGesture(INPUT_MOUSE_BUTTON_LEFT, 10, 10, 40, 40, 3000&&), "drag click 1 does not double-click"
    TEST_CHECK Test_SimMouseGesture(INPUT_MOUSE_BUTTON_LEFT, 40, 40, 40, 40, 3150&&), "second click pairs spatially in Input"
    TEST_CHECK_FALSE Input_IsMouseDoubleClickInRect(INPUT_MOUSE_BUTTON_LEFT, 30, 30, 50, 50), "Input hitbox rejects when first click started outside"
    TEST_CHECK Input_IsMouseDoubleClickInRect(INPUT_MOUSE_BUTTON_LEFT, 10, 10, 50, 50), "Input hitbox accepts when rect encloses both gestures"
    Input_ConsumeMouseButtonDoubleClick INPUT_MOUSE_BUTTON_LEFT

    ' Hovering row 3 without clicking must NOT change selection or steal keyboard focus
    TUI_Begin
    Vector2f_Set 3, 4, __TUI.mousePos
    __TUI.focusedId = 99
    __TUI.hasNavFocus = _TRUE
    Test_SetKey _KEY_DOWN
    act = TUI_ListView(2, 2, 20, 4, items(), 4, sel, scrollOff, hOff, mask(), opts)
    TUI_End
    TEST_CHECK sel = 1, "hover and unfocused Down do not change selection"
    TEST_CHECK act = 0, "hover does not activate"
    TEST_CHECK Test_GetKey = _KEY_DOWN, "unfocused hovered list leaves Down key unconsumed"

    ' Single-click on row 2 selects and focuses list, does NOT activate
    TUI_Begin
    Vector2f_Set 3, 3, __TUI.mousePos
    Vector2f_Set 3, 3, __TUI.mouseDownCell
    Vector2f_Set 3, 3, __TUI.mouseUpCell
    __TUI.mousePressedL = _TRUE
    __TUI.mouseClickedL = _TRUE
    __TUI.mouseDoubleClickedL = _FALSE
    Test_SetKey 0
    act = TUI_ListView(2, 2, 20, 4, items(), 4, sel, scrollOff, hOff, mask(), opts)
    TUI_End
    TEST_CHECK sel = 2, "single-click selects row 2"
    TEST_CHECK act = 0, "single-click does not activate row 2"
    TEST_CHECK __TUI.focusedId = 1 _ANDALSO __TUI.hasNavFocus, "single-click focuses list"

    ' Cross-row double-click (click 1 on row 2, click 2 on row 3) selects row 3 but must NOT activate it
    TUI_Begin
    Vector2f_Set 3, 4, __TUI.mousePos
    Vector2f_Set 3, 3, __TUI.mousePrevClickLT
    Vector2f_Set 3, 3, __TUI.mousePrevClickRB
    Vector2f_Set 3, 4, __TUI.mouseDownCell
    Vector2f_Set 3, 4, __TUI.mouseUpCell
    __TUI.mousePressedL = _TRUE
    __TUI.mouseClickedL = _TRUE
    __TUI.mouseDoubleClickedL = _TRUE
    act = TUI_ListView(2, 2, 20, 4, items(), 4, sel, scrollOff, hOff, mask(), opts)
    TUI_End
    TEST_CHECK sel = 3 _ANDALSO act = 0, "cross-row double-click selects row 3 without activating"

    ' Dragged click 1 (row 2 -> row 3) paired with click 2 on row 3 must NOT activate row 3
    TUI_Begin
    Vector2f_Set 3, 4, __TUI.mousePos
    Vector2f_Set 3, 3, __TUI.mousePrevClickLT
    Vector2f_Set 3, 4, __TUI.mousePrevClickRB
    Vector2f_Set 3, 4, __TUI.mouseDownCell
    Vector2f_Set 3, 4, __TUI.mouseUpCell
    __TUI.mousePressedL = _TRUE
    __TUI.mouseClickedL = _TRUE
    __TUI.mouseDoubleClickedL = _TRUE
    act = TUI_ListView(2, 2, 20, 4, items(), 4, sel, scrollOff, hOff, mask(), opts)
    TUI_End
    TEST_CHECK act = 0, "double-click with first press on another row does not activate"

    ' Double-click entirely inside row 3 activates row 3 and consumes both flags
    TUI_Begin
    Vector2f_Set 3, 4, __TUI.mousePos
    Vector2f_Set 3, 4, __TUI.mousePrevClickLT
    Vector2f_Set 3, 4, __TUI.mousePrevClickRB
    Vector2f_Set 3, 4, __TUI.mouseDownCell
    Vector2f_Set 3, 4, __TUI.mouseUpCell
    __TUI.mousePressedL = _TRUE
    __TUI.mouseClickedL = _TRUE
    __TUI.mouseDoubleClickedL = _TRUE
    act = TUI_ListView(2, 2, 20, 4, items(), 4, sel, scrollOff, hOff, mask(), opts)
    TEST_CHECK_FALSE __TUI.mouseDoubleClickedL, "TUI_ConsumeClick clears mouseDoubleClickedL"
    TUI_End
    TEST_CHECK sel = 3 _ANDALSO act = 3, "double-click inside row 3 selects and activates row 3"

    ' Vertical scroll clears pending double-click state so next click on shifted row cannot pair
    DIM sItems(1 TO 6) AS STRING
    DIM si AS LONG
    FOR si = 1 TO 6
        sItems(si) = "Row " + _TOSTR$(si)
    NEXT si
    TEST_CHECK_FALSE Test_SimMouseClick(INPUT_MOUSE_BUTTON_LEFT, 24, 24, 5000&&), "seed pending click before scroll"
    TUI_Begin
    __TUI.focusedId = 1
    __TUI.hasNavFocus = _TRUE
    __TUI.mousePressedL = _FALSE
    __TUI.mouseClickedL = _FALSE
    __TUI.mouseDoubleClickedL = _FALSE
    Test_SetKey _KEY_PAGEDOWN
    act = TUI_ListView(2, 2, 20, 4, sItems(), 6, sel, scrollOff, hOff, mask(), opts)
    TUI_End
    TEST_CHECK scrollOff > 1, "PageDown scrolled list viewport"
    TEST_CHECK_FALSE Test_SimMouseClick(INPUT_MOUSE_BUTTON_LEFT, 24, 24, 5100&&), "scroll cleared pending click pairing"
    scrollOff = 1
    sel = 3

    ' Focused list handles Down arrow and Enter
    TUI_Begin
    __TUI.focusedId = 1
    __TUI.hasNavFocus = _TRUE
    __TUI.mousePressedL = _FALSE
    __TUI.mouseClickedL = _FALSE
    __TUI.mouseDoubleClickedL = _FALSE
    Test_SetKey _KEY_DOWN
    act = TUI_ListView(2, 2, 20, 4, items(), 4, sel, scrollOff, hOff, mask(), opts)
    TUI_End
    TEST_CHECK sel = 4, "focused Down arrow moves selection to row 4"

    TUI_Begin
    __TUI.focusedId = 1
    __TUI.hasNavFocus = _TRUE
    Test_SetKey INPUT_KEY_ENTER
    act = TUI_ListView(2, 2, 20, 4, items(), 4, sel, scrollOff, hOff, mask(), opts)
    TUI_End
    TEST_CHECK act = 4, "focused Enter activates selected row 4"

    ' Even with hoverSelect=_TRUE, a stationary mouse pointer must not hijack keyboard selection
    opts.hoverSelect = _TRUE
    sel = 4
    TUI_Begin
    __TUI.focusedId = 1
    __TUI.hasNavFocus = _TRUE
    Vector2f_Set 3, 2, __TUI.mousePos
    Vector2f_Set 3, 2, __TUI.prevMousePos
    Test_SetKey 0
    act = TUI_ListView(2, 2, 20, 4, items(), 4, sel, scrollOff, hOff, mask(), opts)
    TUI_End
    TEST_CHECK sel = 4, "stationary mouse does not snap selection when hoverSelect is enabled"

    Test_SetKey 0
    _FREEIMAGE surf
    TEST_CASE_END
END SUB

'$INCLUDE:'../source/Bounds2f.bm'
'$INCLUDE:'../source/Input.bm'
'$INCLUDE:'../source/Time.bm'
'$INCLUDE:'../source/TUI.bm'
'$INCLUDE:'../source/Vector2f.bm'

''' @brief Test helper injecting a synthetic pending key code into Input state (defined after Input.bm).
''' @param k Key code to inject (0 clears pending key).
SUB Test_SetKey (k AS LONG)
    SHARED __Input AS __Input
    __Input.kbdKeyCode = k
END SUB

''' @brief Test helper reading the current pending key code from Input state.
''' @return Pending key code, or 0 if consumed/none.
FUNCTION Test_GetKey () AS LONG
    SHARED __Input AS __Input
    Test_GetKey = __Input.kbdKeyCode
END FUNCTION

''' @brief Test helper running Input's double-click pairing rule for a click gesture (press -> release).
''' @param button Mouse button index.
''' @param downX Press X coordinate in pixels.
''' @param downY Press Y coordinate in pixels.
''' @param upX Release X coordinate in pixels.
''' @param upY Release Y coordinate in pixels.
''' @param clickMs Click timestamp in milliseconds.
''' @return _TRUE when Input records a double-click event.
FUNCTION Test_SimMouseGesture (button AS LONG, downX AS SINGLE, downY AS SINGLE, upX AS SINGLE, upY AS SINGLE, clickMs AS _INTEGER64) AS _BYTE
    SHARED __Input AS __Input
    Vector2f_Set downX, downY, __Input.mse.button(button).downPosition
    Vector2f_Set upX, upY, __Input.mse.button(button).upPosition
    __Input.mse.button(button).clickedBounds.lt = __Input.mse.button(button).downPosition
    __Input.mse.button(button).clickedBounds.rb = __Input.mse.button(button).upPosition
    Bounds2f_Sanitize __Input.mse.button(button).clickedBounds
    __Input.mse.button(button).wasClicked = _TRUE
    __Input.mse.button(button).wasDoubleClicked = _FALSE
    DIM elapsedMs AS _INTEGER64: elapsedMs = clickMs - __Input.mse.button(button).lastClickTimeMs
    DIM sameSpot AS _BYTE
    sameSpot = (ABS(upX - __Input.mse.button(button).lastClickPos.x) <= INPUT_MOUSE_DOUBLE_CLICK_DIST) _ANDALSO (ABS(upY - __Input.mse.button(button).lastClickPos.y) <= INPUT_MOUSE_DOUBLE_CLICK_DIST)
    IF __Input.mse.button(button).lastClickTimeMs > 0 _ANDALSO elapsedMs >= 0 _ANDALSO elapsedMs <= INPUT_MOUSE_DOUBLE_CLICK_MS _ANDALSO sameSpot THEN
        __Input.mse.button(button).wasDoubleClicked = _TRUE
        __Input.mse.button(button).lastClickTimeMs = 0
    ELSE
        __Input.mse.button(button).lastClickTimeMs = clickMs
        Vector2f_Set upX, upY, __Input.mse.button(button).lastClickPos
        __Input.mse.button(button).prevClickedBounds = __Input.mse.button(button).clickedBounds
    END IF
    Test_SimMouseGesture = Input_WasMouseButtonDoubleClicked(button)
END FUNCTION

''' @brief Test helper running Input's double-click pairing rule with deterministic coordinates and timestamp.
''' @param button Mouse button index.
''' @param px Click X coordinate in pixels.
''' @param py Click Y coordinate in pixels.
''' @param clickMs Click timestamp in milliseconds.
''' @return _TRUE when Input records a double-click event.
FUNCTION Test_SimMouseClick (button AS LONG, px AS SINGLE, py AS SINGLE, clickMs AS _INTEGER64) AS _BYTE
    Test_SimMouseClick = Test_SimMouseGesture(button, px, py, px, py, clickMs)
END FUNCTION
