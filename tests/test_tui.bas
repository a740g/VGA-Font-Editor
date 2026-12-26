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

'$INCLUDE:'../source/Bounds2f.bm'
'$INCLUDE:'../source/Input.bm'
'$INCLUDE:'../source/Time.bm'
'$INCLUDE:'../source/TUI.bm'
'$INCLUDE:'../source/Vector2f.bm'
