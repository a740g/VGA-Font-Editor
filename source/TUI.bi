'-----------------------------------------------------------------------------------------------------------------------
' Immediate-Mode Text User Interface for QB64-PE
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'Bounds2f.bi'
'$INCLUDE:'Vector2f.bi'

' Text mode 16-color constants (compatible with SCREEN 0 and OPTION _EXPLICIT)
CONST TUI_COLOR_BLACK& = 0&
CONST TUI_COLOR_BLUE& = 1&
CONST TUI_COLOR_GREEN& = 2&
CONST TUI_COLOR_CYAN& = 3&
CONST TUI_COLOR_RED& = 4&
CONST TUI_COLOR_MAGENTA& = 5&
CONST TUI_COLOR_BROWN& = 6&
CONST TUI_COLOR_WHITE& = 7&
CONST TUI_COLOR_GRAY& = 8&
CONST TUI_COLOR_LIGHT_BLUE& = 9&
CONST TUI_COLOR_LIGHT_GREEN& = 10&
CONST TUI_COLOR_LIGHT_CYAN& = 11&
CONST TUI_COLOR_LIGHT_RED& = 12&
CONST TUI_COLOR_LIGHT_MAGENTA& = 13&
CONST TUI_COLOR_YELLOW& = 14&
CONST TUI_COLOR_BRIGHT_WHITE& = 15&

' Semantic theme palette (single source of truth for all TUI controls)
CONST TUI_THEME_SURFACE_BG& = TUI_COLOR_BLACK ' Main canvas / panel interior
CONST TUI_THEME_CHROME_BG& = TUI_COLOR_GRAY ' Header / footer status bars
CONST TUI_THEME_TEXT_FG& = TUI_COLOR_WHITE ' Standard body & label text
CONST TUI_THEME_TEXT_BRIGHT_FG& = TUI_COLOR_BRIGHT_WHITE
CONST TUI_THEME_MUTED_FG& = TUI_COLOR_GRAY ' Disabled / secondary on BLACK
CONST TUI_THEME_MUTED_ON_CHROME_FG& = TUI_COLOR_BLACK ' Disabled / empty trough on GRAY
CONST TUI_THEME_TRACK_FG& = TUI_COLOR_WHITE ' Scrollbar tracks, resting steppers & caps
CONST TUI_THEME_BORDER_HI& = TUI_COLOR_BRIGHT_WHITE ' Raised 3D top/left highlight
CONST TUI_THEME_BORDER_LO& = TUI_COLOR_GRAY ' Raised 3D bottom/right shadow

' Interactive control states
CONST TUI_THEME_CTRL_BG& = TUI_COLOR_BLUE ' Resting buttons / toggles / tabs
CONST TUI_THEME_CTRL_FG& = TUI_COLOR_WHITE ' Resting control caption
CONST TUI_THEME_CTRL_HOVER_BG& = TUI_COLOR_CYAN ' Hover surface (buttons, tabs, steppers, rows)
CONST TUI_THEME_CTRL_HOVER_FG& = TUI_COLOR_BRIGHT_WHITE
CONST TUI_THEME_FILL_REST& = TUI_COLOR_CYAN ' Resting bar fill & scrollbar thumb
CONST TUI_THEME_FILL_HOVER& = TUI_COLOR_LIGHT_CYAN ' Brightened hover bar fill & thumb
CONST TUI_THEME_ACTIVE_ACCENT& = TUI_COLOR_YELLOW ' Active press / drag highlight
CONST TUI_THEME_ACTIVE_TEXT_FG& = TUI_COLOR_BLACK ' High-contrast glyph on YELLOW / LIGHT_*
CONST TUI_THEME_FOCUS_BG& = TUI_COLOR_BLUE ' Unified keyboard focus fill
CONST TUI_THEME_FOCUS_FG& = TUI_COLOR_BRIGHT_WHITE

' Toggle & selection semantics
CONST TUI_THEME_ON_BG& = TUI_COLOR_GREEN ' Active toggle (Play, Shuffle)
CONST TUI_THEME_ON_HOVER_BG& = TUI_COLOR_LIGHT_GREEN ' Brightened hover for active toggle
CONST TUI_THEME_SEL_BG& = TUI_COLOR_WHITE ' Selected list row background
CONST TUI_THEME_SEL_FG& = TUI_COLOR_BLACK ' Selected list row text
CONST TUI_THEME_HEADER_BG& = TUI_COLOR_CYAN ' Table / column header bar
CONST TUI_THEME_HEADER_FG& = TUI_COLOR_BLACK

' Shared status / domain colors across all views
CONST TUI_THEME_STATUS_OK_FG& = TUI_COLOR_LIGHT_GREEN ' Active sounding / Yes / low VU
CONST TUI_THEME_STATUS_WARN_FG& = TUI_COLOR_YELLOW ' Solo / measure / instrument # / warnings
CONST TUI_THEME_STATUS_ERR_FG& = TUI_COLOR_LIGHT_RED ' Mute / key-off / peak / flow FX
CONST TUI_THEME_STATUS_MUTE_BG& = TUI_COLOR_RED ' Active Mute toggle button surface
CONST TUI_THEME_DATA_FG& = TUI_COLOR_LIGHT_CYAN ' Telemetry / vol / pan / rates

' Channel interaction actions
CONST TUI_CHANNEL_ACTION_NONE%% = 0%%
CONST TUI_CHANNEL_ACTION_MUTE%% = 1%%
CONST TUI_CHANNEL_ACTION_SOLO%% = 2%%

' Scrubbing rate-limit cool-off interval in seconds
CONST TUI_SCRUB_COOLOFF_SECS# = 0.08#
CONST __TUI_GLYPH_CORNER_BR = CHR$(217) ' Single bottom-right corner

TYPE __TUI_Context
    initialized AS _BYTE
    inFrame AS _BYTE
    widgetCount AS LONG ' Current frame auto-incremented widget counter
    totalWidgets AS LONG ' Total interactive widgets from previous frame
    focusedId AS LONG ' Currently focused widget ID (1..totalWidgets)
    hotId AS LONG ' Currently hovered widget ID
    activeId AS LONG ' Widget currently being pressed or dragged
    activePart AS LONG ' Active sub-part (__TUI_PART_*)
    mousePos AS Vector2f ' Current mouse position (character column/row)
    mousePressedL AS _BYTE ' Left mouse button pressed down this frame
    mouseClickedL AS _BYTE ' Left mouse button released (clicked) this frame
    mouseDownL AS _BYTE ' Left mouse button held down this frame
    mousePressedR AS _BYTE ' Right mouse button pressed down this frame
    mouseClickedR AS _BYTE ' Right mouse button released (clicked) this frame
    navNext AS _BYTE ' Advance focus (Tab, Gamepad RB)
    navPrev AS _BYTE ' Retreat focus (Shift+Tab, Gamepad LB)
    navConfirm AS _BYTE ' Trigger focused widget (Enter, Space, Gamepad A)
    navSolo AS _BYTE ' Trigger channel solo (S, Shift+Enter, Gamepad Y/X)
    hasNavFocus AS _BYTE ' True when keyboard/gamepad focus indicator is active
    lastScrubTime AS _INTEGER64 ' Tick timestamp (ms) of last seek scrub (-1 = reset)
    prevMousePos AS Vector2f ' Previous frame mouse position
    modalActive AS _BYTE ' True when a modal dialog is currently presented
    modalBounds AS Bounds2f ' Bounding rectangle of the active modal dialog
    inModal AS _BYTE ' True while currently executing inside the modal dialog
    modalFirstWidgetId AS LONG ' First widget ID registered inside active modal
    modalLastWidgetId AS LONG ' Last widget ID registered inside active modal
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
    activeIdx AS LONG ' 1-based active/playing item index (0 = none)
    activeMarker AS STRING * 2 ' Prefix marker rendered for activeIdx (e.g. CHR$(16) + " ")
    showRowNumbers AS _BYTE ' _TRUE = prepend non-scrolling "001. " index before item text
    hoverSelect AS _BYTE ' _TRUE = hovering a row updates selectedIdx
    showHScroll AS _BYTE ' _TRUE = render paired horizontal scrollbar on row y + h
    hPageLen AS LONG ' Visible horizontal columns of scrollable item text
    hContentLen AS LONG ' Total horizontal columns across items
    gapWidth AS LONG ' Blank separator columns between text area and vertical scrollbar (0 or 1)
    hasActiveMask AS _BYTE ' _TRUE = highlight rows whose activeMask(idx) is nonzero
END TYPE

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

''' @brief Measures peak and RMS amplitude over a frame window in a float audio buffer.
''' @param samples() Float audio sample array.
''' @param startFrame Zero-based starting frame index.
''' @param frameCount Number of frames to inspect.
''' @param sampleOffset Zero-based channel offset (0 = Left/Mono, 1 = Right).
''' @param sampleIncrement Stride between consecutive frames (1 = mono, 2 = stereo).
''' @param outPeak Outputs maximum absolute sample value in window.
''' @param outRMS Outputs Root Mean Square amplitude in window.
DECLARE SUB TUI_WaveformMeasure (samples() AS SINGLE, startFrame AS LONG, frameCount AS LONG, sampleOffset AS LONG, sampleIncrement AS LONG, outPeak AS SINGLE, outRMS AS SINGLE)

''' @brief Finds a stable rising zero-crossing trigger window start using negative-arming hysteresis.
''' @param samples() Float audio sample array.
''' @param totalFrames Total candidate frames available in buffer.
''' @param windowFrames Width of plot window in frames.
''' @param preTriggerFrames Horizontal trigger offset within windowFrames (0 = left edge, windowFrames \ 2 = center).
''' @param sampleOffset Zero-based channel offset to trigger on.
''' @param sampleIncrement Stride between consecutive frames (1 = mono, 2 = stereo).
''' @param armThreshold Positive magnitude threshold signal must dip below (<= -armThreshold) before arming.
''' @return Zero-based window start frame index so trigger crossing sits at preTriggerFrames, or 0 if not found.
DECLARE FUNCTION TUI_FindWaveformTriggerEx (samples() AS SINGLE, totalFrames AS LONG, windowFrames AS LONG, preTriggerFrames AS LONG, sampleOffset AS LONG, sampleIncrement AS LONG, armThreshold AS SINGLE) AS LONG

''' @brief Finds a left-aligned rising zero-crossing trigger frame using negative-arming hysteresis.
''' @param samples() Float audio sample array.
''' @param totalFrames Total candidate frames available in buffer.
''' @param windowFrames Width of plot window in frames.
''' @param sampleOffset Zero-based channel offset to trigger on.
''' @param sampleIncrement Stride between consecutive frames (1 = mono, 2 = stereo).
''' @param armThreshold Positive magnitude threshold signal must dip below (<= -armThreshold) before arming.
''' @return Zero-based trigger start frame index, or 0 if no rising zero-crossing found.
DECLARE FUNCTION TUI_FindWaveformTrigger (samples() AS SINGLE, totalFrames AS LONG, windowFrames AS LONG, sampleOffset AS LONG, sampleIncrement AS LONG, armThreshold AS SINGLE) AS LONG

''' @brief Renders a connected staircase oscilloscope trace using CP437 box-drawing glyphs.
''' @param x Character column of top-left corner.
''' @param y Character row of top-left corner.
''' @param w Width in character columns.
''' @param h Height in character rows.
''' @param samples() Float audio sample array.
''' @param startFrame Zero-based starting frame index in samples().
''' @param windowFrames Number of audio frames to span horizontally across w columns.
''' @param sampleOffset Zero-based channel offset (0 = Left/Mono, 1 = Right).
''' @param sampleIncrement Stride between consecutive frames (1 = mono, 2 = stereo).
''' @param gain Amplitude scale factor applied to samples before clamping to [-1.0, 1.0].
''' @param fgColor Waveform foreground color.
''' @param axisColor Center dotted reference line color.
DECLARE SUB TUI_WaveformPlot (x AS LONG, y AS LONG, w AS LONG, h AS LONG, samples() AS SINGLE, startFrame AS LONG, windowFrames AS LONG, sampleOffset AS LONG, sampleIncrement AS LONG, gain AS SINGLE, fgColor AS _UNSIGNED LONG, axisColor AS _UNSIGNED LONG)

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

''' @brief Starts a new Immediate-Mode TUI frame, polling input and updating focus state.
DECLARE SUB TUI_Begin ()

''' @brief Ends the Immediate-Mode TUI frame, clamping focus and flushing state.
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

''' @brief Tests if the left mouse button was clicked inside a rectangle, respecting active widget exclusivity.
''' @param x1 Left character column.
''' @param y1 Top character row.
''' @param x2 Right character column.
''' @param y2 Bottom character row.
''' @return _TRUE if left mouse was pressed and released inside the rectangle and no active widget captured the mouse.
DECLARE FUNCTION TUI_IsMouseClickedInRect (x1 AS SINGLE, y1 AS SINGLE, x2 AS SINGLE, y2 AS SINGLE) AS _BYTE

''' @brief Tests if the left mouse button was clicked inside a Bounds2f region, respecting active widget exclusivity.
''' @param bounds Bounding box.
''' @return _TRUE if left mouse was pressed and released inside bounds and no active widget captured the mouse.
DECLARE FUNCTION TUI_IsMouseClickedInBounds (bounds AS Bounds2f) AS _BYTE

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
''' @param onBg Background color while toggled ON.
''' @param onFg Caption text color while toggled ON.
''' @param onHoverBg Background color while toggled ON and hovered/pressed.
''' @param onHoverFg Caption text color while toggled ON and hovered/pressed.
''' @return _TRUE if clicked/confirmed to toggle state.
DECLARE FUNCTION TUI_ToggleButtonColorEx (x AS LONG, y AS LONG, w AS LONG, text AS STRING, isToggled AS _BYTE, isDisabled AS _BYTE, onBg AS LONG, onFg AS LONG, onHoverBg AS LONG, onHoverFg AS LONG) AS _BYTE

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

''' @brief Renders an interactive channel badge with live Mute and Solo indicators.
''' @param x Character column.
''' @param y Character row.
''' @param ch Channel index (0-based).
''' @param badgeText Channel subtype badge text (e.g. "PCM", "AM ", "FMm", "FMd").
''' @param isMuted Whether the channel is currently muted.
''' @param isSoloed Whether the channel is currently soloed.
''' @param outAction Output action code: TUI_CHANNEL_ACTION_NONE, TUI_CHANNEL_ACTION_MUTE, or TUI_CHANNEL_ACTION_SOLO.
''' @return _TRUE if an action occurred, _FALSE otherwise.
DECLARE FUNCTION TUI_ChannelBadge (x AS LONG, y AS LONG, ch AS LONG, badgeText AS STRING, isMuted AS _BYTE, isSoloed AS _BYTE, outAction AS _BYTE) AS _BYTE

''' @brief Renders an interactive song order / row progress bar with label, percentage, and real-time scrub.
''' @param x Character column.
''' @param y Character row.
''' @param w Total bar width in characters including side caps.
''' @param curVal Current numeric value (supports fractional progress).
''' @param maxVal Maximum value.
''' @param label Text prefix label (e.g. "POS:").
''' @return Target position if clicked, dragged, or nudged; or -1 if no interaction occurred.
DECLARE FUNCTION TUI_ProgressBar (x AS LONG, y AS LONG, w AS LONG, curVal AS SINGLE, maxVal AS SINGLE, label AS STRING) AS LONG

''' @brief Renders an interactive master volume slider with steppers and sunken trough.
''' @param x Character column.
''' @param y Character row.
''' @param w Width of slider capsule in characters (steppers, caps, and track).
''' @param curVal Current single-precision value.
''' @param minVal Minimum allowed value.
''' @param maxVal Maximum allowed value.
''' @param label Text prefix label (e.g. "VOL").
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

''' @brief Renders a vertical 1-column VU meter with peak indicator dot.
''' @param x Character column.
''' @param y Character row of top of meter.
''' @param h Total height in characters.
''' @param level Normalized volume level (0.0 to 1.0).
''' @param peak Normalized peak level (0.0 to 1.0).
''' @param isMuted _TRUE if channel is muted (renders in gray).
DECLARE SUB TUI_VUMeter (x AS LONG, y AS LONG, h AS LONG, level AS SINGLE, peak AS SINGLE, isMuted AS _BYTE)

''' @brief Maps a 4-neighbor staircase connection bitmask (1=Left, 2=Right, 4=Up, 8=Down) to its CP437 box-drawing code.
''' @param mask Connection bitmask (0..15).
''' @return CP437 character code (0 if mask is 0 or out of range).
DECLARE FUNCTION TUI_WaveformGlyph (mask AS LONG) AS _UNSIGNED _BYTE

''' @brief Renders a standalone vertical scrollbar with proportional thumb, forgiving drag, and optional client area hit testing for mouse wheel and keyboard navigation.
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

''' @brief Renders a standalone horizontal scrollbar with proportional thumb, forgiving drag, and optional client area hit testing for mouse wheel and keyboard navigation.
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
