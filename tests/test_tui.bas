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
    DIM dummyBtn AS _BYTE: dummyBtn = TUI_ButtonEx(1, 1, 10, "Disabled", _TRUE)
    TUI_SetLastControlHelp "Should not attach"
    TEST_CHECK __TUI.lastWidgetDisabled, "disabled button sets lastWidgetDisabled"
    TEST_CHECK LEN(TUI_GetHelp) = 0, "disabled control help is ignored"

    ' Verify TUI_MenuPopupEx skips disabled item 1 and selects first enabled item (3), and rejects click on disabled item 1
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
    DIM res AS LONG: res = TUI_MenuPopupEx(2, 2, items(), 3, sel, mask)
    TEST_CHECK res = 0, "clicking disabled menu item returns 0"
    TEST_CHECK sel = 3, "selection skips disabled item and separator to item 3"
    TEST_CHECK __TUI.menuOpen, "menuOpen flag set while popup active"

    ' Press on item 1 (row 3), drag & release on enabled item 3 (row 5) must NOT trigger item 3
    __TUI.mouseClickedL = _TRUE
    Vector2f_Set 4, 5, __TUI.mousePos
    Vector2f_Set 4, 3, __TUI.mouseDownCell
    Vector2f_Set 4, 5, __TUI.mouseUpCell
    res = TUI_MenuPopupEx(2, 2, items(), 3, sel, 0~&)
    TEST_CHECK res = 0, "press-drag-release across menu items does not click target"
    TEST_CHECK_FALSE __TUI.mouseClickedL, "mismatched drag click is consumed"

    ' Press and release both inside enabled item 3 (row 5) MUST trigger item 3
    __TUI.mouseClickedL = _TRUE
    Vector2f_Set 4, 5, __TUI.mousePos
    Vector2f_Set 4, 5, __TUI.mouseDownCell
    Vector2f_Set 4, 5, __TUI.mouseUpCell
    res = TUI_MenuPopupEx(2, 2, items(), 3, sel, 0~&)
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
    DIM disBtn AS _BYTE: disBtn = TUI_ButtonEx(1, 1, 10, "&Disabled", _TRUE)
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
    DIM mRes AS LONG: mRes = TUI_MenuPopupEx(2, 2, mItems(), 3, mSel, mMask)
    TEST_CHECK mRes = 0, "disabled menu item ignores its mnemonic key"

    Test_SetKey ASC_LOWER_E
    mRes = TUI_MenuPopupEx(2, 2, mItems(), 3, mSel, mMask)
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
    DIM dummyClose AS _BYTE: dummyClose = TUI_Button(5, 5, 12, "&Close")
    TEST_CHECK __TUI.focusedId = 1, "single modal button focused immediately on open"
    TEST_CHECK __TUI.hasNavFocus, "single modal button activates nav focus immediately"
    TUI_ModalEnd
    TUI_End

    TUI_SetModalState _FALSE, 0, 0, 0, 0

    ' Non-modal screen with multiple disabled buttons and 1 enabled button gives it focus
    TUI_Begin
    __TUI.hasNavFocus = _FALSE
    __TUI.focusedId = 0
    DIM d1 AS _BYTE: d1 = TUI_ButtonEx(1, 1, 10, "Dis1", _TRUE)
    DIM d2 AS _BYTE: d2 = TUI_ButtonEx(1, 5, 10, "Dis2", _TRUE)
    DIM e1 AS _BYTE: e1 = TUI_ButtonEx(1, 9, 10, "Only", _FALSE)
    TUI_End
    TEST_CHECK __TUI.focusedId = 1, "single enabled control receives focus"
    TEST_CHECK __TUI.hasNavFocus, "single enabled control turns on nav focus"

    ' Focus sitting on a disabled scrollbar advances forward to next enabled focusable control
    TUI_Begin
    __TUI.hasNavFocus = _TRUE
    __TUI.focusedId = 2
    __TUI.navPrev = _FALSE
    DIM b1 AS _BYTE: b1 = TUI_Button(1, 1, 10, "First") ' ID 1
    DIM sb AS LONG: sb = TUI_ScrollBarV(20, 1, 5, 1, 5, 3) ' ID 2 (disabled: total <= page)
    DIM b2 AS _BYTE: b2 = TUI_Button(1, 5, 10, "Next") ' ID 3
    TUI_End
    TEST_CHECK __TUI.focusedId = 3, "focus skips disabled scrollbar forward to next enabled control"

    ' When focused past the last enabled focusable control, focus wraps to the first enabled control
    TUI_Begin
    __TUI.hasNavFocus = _TRUE
    __TUI.focusedId = 3
    __TUI.navPrev = _FALSE
    b1 = TUI_Button(1, 1, 10, "First") ' ID 1
    b2 = TUI_Button(1, 5, 10, "Second") ' ID 2
    sb = TUI_ScrollBarV(20, 1, 5, 1, 5, 3) ' ID 3 (disabled)
    TUI_End
    TEST_CHECK __TUI.focusedId = 1, "focus past last enabled control wraps to first enabled control"

    ' With Shift+Tab (navPrev) on disabled scrollbar between two enabled buttons, focus moves back to First
    TUI_Begin
    __TUI.hasNavFocus = _TRUE
    __TUI.focusedId = 2
    __TUI.navPrev = _TRUE
    b1 = TUI_Button(1, 1, 10, "First") ' ID 1
    sb = TUI_ScrollBarV(20, 1, 5, 1, 5, 3) ' ID 2 (disabled)
    b2 = TUI_Button(1, 5, 10, "Second") ' ID 3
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
    DIM bgBtn AS _BYTE: bgBtn = TUI_Button(1, 1, 10, "Behind")
    TEST_CHECK_FALSE bgBtn, "background button cannot click while prevMenuOpen"
    TUI_SetLastControlHelp "Behind help"
    TEST_CHECK LEN(TUI_GetHelp) = 0, "background help suppressed while prevMenuOpen"
    TEST_CHECK_FALSE TUI_Shortcut(TUI_KEY_F1, TUI_MOD_NONE), "TUI_Shortcut blocked while prevMenuOpen"
    TUI_End

    ' Backward focus transfer via click or __TUI_SetFocus (e.g. Alt+W from Height back to Width spinner) must stick across TUI_End
    TUI_SetModalState _TRUE, 1, 1, 40, 14
    TUI_Begin
    TUI_ModalBegin
    DIM spW AS LONG: spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", 8, 3, 32, 1) ' ID 1
    DIM spH AS LONG: spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", 16, 4, 64, 1) ' ID 2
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
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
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
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1) ' dec=17..19, val=20..24, inc=25..27
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1) ' ID 2
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1) ' ID 3
    TUI_ModalEnd
    TUI_End
    TEST_CHECK __TUI.focusedId = 1, "initial focus on Width spinner"

    ' Click Width value field -> enters edit mode with select-to-replace
    TUI_Begin
    __TUI.mousePressedL = _TRUE
    __TUI.mouseClickedL = _FALSE
    Vector2f_Set 21, 3, __TUI.mousePos
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK __TUI.spinnerEditId = 1, "clicking value field starts edit mode"
    TEST_CHECK __TUI.spinnerEditReplace, "clicking value field arms replace-on-first-digit"

    ' Type '9', '9', Enter -> clamps 99 to maxVal 32
    TUI_Begin
    __TUI.mousePressedL = _FALSE
    Test_SetKey INPUT_KEY_9
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK __TUI.spinnerEditText = "9", "first digit replaces existing value"

    TUI_Begin
    Test_SetKey INPUT_KEY_9
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK __TUI.spinnerEditText = "99", "second digit appends"

    TUI_Begin
    Test_SetKey INPUT_KEY_ENTER
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK spW = 32, "Enter commits and clamps 99 to max 32"
    TEST_CHECK __TUI.spinnerEditId = 0, "Enter exits edit mode"

    ' Direct digit typing while focused (no click) -> type '1', Enter -> clamps 1 to min 3
    TUI_Begin
    Test_SetKey INPUT_KEY_1
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK __TUI.spinnerEditId = 1, "digit on focused spinner enters edit mode"
    TEST_CHECK __TUI.spinnerEditText = "1", "direct digit starts new edit text"

    TUI_Begin
    Test_SetKey INPUT_KEY_ENTER
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK spW = 3, "Enter commits and clamps 1 to min 3"

    ' Escape reverts uncommitted edit and consumes Escape key
    TUI_Begin
    Test_SetKey INPUT_KEY_2
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_Begin
    Test_SetKey INPUT_KEY_ESCAPE
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK spW = 3, "Escape reverts to original value 3"
    TEST_CHECK Test_GetKey = 0, "Escape consumed while exiting spinner edit mode"

    ' Clicking outside commits and clamps, and clicking [-] commits before stepping
    TUI_Begin
    Test_SetKey INPUT_KEY_9
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_Begin
    Test_SetKey INPUT_KEY_9
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_Begin
    __TUI.mouseClickedL = _TRUE
    __TUI.mousePressedL = _FALSE
    Vector2f_Set 17, 3, __TUI.mousePos
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK spW = 31, "clicking [-] commits clamped 32 then steps to 31"

    ' Tab commits and clamps while moving focus away
    TUI_Begin
    __TUI.mouseClickedL = _FALSE
    Test_SetKey INPUT_KEY_2
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_Begin
    ' Simulate TUI_Begin having consumed INPUT_KEY_TAB and advanced focus to Height (ID 2)
    __TUI.navNext = _TRUE
    __TUI.focusedId = 2
    __TUI.hasNavFocus = _TRUE
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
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
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_Begin
    Test_SetKey INPUT_KEY_9
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_Begin
    __TUI.mousePressedL = _TRUE
    Vector2f_Set 1, 1, __TUI.mousePos
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK spW = 32, "click outside commits and clamps 99 to max 32"
    TEST_CHECK __TUI.spinnerEditId = 0, "click outside exits spinner edit mode"

    ' External value change (e.g. preset button via Alt+8) discards abandoned edit buffer instead of reverting
    TUI_Begin
    __TUI.focusedId = 1
    Test_SetKey INPUT_KEY_5
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_ClearTextInputFocus
    spW = 8
    TUI_Begin
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK spW = 8, "external value change discards abandoned spinner edit buffer"

    ' Negative range spinner accepts '-', clamps '-99' to -20
    TUI_Begin
    __TUI.focusedId = 3
    __TUI.hasNavFocus = _TRUE
    Test_SetKey INPUT_KEY_MINUS
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_Begin
    Test_SetKey INPUT_KEY_9
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_Begin
    Test_SetKey INPUT_KEY_9
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TUI_Begin
    Test_SetKey INPUT_KEY_ENTER
    TUI_ModalBegin
    spW = TUI_NumberSpinner(3, 3, "Glyph &Width :", spW, 3, 32, 1)
    spH = TUI_NumberSpinner(3, 5, "Glyph &Height:", spH, 4, 64, 1)
    spNeg = TUI_NumberSpinner(3, 7, "Offset       :", spNeg, -20, 20, 1)
    TUI_ModalEnd
    TUI_End
    TEST_CHECK spNeg = -20, "negative spinner clamps -99 to -20"

    TUI_SetModalState _FALSE, 0, 0, 0, 0
    Test_SetKey 0
    _FREEIMAGE surf
    TEST_CASE_END
END SUB

''' @brief Verifies TUI_Slider and TUI_ProgressBar never render outside [x .. x + w - 1] (including percentage text).
SUB Test_SliderAndProgressBounds ()
    TEST_CASE_BEGIN "Slider and ProgressBar strict total-width bounds"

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

    ' Check TUI_Slider(5, 2, 39, 128!, 1!, 255!, "&THR") -> strictly cols 5..43 (pixels 32..343)
    CLS , SENTINEL
    TUI_Begin
    DIM sVal AS SINGLE: sVal = TUI_Slider(5, 2, 39, 128!, 1!, 255!, "&THR")
    TUI_End
    _SOURCE surf
    TEST_CHECK POINT(TUI_CellToPixelX(4) + 7, TUI_CellToPixelY(2) + 8) = SENTINEL, "slider does not draw left of x"
    TEST_CHECK POINT(TUI_CellToPixelX(44), TUI_CellToPixelY(2) + 8) = SENTINEL, "slider does not draw right of x+w-1"
    TEST_CHECK POINT(TUI_CellToPixelX(43) + 7, TUI_CellToPixelY(2) + 8) <> SENTINEL, "slider percentage reaches right edge x+w-1"

    ' Narrow TUI_Slider(5, 2, 10, 100!, 0!, 100!, "THR") drops label cleanly and stays inside cols 5..14
    CLS , SENTINEL
    TUI_Begin
    sVal = TUI_Slider(5, 2, 10, 100!, 0!, 100!, "THR")
    TUI_End
    _SOURCE surf
    TEST_CHECK POINT(TUI_CellToPixelX(4) + 7, TUI_CellToPixelY(2) + 8) = SENTINEL, "narrow slider does not draw left of x"
    TEST_CHECK POINT(TUI_CellToPixelX(15), TUI_CellToPixelY(2) + 8) = SENTINEL, "narrow slider does not draw right of x+w-1"

    ' Very narrow TUI_Slider(5, 2, 6, 50!, 0!, 100!, "THR") omits percentage and stays inside cols 5..10
    CLS , SENTINEL
    TUI_Begin
    sVal = TUI_Slider(5, 2, 6, 50!, 0!, 100!, "THR")
    TUI_End
    _SOURCE surf
    TEST_CHECK POINT(TUI_CellToPixelX(11), TUI_CellToPixelY(2) + 8) = SENTINEL, "minimal slider omits percentage beyond x+w-1"

    ' Check TUI_ProgressBar(5, 4, 20, 0!, 0!, "POS:") -> strictly cols 5..24 (even "---%" case)
    CLS , SENTINEL
    TUI_Begin
    DIM pbVal AS LONG: pbVal = TUI_ProgressBar(5, 4, 20, 0!, 0!, "POS:")
    TUI_End
    _SOURCE surf
    TEST_CHECK POINT(TUI_CellToPixelX(4) + 7, TUI_CellToPixelY(4) + 8) = SENTINEL, "progress bar does not draw left of x"
    TEST_CHECK POINT(TUI_CellToPixelX(25), TUI_CellToPixelY(4) + 8) = SENTINEL, "progress bar (---%) does not draw right of x+w-1"

    ' Check TUI_ProgressBar(5, 4, 10, 50!, 100!, "POS:") drops label and stays inside cols 5..14
    CLS , SENTINEL
    TUI_Begin
    pbVal = TUI_ProgressBar(5, 4, 10, 50!, 100!, "POS:")
    TUI_End
    _SOURCE surf
    TEST_CHECK POINT(TUI_CellToPixelX(15), TUI_CellToPixelY(4) + 8) = SENTINEL, "narrow progress bar does not draw right of x+w-1"

    _DEST oldDest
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
