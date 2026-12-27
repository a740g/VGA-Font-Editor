'-----------------------------------------------------------------------------------------------------------------------
' Immediate-Mode Text User Interface for QB64-PE (32-bpp Graphics Mode)
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'Bounds2f.bi'
'$INCLUDE:'Vector2f.bi'

' Standard 16-color VGA palette constants (opaque 32-bpp ARGB)
CONST TUI_COLOR_BLACK~& = &HFF000000~&
CONST TUI_COLOR_BLUE~& = &HFF0000AA~&
CONST TUI_COLOR_GREEN~& = &HFF00AA00~&
CONST TUI_COLOR_CYAN~& = &HFF00AAAA~&
CONST TUI_COLOR_RED~& = &HFFAA0000~&
CONST TUI_COLOR_MAGENTA~& = &HFFAA00AA~&
CONST TUI_COLOR_BROWN~& = &HFFAA5500~&
CONST TUI_COLOR_WHITE~& = &HFFAAAAAA~&
CONST TUI_COLOR_GRAY~& = &HFF555555~&
CONST TUI_COLOR_LIGHT_BLUE~& = &HFF5555FF~&
CONST TUI_COLOR_LIGHT_GREEN~& = &HFF55FF55~&
CONST TUI_COLOR_LIGHT_CYAN~& = &HFF55FFFF~&
CONST TUI_COLOR_LIGHT_RED~& = &HFFFF5555~&
CONST TUI_COLOR_LIGHT_MAGENTA~& = &HFFFF55FF~&
CONST TUI_COLOR_YELLOW~& = &HFFFFFF55~&
CONST TUI_COLOR_BRIGHT_WHITE~& = &HFFFFFFFF~&

' Semantic dark-slate theme palette (single source of truth for all TUI controls)
CONST TUI_THEME_SURFACE_BG~& = &HFF141920~& ' Main canvas / panel interior
CONST TUI_THEME_CHROME_BG~& = &HFF2A3441~& ' Menu / header / footer status bars
CONST TUI_THEME_TEXT_FG~& = &HFFD8DEE9~& ' Standard body & label text
CONST TUI_THEME_TEXT_BRIGHT_FG~& = &HFFFFFFFF~&
CONST TUI_THEME_MUTED_FG~& = &HFF647082~& ' Disabled / secondary on surface
CONST TUI_THEME_MUTED_ON_CHROME_FG~& = &HFF8A98AA~& ' Disabled / secondary on chrome
CONST TUI_THEME_TRACK_FG~& = &HFF98A6B8~& ' Scrollbar tracks, resting steppers & caps
CONST TUI_THEME_BORDER_HI~& = &HFFB8C6D8~& ' Raised 3D top/left highlight
CONST TUI_THEME_BORDER_LO~& = &HFF445264~& ' Raised 3D bottom/right shadow

' Interactive control states
CONST TUI_THEME_CTRL_BG~& = &HFF24436E~& ' Resting buttons / toggles / tabs
CONST TUI_THEME_CTRL_FG~& = &HFFECEFF4~& ' Resting control caption
CONST TUI_THEME_CTRL_HOVER_BG~& = &HFF2A6F8E~& ' Hover surface (buttons, tabs, steppers, rows)
CONST TUI_THEME_CTRL_HOVER_FG~& = &HFFFFFFFF~&
CONST TUI_THEME_FILL_REST~& = &HFF2E8B9E~& ' Resting bar fill & scrollbar thumb
CONST TUI_THEME_FILL_HOVER~& = &HFF4CD3E8~& ' Brightened hover bar fill & thumb
CONST TUI_THEME_ACTIVE_ACCENT~& = &HFFFFCC4D~& ' Active press / drag highlight
CONST TUI_THEME_ACTIVE_TEXT_FG~& = &HFF141920~& ' High-contrast glyph on accent / selection
CONST TUI_THEME_FOCUS_BG~& = &HFF1F5DA8~& ' Unified keyboard focus fill
CONST TUI_THEME_FOCUS_FG~& = &HFFFFFFFF~&

' Toggle & selection semantics
CONST TUI_THEME_ON_BG~& = &HFF227A4B~& ' Active toggle
CONST TUI_THEME_ON_HOVER_BG~& = &HFF2FA866~& ' Brightened hover for active toggle
CONST TUI_THEME_SEL_BG~& = &HFFD8DEE9~& ' Selected list row background
CONST TUI_THEME_SEL_FG~& = &HFF141920~& ' Selected list row text
CONST TUI_THEME_HEADER_BG~& = &HFF2E6E8E~& ' Table / column header bar
CONST TUI_THEME_HEADER_FG~& = &HFFFFFFFF~&

' Shared semantic status colors
CONST TUI_THEME_STATUS_OK_FG~& = &HFF5CE68A~&
CONST TUI_THEME_STATUS_WARN_FG~& = &HFFFFCC4D~&
CONST TUI_THEME_STATUS_ERR_FG~& = &HFFFF6B6B~&
CONST TUI_THEME_STATUS_MUTE_BG~& = &HFF9E2B2B~&
CONST TUI_THEME_DATA_FG~& = &HFF6CE5FF~&
CONST TUI_THEME_ACCEL_FG~& = &HFFFFCC4D~& ' Accelerator mnemonic highlight on dark surfaces

' Scrubbing rate-limit cool-off interval in seconds
CONST TUI_SCRUB_COOLOFF_SECS# = 0.08#
CONST __TUI_GLYPH_CORNER_BR = CHR$(217) ' Single bottom-right corner

' Modifier bitmask flags for TUI_Shortcut
CONST TUI_MOD_NONE& = 0&
CONST TUI_MOD_CTRL& = 1&
CONST TUI_MOD_SHIFT& = 2&
CONST TUI_MOD_ALT& = 4&

' Common key codes re-exported so TUI callers never need Input.bi
CONST TUI_KEY_ESC& = _KEY_ESC
CONST TUI_KEY_ENTER& = _KEY_ENTER
CONST TUI_KEY_SPACE& = _ASC_SPACE
CONST TUI_KEY_TAB& = _KEY_TAB
CONST TUI_KEY_BACKSPACE& = _KEY_BACKSPACE
CONST TUI_KEY_DELETE& = _KEY_DELETE
CONST TUI_KEY_INSERT& = _KEY_INSERT
CONST TUI_KEY_HOME& = _KEY_HOME
CONST TUI_KEY_END& = _KEY_END
CONST TUI_KEY_PAGEUP& = _KEY_PAGEUP
CONST TUI_KEY_PAGEDOWN& = _KEY_PAGEDOWN
CONST TUI_KEY_LEFT& = _KEY_LEFT
CONST TUI_KEY_RIGHT& = _KEY_RIGHT
CONST TUI_KEY_UP& = _KEY_UP
CONST TUI_KEY_DOWN& = _KEY_DOWN
CONST TUI_KEY_F1& = _KEY_F1
CONST TUI_KEY_F2& = _KEY_F2
CONST TUI_KEY_F3& = _KEY_F3
CONST TUI_KEY_F4& = _KEY_F4
CONST TUI_KEY_F5& = _KEY_F5
CONST TUI_KEY_F6& = _KEY_F6
CONST TUI_KEY_F7& = _KEY_F7
CONST TUI_KEY_F8& = _KEY_F8
CONST TUI_KEY_F9& = _KEY_F9
CONST TUI_KEY_F10& = _KEY_F10
CONST TUI_KEY_F11& = _KEY_F11
CONST TUI_KEY_F12& = _KEY_F12

TYPE __TUI_Context
    initialized AS _BYTE
    inFrame AS _BYTE
    targetImg AS LONG ' 32-bpp target image handle (0 = main screen, < -1 = offscreen)
    savedDest AS LONG ' Caller _DEST restored in TUI_End
    savedFont AS LONG ' Caller _FONT on targetImg restored in TUI_End
    uiFont AS LONG ' Built-in CP437 UI font (default 16)
    cellW AS LONG ' Cell pixel width (default 8)
    cellH AS LONG ' Cell pixel height (default 16)
    originX AS LONG ' Top-left pixel X of cell (1, 1)
    originY AS LONG ' Top-left pixel Y of cell (1, 1)
    widgetCount AS LONG ' Current frame auto-incremented widget counter
    totalWidgets AS LONG ' Total interactive widgets from previous frame
    focusedId AS LONG ' Currently focused widget ID (1..totalWidgets)
    hotId AS LONG ' Currently hovered widget ID
    activeId AS LONG ' Widget currently being pressed or dragged
    activePart AS LONG ' Active sub-part (__TUI_PART_*)
    mousePos AS Vector2f ' Current mouse position (1-based character column/row)
    mouseDownCell AS Vector2f ' Left-button press position in 1-based cell coords
    mouseUpCell AS Vector2f ' Left-button release position in 1-based cell coords
    mousePressedL AS _BYTE ' Left mouse button pressed down this frame
    mouseClickedL AS _BYTE ' Left mouse button released (clicked) this frame
    mouseDownL AS _BYTE ' Left mouse button held down this frame
    mousePressedR AS _BYTE ' Right mouse button pressed down this frame
    mouseClickedR AS _BYTE ' Right mouse button released (clicked) this frame
    navNext AS _BYTE ' Advance focus (Tab, Gamepad RB)
    navPrev AS _BYTE ' Retreat focus (Shift+Tab, Gamepad LB)
    navConfirm AS _BYTE ' Trigger focused widget (Enter, Space, Gamepad A)
    hasNavFocus AS _BYTE ' True when keyboard/gamepad focus indicator is active
    lastScrubTime AS _INTEGER64 ' Tick timestamp (ms) of last seek scrub (-1 = reset)
    prevMousePos AS Vector2f ' Previous frame mouse position
    modalActive AS _BYTE ' True when a modal dialog is currently presented
    modalBounds AS Bounds2f ' Bounding rectangle of the active modal dialog
    inModal AS _BYTE ' True while currently executing inside the modal dialog
    modalFirstWidgetId AS LONG ' First widget ID registered inside active modal
    modalLastWidgetId AS LONG ' Last widget ID registered inside active modal
    textInputActive AS _BYTE ' True when a TUI_TextInput widget is focused this frame
    activeTextInputId AS LONG ' Widget ID of focused text input (0 = none)
    spinnerEditId AS LONG ' Widget ID of TUI_NumberSpinner currently holding an edit buffer (0 = none)
    spinnerEditOrigVal AS LONG ' Initial spinner value when editing started (for Escape revert / external change check)
    spinnerEditReplace AS _BYTE ' True while the spinner's existing value is selected to be replaced on first digit
    spinnerEditText AS STRING ' Uncommitted text buffer for the active editable TUI_NumberSpinner
    hotMenuIdx AS LONG ' Currently hovered 1-based menu bar item (0 = none)
    menuOpen AS _BYTE ' True when a menu popup is currently open
    prevMenuOpen AS _BYTE ' True if a menu popup was open on the previous frame
    showAccel AS _BYTE ' True while Alt (without Ctrl/AltGr) is held to reveal mnemonics
    pendingFocusNext AS _BYTE ' True after a non-focusable control's accelerator fired this frame
    modalNeedsInitFocus AS _BYTE ' True on the frame a modal opens so its first enabled control takes focus
    focusableCount AS LONG ' Enabled focusable widgets registered in the active scope this frame
    firstFocusableId AS LONG ' First enabled focusable widget ID in the active scope
    lastFocusableId AS LONG ' Last enabled focusable widget ID in the active scope
    nextFocusableId AS LONG ' First enabled focusable widget ID >= focusedId
    prevFocusableId AS LONG ' Last enabled focusable widget ID <= focusedId
    focusValidThisFrame AS _BYTE ' True when focusedId matched an enabled focusable widget this frame
    lastWidgetDisabled AS _BYTE ' True when the previous widget returned early as disabled
    helpText AS STRING ' Context-sensitive status help for hovered/focused control
    helpPriority AS LONG ' 0 = none, 1 = focused, 2 = hovered/explicit
    wheelAccumProgress AS DOUBLE ' Sub-step wheel accumulator for TUI_ProgressBar
    wheelAccumProgressId AS LONG ' Widget ID owning wheelAccumProgress
    wheelAccumV AS DOUBLE ' Sub-step wheel accumulator for TUI_ScrollBarVEx
    wheelAccumVId AS LONG ' Widget ID owning wheelAccumV
    wheelAccumH AS DOUBLE ' Sub-step wheel accumulator for TUI_ScrollBarHEx
    wheelAccumHId AS LONG ' Widget ID owning wheelAccumH
    thumbDragOffset AS LONG ' Cell offset from thumb start where drag began
    thumbDragStartPos AS LONG ' Mouse coordinate (row or col) where thumb drag began
    thumbDragStartOffset AS LONG ' Scroll offset where thumb drag began
END TYPE

DIM __TUI AS __TUI_Context

' Options for TUI_ListViewEx unified scrollable list/table control
TYPE TUI_ListOptions
    activeIdx AS LONG ' 1-based active item index (0 = none)
    activeMarker AS STRING * 2 ' Prefix marker rendered for activeIdx (e.g. CHR$(16) + " ")
    showRowNumbers AS _BYTE ' _TRUE = prepend non-scrolling "001. " index before item text
    hoverSelect AS _BYTE ' _TRUE = hovering a row updates selectedIdx
    showHScroll AS _BYTE ' _TRUE = render paired horizontal scrollbar on row y + h
    hPageLen AS LONG ' Visible horizontal columns of scrollable item text
    hContentLen AS LONG ' Total horizontal columns across items
    gapWidth AS LONG ' Blank separator columns between text area and vertical scrollbar (0 or 1)
    hasActiveMask AS _BYTE ' _TRUE = highlight rows whose activeMask(idx) is nonzero
END TYPE

''' @brief Configures the 32-bpp target image, built-in UI font, and pixel origin for TUI rendering.
''' @param targetImg Destination image handle (0 = main screen, or < -1 for offscreen 32-bpp image).
''' @param uiFont Built-in CP437 font handle (typically 16 for 8x16 cells).
''' @param originX Pixel X coordinate corresponding to cell column 1.
''' @param originY Pixel Y coordinate corresponding to cell row 1.
DECLARE SUB TUI_SetSurface (targetImg AS LONG, uiFont AS LONG, originX AS LONG, originY AS LONG)

''' @brief Converts a 1-based character column to its left pixel X coordinate on the configured surface.
''' @param cellX 1-based character column.
''' @return Pixel X coordinate.
DECLARE FUNCTION TUI_CellToPixelX (cellX AS LONG) AS LONG

''' @brief Converts a 1-based character row to its top pixel Y coordinate on the configured surface.
''' @param cellY 1-based character row.
''' @return Pixel Y coordinate.
DECLARE FUNCTION TUI_CellToPixelY (cellY AS LONG) AS LONG

''' @brief Converts a pixel X coordinate to a 1-based character column on the configured surface.
''' @param pixelX Pixel X coordinate.
''' @return 1-based character column.
DECLARE FUNCTION TUI_PixelToCellX (pixelX AS SINGLE) AS LONG

''' @brief Converts a pixel Y coordinate to a 1-based character row on the configured surface.
''' @param pixelY Pixel Y coordinate.
''' @return 1-based character row.
DECLARE FUNCTION TUI_PixelToCellY (pixelY AS SINGLE) AS LONG

''' @brief Returns a caption string with '&' mnemonic markers stripped and '&&' unescaped to '&'.
''' @param rawText Raw caption or label text containing optional '&' accelerator markers.
''' @return Display text with accelerator markers removed.
DECLARE FUNCTION TUI_StripAccel (rawText AS STRING) AS STRING

''' @brief Reports whether a TUI_TextInput widget currently owns keyboard typing focus.
''' @return _TRUE if single-key application hotkeys should be suppressed.
DECLARE FUNCTION TUI_IsTextInputActive () AS _BYTE

''' @brief Clears focus from any active TUI_TextInput widget.
DECLARE SUB TUI_ClearTextInputFocus ()

''' @brief Sets the current frame's context-sensitive help text directly (e.g. for custom canvases or menus).
''' @param text Short single-line explanation shown in the status bar.
DECLARE SUB TUI_SetHelp (text AS STRING)

''' @brief Attaches context-sensitive help text to the most recently registered widget when hovered or focused.
''' @param text Short single-line explanation shown in the status bar.
DECLARE SUB TUI_SetLastControlHelp (text AS STRING)

''' @brief Returns the active context-sensitive help text for the current frame.
''' @return Help string, or empty string if no control with help is hovered or focused.
DECLARE FUNCTION TUI_GetHelp () AS STRING

''' @brief Returns the 1-based menu bar title index currently hovered by the mouse, or 0 if none.
''' @return Hovered menu bar title index (0 when none).
DECLARE FUNCTION TUI_GetMenuBarHover () AS LONG

''' @brief Reports whether the host window requested closing this frame.
''' @return _TRUE if close was requested, otherwise _FALSE.
DECLARE FUNCTION TUI_WindowShouldClose () AS _BYTE

''' @brief Reports whether one or more files were dropped onto the window this frame.
''' @return _TRUE if dropped files are available, otherwise _FALSE.
''' @note Call _ACCEPTFILEDROP once after creating the graphics screen.
DECLARE FUNCTION TUI_HasDroppedFiles () AS _BYTE

''' @brief Returns the number of files dropped onto the window this frame.
''' @return Dropped file count (0 when none).
DECLARE FUNCTION TUI_GetDroppedFileCount () AS LONG

''' @brief Returns a dropped file path by 1-based index for the current frame.
''' @param index 1-based index (1..TUI_GetDroppedFileCount).
''' @return Dropped file path string, or empty string if out of bounds.
DECLARE FUNCTION TUI_GetDroppedFile (index AS LONG) AS STRING

''' @brief Checks and consumes a modal cancel input (Escape key or gamepad Back/B).
''' @return _TRUE if the active modal should close this frame, otherwise _FALSE.
DECLARE FUNCTION TUI_ModalCancelled () AS _BYTE

''' @brief Checks and consumes a keyboard shortcut when no modal, menu popup, or text input holds focus.
''' @param keyCode ASCII character code (case-insensitive for letters) or TUI_KEY_* constant.
''' @param modMask Bitwise OR of TUI_MOD_CTRL, TUI_MOD_SHIFT, and TUI_MOD_ALT (TUI_MOD_NONE for unmodified).
''' @return _TRUE if the shortcut matched and was consumed, otherwise _FALSE.
DECLARE FUNCTION TUI_Shortcut (keyCode AS LONG, modMask AS LONG) AS _BYTE

''' @brief Declares an interactive pixel-coordinate canvas region routed through TUI modal/menu gating.
''' @param px Left pixel X coordinate of the canvas.
''' @param py Top pixel Y coordinate of the canvas.
''' @param pw Width in pixels.
''' @param ph Height in pixels.
''' @param outLocalX Receives cursor X relative to px (clamped only when hovered).
''' @param outLocalY Receives cursor Y relative to py (clamped only when hovered).
''' @param outPressedL _TRUE if left mouse button was pressed inside the canvas this frame.
''' @param outDownL _TRUE while left mouse button is held down (even after leaving the canvas).
''' @param outPressedR _TRUE if right mouse button was pressed inside the canvas this frame.
''' @param outDownR _TRUE while right mouse button is held down (even after leaving the canvas).
''' @return _TRUE when the mouse cursor is hovering the canvas and input is not blocked by a modal or menu.
DECLARE FUNCTION TUI_Canvas (px AS LONG, py AS LONG, pw AS LONG, ph AS LONG, outLocalX AS LONG, outLocalY AS LONG, outPressedL AS _BYTE, outDownL AS _BYTE, outPressedR AS _BYTE, outDownR AS _BYTE) AS _BYTE

''' @brief Renders a 3D tab bar where clicking or activating a tab selects it, with per-tab disabled mask support.
''' @param x Character column of top-left corner of first tab.
''' @param y Character row of top-left corner of tab bar.
''' @param boxX1 Left column of container border box (or 0 for no box).
''' @param boxY1 Top row of container border box (or 0 for no box).
''' @param boxX2 Right column of container border box (or 0 for no box).
''' @param boxY2 Bottom row of container border box (or 0 for no box).
''' @param tabCaptions() Array of tab caption strings.
''' @param tabCount Number of tabs in tabCaptions().
''' @param selectedIdx In/Out: 1-based index of currently selected tab.
''' @param disabledMask Bitmask where bit (i - 1) is 1 if tab i is disabled, 0 if enabled.
''' @return _TRUE if tab selection changed this frame, _FALSE otherwise.
DECLARE FUNCTION TUI_TabBarEx (x AS LONG, y AS LONG, boxX1 AS LONG, boxY1 AS LONG, boxX2 AS LONG, boxY2 AS LONG, tabCaptions() AS STRING, tabCount AS LONG, selectedIdx AS LONG, disabledMask AS _UNSIGNED LONG) AS _BYTE

''' @brief Renders an interactive 3D tab bar without an outer container box.
''' @param x Character column of top-left corner.
''' @param y Character row of top-left corner.
''' @param tabCaptions() Array of tab caption strings.
''' @param tabCount Number of tabs in tabCaptions().
''' @param selectedIdx In/Out: 1-based index of currently selected tab.
''' @return _TRUE if tab selection changed this frame, _FALSE otherwise.
DECLARE FUNCTION TUI_TabBar (x AS LONG, y AS LONG, tabCaptions() AS STRING, tabCount AS LONG, selectedIdx AS LONG) AS _BYTE

''' @brief Renders an interactive diary tab control with integrated content container box.
''' @param x Character column of top-left corner of first tab.
''' @param y Character row of top-left corner of tab bar.
''' @param boxX1 Left column of container border box.
''' @param boxY1 Top row of container border box.
''' @param boxX2 Right column of container border box.
''' @param boxY2 Bottom row of container border box.
''' @param tabCaptions() Array of tab caption strings.
''' @param tabCount Number of tabs in tabCaptions().
''' @param selectedIdx In/Out: 1-based index of currently selected tab.
''' @return _TRUE if tab selection changed this frame, _FALSE otherwise.
DECLARE FUNCTION TUI_TabControl (x AS LONG, y AS LONG, boxX1 AS LONG, boxY1 AS LONG, boxX2 AS LONG, boxY2 AS LONG, tabCaptions() AS STRING, tabCount AS LONG, selectedIdx AS LONG) AS _BYTE

''' @brief Renders an interactive diary tab control with integrated content container box and disabled bitmask.
''' @param x Character column of top-left corner of first tab.
''' @param y Character row of top-left corner of tab bar.
''' @param boxX1 Left column of container border box.
''' @param boxY1 Top row of container border box.
''' @param boxX2 Right column of container border box.
''' @param boxY2 Bottom row of container border box.
''' @param tabCaptions() Array of tab caption strings.
''' @param tabCount Number of tabs in tabCaptions().
''' @param selectedIdx In/Out: 1-based index of currently selected tab.
''' @param disabledMask Bitmask where bit (i - 1) is 1 if tab i is disabled, 0 if enabled.
''' @return _TRUE if tab selection changed this frame, _FALSE otherwise.
DECLARE FUNCTION TUI_TabControlEx (x AS LONG, y AS LONG, boxX1 AS LONG, boxY1 AS LONG, boxX2 AS LONG, boxY2 AS LONG, tabCaptions() AS STRING, tabCount AS LONG, selectedIdx AS LONG, disabledMask AS _UNSIGNED LONG) AS _BYTE

''' @brief Renders a unified scrollable list/table with optional row numbers, active marker/mask, keyboard navigation, and paired V/H scrollbars.
''' @param x Character column of top-left corner.
''' @param y Character row of top-left corner.
''' @param w Total width including text columns, optional gapWidth, and vertical scrollbar column.
''' @param h Total visible rows.
''' @param items() 1-based array of item strings (scrollable portion).
''' @param totalItems Number of valid items in items().
''' @param selectedIdx In/Out: 1-based selected item index.
''' @param scrollOffset In/Out: 1-based top visible item index.
''' @param hScrollOffset In/Out: 1-based horizontal text scroll offset.
''' @param activeMask() Optional 1-based byte array highlighting active rows when opts.hasActiveMask is true.
''' @param opts Visual and behavioral list options.
''' @return 1-based index of item activated by mouse click or Enter, or 0 if none.
DECLARE FUNCTION TUI_ListViewEx (x AS LONG, y AS LONG, w AS LONG, h AS LONG, items() AS STRING, totalItems AS LONG, selectedIdx AS LONG, scrollOffset AS LONG, hScrollOffset AS LONG, activeMask() AS _BYTE, opts AS TUI_ListOptions) AS LONG

''' @brief Renders a scrollable selection list with item hover, selection, and scrollbar.
''' @param x Character column of top-left corner.
''' @param y Character row of top-left corner.
''' @param w Total list width in characters.
''' @param h Total visible lines.
''' @param items() Array of string items.
''' @param totalItems Number of valid items in items().
''' @param selectedIdx In/Out: 1-based index of currently selected item.
''' @param scrollOffset In/Out: 1-based index of top visible item.
''' @param hScrollOffset 1-based horizontal text scroll offset.
''' @return 1-based index of item activated by mouse click or Enter, or 0 if none.
DECLARE FUNCTION TUI_ScrollListEx (x AS LONG, y AS LONG, w AS LONG, h AS LONG, items() AS STRING, totalItems AS LONG, selectedIdx AS LONG, scrollOffset AS LONG, hScrollOffset AS LONG) AS LONG

''' @brief Renders a scrollable selection list with item hover, selection, and scrollbar.
''' @param x Character column of top-left corner.
''' @param y Character row of top-left corner.
''' @param w Total list width in characters.
''' @param h Total visible lines.
''' @param items() Array of string items.
''' @param totalItems Number of valid items in items().
''' @param selectedIdx In/Out: 1-based index of currently selected item.
''' @param scrollOffset In/Out: 1-based index of top visible item.
''' @return 1-based index of item activated by mouse click, or 0 if none.
DECLARE FUNCTION TUI_ScrollList (x AS LONG, y AS LONG, w AS LONG, h AS LONG, items() AS STRING, totalItems AS LONG, selectedIdx AS LONG, scrollOffset AS LONG) AS LONG

''' @brief Starts a new Immediate-Mode TUI frame, binding the 32-bpp surface/UI font and converting mouse coords to cells.
DECLARE SUB TUI_Begin ()

''' @brief Ends the Immediate-Mode TUI frame, clamping focus and restoring caller _DEST and _FONT.
DECLARE SUB TUI_End ()

''' @brief Explicitly consumes the left mouse button click event for the rest of the frame.
DECLARE SUB TUI_ConsumeClick ()

''' @brief Configures modal dialog state for the current TUI frame.
''' @param active _TRUE if a modal dialog is presented, _FALSE otherwise.
''' @param x Character column of top-left corner of modal dialog.
''' @param y Character row of top-left corner of modal dialog.
''' @param w Total width in characters of modal dialog.
''' @param h Total height in characters of modal dialog.
DECLARE SUB TUI_SetModalState (active AS _BYTE, x AS LONG, y AS LONG, w AS LONG, h AS LONG)

''' @brief Marks the beginning of widgets belonging to the active modal dialog.
DECLARE SUB TUI_ModalBegin ()

''' @brief Marks the end of widgets belonging to the active modal dialog and absorbs unhandled events.
DECLARE SUB TUI_ModalEnd ()

''' @brief Tests if the left mouse button was clicked inside a cell-coordinate rectangle, respecting active modal state.
''' @param x1 Left character column.
''' @param y1 Top character row.
''' @param x2 Right character column.
''' @param y2 Bottom character row.
''' @return _TRUE if left mouse press and release both occurred inside the cell rectangle.
DECLARE FUNCTION TUI_IsMouseClickedInRect (x1 AS SINGLE, y1 AS SINGLE, x2 AS SINGLE, y2 AS SINGLE) AS _BYTE

''' @brief Tests if the left mouse button was clicked inside a Bounds2f cell region, respecting active modal state.
''' @param bounds Bounding box in character cell coordinates.
''' @return _TRUE if left mouse press and release both occurred inside bounds.
DECLARE FUNCTION TUI_IsMouseClickedInBounds (bounds AS Bounds2f) AS _BYTE

''' @brief Renders a fixed-width single-line text label padded with spaces.
''' @param x Character column.
''' @param y Character row.
''' @param w Width in character columns (0 = exact string length).
''' @param text Label text.
''' @param fgCol Foreground ARGB color.
''' @param bgCol Background ARGB color.
DECLARE SUB TUI_Label (x AS LONG, y AS LONG, w AS LONG, text AS STRING, fgCol AS _UNSIGNED LONG, bgCol AS _UNSIGNED LONG)

''' @brief Renders a full-row status bar with left-aligned and right-aligned text.
''' @param y Character row.
''' @param cols Total row width in character columns.
''' @param leftText Left-aligned status text.
''' @param rightText Right-aligned status text.
DECLARE SUB TUI_StatusBar (y AS LONG, cols AS LONG, leftText AS STRING, rightText AS STRING)

''' @brief Renders a top menu bar and tracks menu title clicks.
''' @param y Character row.
''' @param cols Total row width in character columns.
''' @param titles() 1-based array of menu title strings.
''' @param titleCount Number of menu titles.
''' @param openIdx In/Out: 1-based index of currently open menu (0 = none).
''' @param rightText Optional right-aligned summary text (e.g. filename and dimensions).
''' @param outTitleCols() 1-based output array receiving starting column for each menu title.
''' @return _TRUE if openIdx changed this frame, _FALSE otherwise.
DECLARE FUNCTION TUI_MenuBar (y AS LONG, cols AS LONG, titles() AS STRING, titleCount AS LONG, openIdx AS LONG, rightText AS STRING, outTitleCols() AS LONG) AS _BYTE

''' @brief Renders a drop-down popup menu with disabled-item support and returns the chosen 1-based item index.
''' @param x Left character column of popup box.
''' @param y Top character row of popup box.
''' @param items() 1-based array of item strings ("-" draws a horizontal separator).
''' @param itemCount Number of entries in items().
''' @param selectedIdx In/Out: 1-based highlighted item index.
''' @param disabledMask Bitmask where bit (i - 1) is 1 if item i is disabled (grayed out and non-selectable).
''' @return 1-based chosen item index, 0 if still open, or -1 if dismissed by clicking outside or Escape.
DECLARE FUNCTION TUI_MenuPopupEx (x AS LONG, y AS LONG, items() AS STRING, itemCount AS LONG, selectedIdx AS LONG, disabledMask AS _UNSIGNED LONG) AS LONG

''' @brief Renders a drop-down popup menu and returns the chosen 1-based item index.
''' @param x Left character column of popup box.
''' @param y Top character row of popup box.
''' @param items() 1-based array of item strings ("-" draws a horizontal separator).
''' @param itemCount Number of entries in items().
''' @param selectedIdx In/Out: 1-based highlighted item index.
''' @return 1-based chosen item index, 0 if still open, or -1 if dismissed by clicking outside or Escape.
DECLARE FUNCTION TUI_MenuPopup (x AS LONG, y AS LONG, items() AS STRING, itemCount AS LONG, selectedIdx AS LONG) AS LONG

''' @brief Renders a single-line checkbox toggle "[x] text".
''' @param x Character column.
''' @param y Character row.
''' @param text Label caption shown beside the checkbox.
''' @param isChecked Current checked state (_TRUE / _FALSE).
''' @param isDisabled _TRUE to gray out and disable interaction.
''' @return _TRUE if toggled this frame, _FALSE otherwise.
DECLARE FUNCTION TUI_Checkbox (x AS LONG, y AS LONG, text AS STRING, isChecked AS _BYTE, isDisabled AS _BYTE) AS _BYTE

''' @brief Renders a single-line numeric spinner "label [-] value [+]".
''' @param x Character column.
''' @param y Character row.
''' @param label Prefix label (empty string omits label).
''' @param curVal Current integer value.
''' @param minVal Inclusive minimum value.
''' @param maxVal Inclusive maximum value.
''' @param stepVal Increment/decrement step (>= 1).
''' @return Updated integer value (clamped to minVal..maxVal).
DECLARE FUNCTION TUI_NumberSpinner (x AS LONG, y AS LONG, label AS STRING, curVal AS LONG, minVal AS LONG, maxVal AS LONG, stepVal AS LONG) AS LONG

''' @brief Renders an editable single-line text input field.
''' @param x Character column.
''' @param y Character row.
''' @param w Visible width in character columns.
''' @param text In/Out: editable string value.
''' @param maxLen Maximum allowed character length.
''' @param outSubmitted Output flag set to _TRUE if Enter was pressed while focused.
''' @return _TRUE if text was modified this frame, _FALSE otherwise.
DECLARE FUNCTION TUI_TextInput (x AS LONG, y AS LONG, w AS LONG, text AS STRING, maxLen AS LONG, outSubmitted AS _BYTE) AS _BYTE

''' @brief Renders an interactive 3-line tall VB-DOS style push button with optional disabled state.
''' @param x Character column of top-left corner.
''' @param y Character row of top-left corner.
''' @param w Total button width in characters (including borders).
''' @param text The button caption text.
''' @param isDisabled _TRUE to render grayed out and disable all mouse/keyboard interaction.
''' @return _TRUE if clicked by mouse release or confirmed via keyboard/controller, _FALSE otherwise.
DECLARE FUNCTION TUI_ButtonEx (x AS LONG, y AS LONG, w AS LONG, text AS STRING, isDisabled AS _BYTE) AS _BYTE

''' @brief Renders an interactive 3-line tall VB-DOS style push button.
''' @param x Character column of top-left corner.
''' @param y Character row of top-left corner.
''' @param w Total button width in characters (including borders).
''' @param text The button caption text.
''' @return _TRUE if clicked by mouse release or confirmed via keyboard/controller, _FALSE otherwise.
DECLARE FUNCTION TUI_Button (x AS LONG, y AS LONG, w AS LONG, text AS STRING) AS _BYTE

''' @brief Renders an interactive 3-line tall VB-DOS style toggle button with custom active (ON) colors.
''' @param x Character column of top-left corner.
''' @param y Character row of top-left corner.
''' @param w Total button width in characters (including borders).
''' @param text The button caption text.
''' @param isToggled Current toggle state (_TRUE = active/sunken).
''' @param isDisabled _TRUE to render grayed out and disable interaction.
''' @param onBg Background ARGB color while toggled ON.
''' @param onFg Caption text ARGB color while toggled ON.
''' @param onHoverBg Background ARGB color while toggled ON and hovered/pressed.
''' @param onHoverFg Caption text ARGB color while toggled ON and hovered/pressed.
''' @return _TRUE if clicked/confirmed to toggle state.
DECLARE FUNCTION TUI_ToggleButtonColorEx (x AS LONG, y AS LONG, w AS LONG, text AS STRING, isToggled AS _BYTE, isDisabled AS _BYTE, onBg AS _UNSIGNED LONG, onFg AS _UNSIGNED LONG, onHoverBg AS _UNSIGNED LONG, onHoverFg AS _UNSIGNED LONG) AS _BYTE

''' @brief Renders an interactive 3-line tall VB-DOS style toggle button with optional disabled state.
''' @param x Character column of top-left corner.
''' @param y Character row of top-left corner.
''' @param w Total button width in characters (including borders).
''' @param text The button caption text.
''' @param isToggled Current toggle state (_TRUE = active/sunken).
''' @param isDisabled _TRUE to render grayed out and disable interaction.
''' @return _TRUE if clicked/confirmed to toggle state.
DECLARE FUNCTION TUI_ToggleButtonEx (x AS LONG, y AS LONG, w AS LONG, text AS STRING, isToggled AS _BYTE, isDisabled AS _BYTE) AS _BYTE

''' @brief Renders an interactive 3-line tall VB-DOS style toggle button with raised/sunken state.
''' @param x Character column of top-left corner.
''' @param y Character row of top-left corner.
''' @param w Total button width in characters (including borders).
''' @param text The button caption text.
''' @param isToggled Current toggle state (_TRUE = active/sunken).
''' @return _TRUE if clicked/confirmed to toggle state.
DECLARE FUNCTION TUI_ToggleButton (x AS LONG, y AS LONG, w AS LONG, text AS STRING, isToggled AS _BYTE) AS _BYTE

''' @brief Renders an interactive progress bar with optional label and percentage strictly inside [x .. x + w - 1].
''' @param x Character column.
''' @param y Character row.
''' @param w Total control width in characters (including optional label, bar capsule, and percentage readout).
''' @param curVal Current numeric value (supports fractional progress).
''' @param maxVal Maximum value.
''' @param label Text prefix label (omitted automatically if w is too narrow).
''' @return Target position if clicked, dragged, or nudged; or -1 if no interaction occurred.
DECLARE FUNCTION TUI_ProgressBar (x AS LONG, y AS LONG, w AS LONG, curVal AS SINGLE, maxVal AS SINGLE, label AS STRING) AS LONG

''' @brief Renders an interactive slider with steppers, sunken trough, and percentage strictly inside [x .. x + w - 1].
''' @param x Character column.
''' @param y Character row.
''' @param w Total control width in characters (including optional label, capsule, and percentage readout).
''' @param curVal Current single-precision value.
''' @param minVal Minimum allowed value.
''' @param maxVal Maximum allowed value.
''' @param label Text prefix label (omitted automatically if w is too narrow).
''' @return Updated value if changed, or curVal if unchanged.
DECLARE FUNCTION TUI_Slider (x AS LONG, y AS LONG, w AS LONG, curVal AS SINGLE, minVal AS SINGLE, maxVal AS SINGLE, label AS STRING) AS SINGLE

''' @brief Renders a bordered panel container with optional title, border style, and opacity.
''' @param x Character column of top-left corner.
''' @param y Character row of top-left corner.
''' @param w Total panel width in characters.
''' @param h Total panel height in characters.
''' @param title Optional title string embedded in top border.
''' @param isDoubleBorder _TRUE for double-line border, _FALSE for single-line.
''' @param isOpaque _TRUE to fill interior with background spaces, _FALSE for transparent.
DECLARE SUB TUI_PanelEx (x AS LONG, y AS LONG, w AS LONG, h AS LONG, title AS STRING, isDoubleBorder AS _BYTE, isOpaque AS _BYTE)

''' @brief Renders a bordered panel container with optional title and border style (opaque by default).
''' @param x Character column of top-left corner.
''' @param y Character row of top-left corner.
''' @param w Total panel width in characters.
''' @param h Total panel height in characters.
''' @param title Optional title string embedded in top border.
''' @param isDoubleBorder _TRUE for double-line border, _FALSE for single-line.
DECLARE SUB TUI_Panel (x AS LONG, y AS LONG, w AS LONG, h AS LONG, title AS STRING, isDoubleBorder AS _BYTE)

''' @brief Renders a standalone vertical scrollbar with proportional thumb, forgiving drag, and optional client area hit testing.
''' @param x Character column.
''' @param y Character row of top stepper.
''' @param h Total height in characters (minimum 3: up arrow, track, down arrow).
''' @param offset Current 1-based scroll offset (1..totalSize - pageSize + 1).
''' @param pageSize Visible lines in viewport.
''' @param totalSize Total lines in content.
''' @param clientX Character column of content/client area (or x for scrollbar alone).
''' @param clientW Character width of content/client area (or 1 for scrollbar alone).
''' @return Updated 1-based scroll offset.
DECLARE FUNCTION TUI_ScrollBarVEx (x AS LONG, y AS LONG, h AS LONG, offset AS LONG, pageSize AS LONG, totalSize AS LONG, clientX AS LONG, clientW AS LONG) AS LONG

''' @brief Renders a standalone vertical scrollbar with proportional thumb and forgiving drag.
''' @param x Character column.
''' @param y Character row of top stepper.
''' @param h Total height in characters (minimum 3: up arrow, track, down arrow).
''' @param offset Current 1-based scroll offset (1..totalSize - pageSize + 1).
''' @param pageSize Visible lines in viewport.
''' @param totalSize Total lines in content.
''' @return Updated 1-based scroll offset.
DECLARE FUNCTION TUI_ScrollBarV (x AS LONG, y AS LONG, h AS LONG, offset AS LONG, pageSize AS LONG, totalSize AS LONG) AS LONG

''' @brief Renders a standalone horizontal scrollbar with proportional thumb, forgiving drag, and optional client area hit testing.
''' @param x Character column of left stepper.
''' @param y Character row.
''' @param w Total width in characters (minimum 3: left arrow, track, right arrow).
''' @param offset Current 1-based scroll offset (1..totalSize - pageSize + 1).
''' @param pageSize Visible columns in viewport.
''' @param totalSize Total columns in content.
''' @param clientY Character row of content/client area (or y for scrollbar alone).
''' @param clientH Character height of content/client area (or 1 for scrollbar alone).
''' @return Updated 1-based scroll offset.
DECLARE FUNCTION TUI_ScrollBarHEx (x AS LONG, y AS LONG, w AS LONG, offset AS LONG, pageSize AS LONG, totalSize AS LONG, clientY AS LONG, clientH AS LONG) AS LONG

''' @brief Renders a standalone horizontal scrollbar with proportional thumb and forgiving drag.
''' @param x Character column of left stepper.
''' @param y Character row.
''' @param w Total width in characters (minimum 3: left arrow, track, right arrow).
''' @param offset Current 1-based scroll offset (1..totalSize - pageSize + 1).
''' @param pageSize Visible columns in viewport.
''' @param totalSize Total columns in content.
''' @return Updated 1-based scroll offset.
DECLARE FUNCTION TUI_ScrollBarH (x AS LONG, y AS LONG, w AS LONG, offset AS LONG, pageSize AS LONG, totalSize AS LONG) AS LONG
