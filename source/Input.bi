'-----------------------------------------------------------------------------------------------------------------------
' Input - Unified Keyboard, Mouse, Game Controller & Window Event System for QB64-PE
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

'$INCLUDE:'Asc.bi'
'$INCLUDE:'Bounds2f.bi'
'$INCLUDE:'Vector2f.bi'

' Standard ASCII Keys
CONST INPUT_KEY_SPACE& = _ASC_SPACE
CONST INPUT_KEY_EXCLAMATION& = _ASC_EXCLAMATION
CONST INPUT_KEY_QUOTE& = _ASC_QUOTE
CONST INPUT_KEY_HASH& = _ASC_HASH
CONST INPUT_KEY_DOLLAR& = _ASC_DOLLAR
CONST INPUT_KEY_PERCENT& = _ASC_PERCENT
CONST INPUT_KEY_AMPERSAND& = _ASC_AMPERSAND
CONST INPUT_KEY_APOSTROPHE& = _ASC_APOSTROPHE
CONST INPUT_KEY_LEFTBRACKET& = _ASC_LEFTBRACKET
CONST INPUT_KEY_RIGHTBRACKET& = _ASC_RIGHTBRACKET
CONST INPUT_KEY_ASTERISK& = _ASC_ASTERISK
CONST INPUT_KEY_PLUS& = _ASC_PLUS
CONST INPUT_KEY_COMMA& = _ASC_COMMA
CONST INPUT_KEY_MINUS& = _ASC_MINUS
CONST INPUT_KEY_FULLSTOP& = _ASC_FULLSTOP
CONST INPUT_KEY_FORWARDSLASH& = _ASC_FORWARDSLASH
CONST INPUT_KEY_0& = ASC_0
CONST INPUT_KEY_1& = ASC_1
CONST INPUT_KEY_2& = ASC_2
CONST INPUT_KEY_3& = ASC_3
CONST INPUT_KEY_4& = ASC_4
CONST INPUT_KEY_5& = ASC_5
CONST INPUT_KEY_6& = ASC_6
CONST INPUT_KEY_7& = ASC_7
CONST INPUT_KEY_8& = ASC_8
CONST INPUT_KEY_9& = ASC_9
CONST INPUT_KEY_COLON& = _ASC_COLON
CONST INPUT_KEY_SEMICOLON& = _ASC_SEMICOLON
CONST INPUT_KEY_LESSTHAN& = _ASC_LESSTHAN
CONST INPUT_KEY_EQUAL& = _ASC_EQUAL
CONST INPUT_KEY_GREATERTHAN& = _ASC_GREATERTHAN
CONST INPUT_KEY_QUESTION& = _ASC_QUESTION
CONST INPUT_KEY_ATSIGN& = _ASC_ATSIGN
CONST INPUT_KEY_UPPER_A& = ASC_UPPER_A
CONST INPUT_KEY_UPPER_B& = ASC_UPPER_B
CONST INPUT_KEY_UPPER_C& = ASC_UPPER_C
CONST INPUT_KEY_UPPER_D& = ASC_UPPER_D
CONST INPUT_KEY_UPPER_E& = ASC_UPPER_E
CONST INPUT_KEY_UPPER_F& = ASC_UPPER_F
CONST INPUT_KEY_UPPER_G& = ASC_UPPER_G
CONST INPUT_KEY_UPPER_H& = ASC_UPPER_H
CONST INPUT_KEY_UPPER_I& = ASC_UPPER_I
CONST INPUT_KEY_UPPER_J& = ASC_UPPER_J
CONST INPUT_KEY_UPPER_K& = ASC_UPPER_K
CONST INPUT_KEY_UPPER_L& = ASC_UPPER_L
CONST INPUT_KEY_UPPER_M& = ASC_UPPER_M
CONST INPUT_KEY_UPPER_N& = ASC_UPPER_N
CONST INPUT_KEY_UPPER_O& = ASC_UPPER_O
CONST INPUT_KEY_UPPER_P& = ASC_UPPER_P
CONST INPUT_KEY_UPPER_Q& = ASC_UPPER_Q
CONST INPUT_KEY_UPPER_R& = ASC_UPPER_R
CONST INPUT_KEY_UPPER_S& = ASC_UPPER_S
CONST INPUT_KEY_UPPER_T& = ASC_UPPER_T
CONST INPUT_KEY_UPPER_U& = ASC_UPPER_U
CONST INPUT_KEY_UPPER_V& = ASC_UPPER_V
CONST INPUT_KEY_UPPER_W& = ASC_UPPER_W
CONST INPUT_KEY_UPPER_X& = ASC_UPPER_X
CONST INPUT_KEY_UPPER_Y& = ASC_UPPER_Y
CONST INPUT_KEY_UPPER_Z& = ASC_UPPER_Z
CONST INPUT_KEY_LEFTSQUAREBRACKET& = _ASC_LEFTSQUAREBRACKET
CONST INPUT_KEY_BACKSLASH& = _ASC_BACKSLASH
CONST INPUT_KEY_RIGHTSQUAREBRACKET& = _ASC_RIGHTSQUAREBRACKET
CONST INPUT_KEY_CARET& = _ASC_CARET
CONST INPUT_KEY_UNDERSCORE& = _ASC_UNDERSCORE
CONST INPUT_KEY_GRAVE& = _ASC_GRAVE
CONST INPUT_KEY_LOWER_A& = ASC_LOWER_A
CONST INPUT_KEY_LOWER_B& = ASC_LOWER_B
CONST INPUT_KEY_LOWER_C& = ASC_LOWER_C
CONST INPUT_KEY_LOWER_D& = ASC_LOWER_D
CONST INPUT_KEY_LOWER_E& = ASC_LOWER_E
CONST INPUT_KEY_LOWER_F& = ASC_LOWER_F
CONST INPUT_KEY_LOWER_G& = ASC_LOWER_G
CONST INPUT_KEY_LOWER_H& = ASC_LOWER_H
CONST INPUT_KEY_LOWER_I& = ASC_LOWER_I
CONST INPUT_KEY_LOWER_J& = ASC_LOWER_J
CONST INPUT_KEY_LOWER_K& = ASC_LOWER_K
CONST INPUT_KEY_LOWER_L& = ASC_LOWER_L
CONST INPUT_KEY_LOWER_M& = ASC_LOWER_M
CONST INPUT_KEY_LOWER_N& = ASC_LOWER_N
CONST INPUT_KEY_LOWER_O& = ASC_LOWER_O
CONST INPUT_KEY_LOWER_P& = ASC_LOWER_P
CONST INPUT_KEY_LOWER_Q& = ASC_LOWER_Q
CONST INPUT_KEY_LOWER_R& = ASC_LOWER_R
CONST INPUT_KEY_LOWER_S& = ASC_LOWER_S
CONST INPUT_KEY_LOWER_T& = ASC_LOWER_T
CONST INPUT_KEY_LOWER_U& = ASC_LOWER_U
CONST INPUT_KEY_LOWER_V& = ASC_LOWER_V
CONST INPUT_KEY_LOWER_W& = ASC_LOWER_W
CONST INPUT_KEY_LOWER_X& = ASC_LOWER_X
CONST INPUT_KEY_LOWER_Y& = ASC_LOWER_Y
CONST INPUT_KEY_LOWER_Z& = ASC_LOWER_Z
CONST INPUT_KEY_LEFTCURLYBRACKET& = _ASC_LEFTCURLYBRACKET
CONST INPUT_KEY_VERTICALBAR& = _ASC_VERTICALBAR
CONST INPUT_KEY_RIGHTCURLYBRACKET& = _ASC_RIGHTCURLYBRACKET
CONST INPUT_KEY_TILDE& = _ASC_TILDE

' Control and Extended Keys
CONST INPUT_KEY_ESCAPE& = _KEY_ESC
CONST INPUT_KEY_ENTER& = _KEY_ENTER
CONST INPUT_KEY_TAB& = _KEY_TAB
CONST INPUT_KEY_BACKSPACE& = _KEY_BACKSPACE
CONST INPUT_KEY_INSERT& = _KEY_INSERT
CONST INPUT_KEY_DELETE& = _KEY_DELETE
CONST INPUT_KEY_HOME& = _KEY_HOME
CONST INPUT_KEY_END& = _KEY_END
CONST INPUT_KEY_PAGEUP& = _KEY_PAGEUP
CONST INPUT_KEY_PAGE_UP& = _KEY_PAGEUP
CONST INPUT_KEY_PAGEDOWN& = _KEY_PAGEDOWN
CONST INPUT_KEY_PAGE_DOWN& = _KEY_PAGEDOWN
CONST INPUT_KEY_UP& = _KEY_UP
CONST INPUT_KEY_DOWN& = _KEY_DOWN
CONST INPUT_KEY_LEFT& = _KEY_LEFT
CONST INPUT_KEY_RIGHT& = _KEY_RIGHT
CONST INPUT_KEY_F1& = _KEY_F1
CONST INPUT_KEY_F2& = _KEY_F2
CONST INPUT_KEY_F3& = _KEY_F3
CONST INPUT_KEY_F4& = _KEY_F4
CONST INPUT_KEY_F5& = _KEY_F5
CONST INPUT_KEY_F6& = _KEY_F6
CONST INPUT_KEY_F7& = _KEY_F7
CONST INPUT_KEY_F8& = _KEY_F8
CONST INPUT_KEY_F9& = _KEY_F9
CONST INPUT_KEY_F10& = _KEY_F10
CONST INPUT_KEY_F11& = _KEY_F11
CONST INPUT_KEY_F12& = _KEY_F12

' Virtual Key Modifiers
CONST INPUT_KEY_LSHIFT& = _KEY_LSHIFT
CONST INPUT_KEY_RSHIFT& = _KEY_RSHIFT
CONST INPUT_KEY_LCTRL& = _KEY_LCTRL
CONST INPUT_KEY_RCTRL& = _KEY_RCTRL
CONST INPUT_KEY_LALT& = _KEY_LALT
CONST INPUT_KEY_RALT& = _KEY_RALT
CONST INPUT_KEY_LSUPER& = 100311&
CONST INPUT_KEY_RSUPER& = 100312&

' Mouse Button Constants
CONST INPUT_MOUSE_BUTTON_LEFT& = 1&
CONST INPUT_MOUSE_BUTTON_1& = INPUT_MOUSE_BUTTON_LEFT
CONST INPUT_MOUSE_BUTTON_RIGHT& = 2&
CONST INPUT_MOUSE_BUTTON_2& = INPUT_MOUSE_BUTTON_RIGHT
CONST INPUT_MOUSE_BUTTON_MIDDLE& = 3&
CONST INPUT_MOUSE_BUTTON_CENTER& = INPUT_MOUSE_BUTTON_MIDDLE
CONST INPUT_MOUSE_BUTTON_3& = INPUT_MOUSE_BUTTON_MIDDLE
CONST INPUT_MOUSE_BUTTON_4& = 4&
CONST INPUT_MOUSE_BUTTON_5& = 5&
CONST INPUT_MOUSE_BUTTON_6& = 6&
CONST INPUT_MOUSE_BUTTON_7& = 7&
CONST INPUT_MOUSE_BUTTON_8& = 8&
CONST INPUT_MOUSE_BUTTON_FIRST& = INPUT_MOUSE_BUTTON_1
CONST INPUT_MOUSE_BUTTON_LAST& = INPUT_MOUSE_BUTTON_8
CONST INPUT_MOUSE_DOUBLE_CLICK_MS&& = 500&& ' Windows default double-click interval (ms)
CONST INPUT_MOUSE_DOUBLE_CLICK_DIST! = 4! ' Windows default double-click tolerance (pixels per axis)

' Gamepad Button Constants (Standard 10-Button Layout)
CONST INPUT_GAMEPAD_BUTTON_A& = 1&
CONST INPUT_GAMEPAD_BUTTON_B& = 2&
CONST INPUT_GAMEPAD_BUTTON_X& = 3&
CONST INPUT_GAMEPAD_BUTTON_Y& = 4&
CONST INPUT_GAMEPAD_BUTTON_LB& = 5&
CONST INPUT_GAMEPAD_BUTTON_RB& = 6&
CONST INPUT_GAMEPAD_BUTTON_LT& = 7&
CONST INPUT_GAMEPAD_BUTTON_RT& = 8&
CONST INPUT_GAMEPAD_BUTTON_BACK& = 9&
CONST INPUT_GAMEPAD_BUTTON_START& = 10&
CONST INPUT_GAMEPAD_BUTTON_FIRST& = 1&
CONST INPUT_GAMEPAD_BUTTON_LAST& = 10&

' Gamepad Axis Constants
CONST INPUT_GAMEPAD_AXIS_LX& = 1&
CONST INPUT_GAMEPAD_AXIS_LY& = 2&
CONST INPUT_GAMEPAD_AXIS_RX& = 3&
CONST INPUT_GAMEPAD_AXIS_RY& = 4&
CONST INPUT_GAMEPAD_AXIS_DEADZONE_DEFAULT# = 0.20#

''' @brief Updates input manager internals, polling keyboard, mouse, gamepads, and window events.
''' @note Run this once per frame in the main application loop.
DECLARE SUB Input_Update ()

''' @brief Alias of Input_Update for compatibility with GlyphUI code.
DECLARE SUB Input_Poll ()

''' @brief Returns true if any event is pending (keyboard, mouse, window, or gamepad).
''' @return _TRUE if any input event is pending, _FALSE otherwise.
DECLARE FUNCTION Input_HasEvent () AS _BYTE

''' @brief Returns true if a keyboard key hit is pending.
''' @return _TRUE if a keyboard event is pending, _FALSE otherwise.
DECLARE FUNCTION Input_HasKeyboardEvent () AS _BYTE

''' @brief Returns the last key code without consuming it.
''' @return Pending key code, or 0 if none.
DECLARE FUNCTION Input_PeekKeyboardKey () AS LONG

''' @brief Explicitly consumes the current keyboard key and resets navigation flags.
DECLARE SUB Input_ConsumeKeyboardKey ()

''' @brief Consumes directional navigation pulses without touching pending keyboard keys.
DECLARE SUB Input_ConsumeNav ()

''' @brief Returns true if gamepad navigation input fired this frame.
''' @return _TRUE if gamepad navigation was triggered, _FALSE otherwise.
DECLARE FUNCTION Input_IsGamepadNavActive () AS _BYTE

''' @brief Checks if a specific key is currently held down.
''' @param keyCode QB64-PE key code to test.
''' @return _TRUE if the key is held down, _FALSE otherwise.
DECLARE FUNCTION Input_IsKeyDown (keyCode AS LONG) AS _BYTE

''' @brief Alias of Input_IsKeyDown for compatibility.
''' @param keyCode QB64-PE key code to test.
''' @return _TRUE if the key is held down, _FALSE otherwise.
DECLARE FUNCTION Input_IsKeyPressed (keyCode AS LONG) AS _BYTE

''' @brief Returns true if Shift (left or right) is held down.
''' @return _TRUE if Shift is held down, _FALSE otherwise.
DECLARE FUNCTION Input_IsShiftDown () AS _BYTE

''' @brief Returns true if Ctrl (left or right) is held down.
''' @return _TRUE if Ctrl is held down, _FALSE otherwise.
DECLARE FUNCTION Input_IsCtrlDown () AS _BYTE

''' @brief Returns true if Alt (left or right) is held down.
''' @return _TRUE if Alt is held down, _FALSE otherwise.
DECLARE FUNCTION Input_IsAltDown () AS _BYTE

''' @brief Returns true if the Super/Windows/Command key is held down.
''' @return _TRUE if Super is held down, _FALSE otherwise.
DECLARE FUNCTION Input_IsSuperDown () AS _BYTE

''' @brief Returns true if mouse activity occurred this frame.
''' @return _TRUE if a mouse event occurred, _FALSE otherwise.
DECLARE FUNCTION Input_HasMouseEvent () AS _BYTE

''' @brief Returns the current mouse X coordinate.
''' @return Mouse X position.
DECLARE FUNCTION Input_GetMouseX () AS DOUBLE

''' @brief Returns the current mouse Y coordinate.
''' @return Mouse Y position.
DECLARE FUNCTION Input_GetMouseY () AS DOUBLE

''' @brief Gets the current mouse position in a Vector2f.
''' @param position Output vector receiving the mouse coordinates.
DECLARE SUB Input_GetMousePosition (position AS Vector2f)

''' @brief Gets the current mouse position in scalar x and y coordinates.
''' @param x Output mouse X coordinate.
''' @param y Output mouse Y coordinate.
DECLARE SUB Input_GetMousePositionXY (x AS SINGLE, y AS SINGLE)

''' @brief Returns the mouse X movement delta since the last frame.
''' @return Horizontal mouse delta.
DECLARE FUNCTION Input_GetMouseDeltaX () AS DOUBLE

''' @brief Returns the mouse Y movement delta since the last frame.
''' @return Vertical mouse delta.
DECLARE FUNCTION Input_GetMouseDeltaY () AS DOUBLE

''' @brief Gets the mouse movement delta vector.
''' @param delta Output vector receiving the mouse delta.
DECLARE SUB Input_GetMouseDelta (delta AS Vector2f)

''' @brief Gets the mouse movement delta in scalar dx and dy coordinates.
''' @param dx Output horizontal mouse delta.
''' @param dy Output vertical mouse delta.
DECLARE SUB Input_GetMouseDeltaXY (dx AS SINGLE, dy AS SINGLE)

''' @brief Returns the accumulated mouse scroll wheel delta for the frame.
''' @return Accumulated scroll wheel delta.
DECLARE FUNCTION Input_GetMouseScrollWheelValue () AS DOUBLE

''' @brief Alias of Input_GetMouseScrollWheelValue.
''' @return Accumulated scroll wheel delta.
DECLARE FUNCTION Input_GetMouseWheel () AS DOUBLE

''' @brief Explicitly consumes the accumulated mouse scroll wheel delta for the rest of the frame.
DECLARE SUB Input_ConsumeMouseScrollWheel ()

''' @brief Checks if a mouse button is currently held down.
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
''' @return _TRUE if the button is held down, _FALSE otherwise.
DECLARE FUNCTION Input_IsMouseButtonDown (button AS LONG) AS _BYTE

''' @brief Checks if a mouse button is currently held down (alias of Input_IsMouseButtonDown).
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
''' @return _TRUE if the button is held down, _FALSE otherwise.
DECLARE FUNCTION Input_IsMouseButtonPressed (button AS LONG) AS _BYTE

''' @brief Checks if a mouse button was pressed down during this frame.
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
''' @return _TRUE if pressed this frame, _FALSE otherwise.
DECLARE FUNCTION Input_WasMouseButtonPressed (button AS LONG) AS _BYTE

''' @brief Checks if a mouse button was pressed down during this frame and consumes the flag.
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
''' @return _TRUE if pressed this frame, _FALSE otherwise.
DECLARE FUNCTION Input_GetMouseButtonPressed (button AS LONG) AS _BYTE

''' @brief Checks if a mouse button was clicked (released) during this frame.
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
''' @return _TRUE if clicked this frame, _FALSE otherwise.
DECLARE FUNCTION Input_WasMouseButtonClicked (button AS LONG) AS _BYTE

''' @brief Checks if a mouse button was clicked during this frame and consumes the flag.
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
''' @return _TRUE if clicked this frame, _FALSE otherwise.
DECLARE FUNCTION Input_GetMouseButtonClicked (button AS LONG) AS _BYTE

''' @brief Explicitly consumes the mouse button clicked flag.
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
DECLARE SUB Input_ConsumeMouseButtonClick (button AS LONG)

''' @brief Checks if a mouse button was double-clicked during this frame.
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
''' @return _TRUE if double-clicked this frame, _FALSE otherwise.
DECLARE FUNCTION Input_WasMouseButtonDoubleClicked (button AS LONG) AS _BYTE

''' @brief Checks if a mouse button was double-clicked during this frame and consumes the flag.
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
''' @return _TRUE if double-clicked this frame, _FALSE otherwise.
DECLARE FUNCTION Input_GetMouseButtonDoubleClicked (button AS LONG) AS _BYTE

''' @brief Explicitly consumes the mouse button double-clicked flag and clears pending click pairing state.
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
DECLARE SUB Input_ConsumeMouseButtonDoubleClick (button AS LONG)

''' @brief Explicitly consumes the mouse button pressed flag.
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
DECLARE SUB Input_ConsumeMouseButtonPress (button AS LONG)

''' @brief Gets the position where the mouse button was pressed down.
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
''' @param position Output vector receiving the press coordinates.
DECLARE SUB Input_GetMouseButtonDownPosition (button AS LONG, position AS Vector2f)

''' @brief Gets the position where the mouse button was released.
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
''' @param position Output vector receiving the release coordinates.
DECLARE SUB Input_GetMouseButtonUpPosition (button AS LONG, position AS Vector2f)

''' @brief Gets the bounding box enclosing the mouse down and release positions.
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
''' @param bounds Output bounding box of the click gesture.
DECLARE SUB Input_GetMouseButtonClickBounds (button AS LONG, bounds AS Bounds2f)

''' @brief Gets the bounding box enclosing the previous click's down and release positions (first click of a double-click pair).
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
''' @param bounds Output bounding box of the previous click gesture.
DECLARE SUB Input_GetMouseButtonPrevClickBounds (button AS LONG, bounds AS Bounds2f)

''' @brief Tests if the mouse cursor is inside a rectangular region.
''' @param x1 First corner X coordinate.
''' @param y1 First corner Y coordinate.
''' @param x2 Opposite corner X coordinate.
''' @param y2 Opposite corner Y coordinate.
''' @return _TRUE if the cursor is inside the rectangle, _FALSE otherwise.
DECLARE FUNCTION Input_IsMouseInRect (x1 AS SINGLE, y1 AS SINGLE, x2 AS SINGLE, y2 AS SINGLE) AS _BYTE

''' @brief Tests if the mouse cursor is inside a Bounds2f region.
''' @param bounds Bounding rectangle to test.
''' @return _TRUE if the cursor is inside bounds, _FALSE otherwise.
DECLARE FUNCTION Input_IsMouseInBounds (bounds AS Bounds2f) AS _BYTE

''' @brief Tests if a mouse button was clicked inside a rectangular region (both press and release inside rect).
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
''' @param x1 First corner X coordinate.
''' @param y1 First corner Y coordinate.
''' @param x2 Opposite corner X coordinate.
''' @param y2 Opposite corner Y coordinate.
''' @return _TRUE if press and release occurred inside the rectangle, _FALSE otherwise.
DECLARE FUNCTION Input_IsMouseClickInRect (button AS LONG, x1 AS SINGLE, y1 AS SINGLE, x2 AS SINGLE, y2 AS SINGLE) AS _BYTE

''' @brief Tests if a mouse button was clicked inside a Bounds2f region.
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
''' @param bounds Bounding rectangle to test.
''' @return _TRUE if clicked inside bounds, _FALSE otherwise.
DECLARE FUNCTION Input_IsMouseClickInBounds (button AS LONG, bounds AS Bounds2f) AS _BYTE

''' @brief Tests if a mouse button was double-clicked inside a rectangular region (both clicks pressed and released inside rect).
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
''' @param x1 First corner X coordinate.
''' @param y1 First corner Y coordinate.
''' @param x2 Opposite corner X coordinate.
''' @param y2 Opposite corner Y coordinate.
''' @return _TRUE if both clicks pressed and released inside the rectangle, _FALSE otherwise.
DECLARE FUNCTION Input_IsMouseDoubleClickInRect (button AS LONG, x1 AS SINGLE, y1 AS SINGLE, x2 AS SINGLE, y2 AS SINGLE) AS _BYTE

''' @brief Tests if a mouse button was double-clicked inside a Bounds2f region (both clicks pressed and released inside bounds).
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
''' @param bounds Bounding rectangle to test.
''' @return _TRUE if both clicks pressed and released inside bounds, _FALSE otherwise.
DECLARE FUNCTION Input_IsMouseDoubleClickInBounds (button AS LONG, bounds AS Bounds2f) AS _BYTE

''' @brief Tests if a mouse button was pressed inside a rectangular region.
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
''' @param x1 First corner X coordinate.
''' @param y1 First corner Y coordinate.
''' @param x2 Opposite corner X coordinate.
''' @param y2 Opposite corner Y coordinate.
''' @return _TRUE if pressed inside the rectangle, _FALSE otherwise.
DECLARE FUNCTION Input_IsMousePressInRect (button AS LONG, x1 AS SINGLE, y1 AS SINGLE, x2 AS SINGLE, y2 AS SINGLE) AS _BYTE

''' @brief Tests if a mouse button was pressed inside a Bounds2f region.
''' @param button Mouse button index (MOUSE_BUTTON_FIRST..MOUSE_BUTTON_LAST).
''' @param bounds Bounding rectangle to test.
''' @return _TRUE if pressed inside bounds, _FALSE otherwise.
DECLARE FUNCTION Input_IsMousePressInBounds (button AS LONG, bounds AS Bounds2f) AS _BYTE

''' @brief Returns true if gamepad activity occurred this frame.
''' @return _TRUE if a gamepad event occurred, _FALSE otherwise.
DECLARE FUNCTION Input_HasGamepadEvent () AS _BYTE

''' @brief Checks if a gamepad is connected.
''' @param gamepadIndex 1-based gamepad index (1..2).
''' @return _TRUE if connected, _FALSE otherwise.
DECLARE FUNCTION Input_IsGamepadConnected (gamepadIndex AS LONG) AS _BYTE

''' @brief Returns the normalized left stick X axis [-1.0, 1.0].
''' @param gamepadIndex 1-based gamepad index (1..2).
''' @return Normalized axis value in [-1.0, 1.0].
DECLARE FUNCTION Input_GetGamepadStickLX (gamepadIndex AS LONG) AS DOUBLE

''' @brief Returns the normalized left stick Y axis [-1.0, 1.0].
''' @param gamepadIndex 1-based gamepad index (1..2).
''' @return Normalized axis value in [-1.0, 1.0].
DECLARE FUNCTION Input_GetGamepadStickLY (gamepadIndex AS LONG) AS DOUBLE

''' @brief Returns the normalized right stick X axis [-1.0, 1.0].
''' @param gamepadIndex 1-based gamepad index (1..2).
''' @return Normalized axis value in [-1.0, 1.0].
DECLARE FUNCTION Input_GetGamepadStickRX (gamepadIndex AS LONG) AS DOUBLE

''' @brief Returns the normalized right stick Y axis [-1.0, 1.0].
''' @param gamepadIndex 1-based gamepad index (1..2).
''' @return Normalized axis value in [-1.0, 1.0].
DECLARE FUNCTION Input_GetGamepadStickRY (gamepadIndex AS LONG) AS DOUBLE

''' @brief Gets the normalized left stick vector.
''' @param vec Output vector receiving the stick coordinates.
''' @param gamepadIndex 1-based gamepad index (1..2).
DECLARE SUB Input_GetGamepadStickL (vec AS Vector2f, gamepadIndex AS LONG)

''' @brief Gets the normalized right stick vector.
''' @param vec Output vector receiving the stick coordinates.
''' @param gamepadIndex 1-based gamepad index (1..2).
DECLARE SUB Input_GetGamepadStickR (vec AS Vector2f, gamepadIndex AS LONG)

''' @brief Gets a gamepad axis value by axis index (GAMEPAD_AXIS_*).
''' @param axisIndex Axis identifier (GAMEPAD_AXIS_*).
''' @param gamepadIndex 1-based gamepad index (1..2).
''' @return Normalized axis value in [-1.0, 1.0].
DECLARE FUNCTION Input_GetGamepadAxis (axisIndex AS LONG, gamepadIndex AS LONG) AS DOUBLE

''' @brief Checks if a gamepad button is currently held down.
''' @param buttonIndex Button identifier (GAMEPAD_BUTTON_FIRST..GAMEPAD_BUTTON_LAST).
''' @param gamepadIndex 1-based gamepad index (1..2).
''' @return _TRUE if held down, _FALSE otherwise.
DECLARE FUNCTION Input_IsGamepadButtonDown (buttonIndex AS LONG, gamepadIndex AS LONG) AS _BYTE

''' @brief Checks if a gamepad button was pressed down this frame.
''' @param buttonIndex Button identifier (GAMEPAD_BUTTON_FIRST..GAMEPAD_BUTTON_LAST).
''' @param gamepadIndex 1-based gamepad index (1..2).
''' @return _TRUE if pressed this frame, _FALSE otherwise.
DECLARE FUNCTION Input_WasGamepadButtonPressed (buttonIndex AS LONG, gamepadIndex AS LONG) AS _BYTE

''' @brief Checks if a gamepad button was pressed down this frame and consumes the flag.
''' @param buttonIndex Button identifier (GAMEPAD_BUTTON_FIRST..GAMEPAD_BUTTON_LAST).
''' @param gamepadIndex 1-based gamepad index (1..2).
''' @return _TRUE if pressed this frame, _FALSE otherwise.
DECLARE FUNCTION Input_GetGamepadButtonPressed (buttonIndex AS LONG, gamepadIndex AS LONG) AS _BYTE

''' @brief Checks if a gamepad button was released this frame.
''' @param buttonIndex Button identifier (GAMEPAD_BUTTON_FIRST..GAMEPAD_BUTTON_LAST).
''' @param gamepadIndex 1-based gamepad index (1..2).
''' @return _TRUE if released this frame, _FALSE otherwise.
DECLARE FUNCTION Input_WasGamepadButtonReleased (buttonIndex AS LONG, gamepadIndex AS LONG) AS _BYTE

''' @brief Sets the analog stick deadzone (clamped between 0.0 and 0.99).
''' @param deadzone Deadzone threshold in [0.0, 0.99].
DECLARE SUB Input_SetGamepadDeadzone (deadzone AS DOUBLE)

''' @brief Returns the current analog stick deadzone.
''' @return Current deadzone threshold in [0.0, 0.99].
DECLARE FUNCTION Input_GetGamepadDeadzone () AS DOUBLE

''' @brief Compatibility function returning raw controller stick axis (1..254).
''' @param axis Axis index (0 = X, 1 = Y).
''' @return Scaled axis value in [1, 254], or 127 for unsupported axes.
DECLARE FUNCTION Input_GetControllerAxis (axis AS INTEGER) AS INTEGER

''' @brief Compatibility function returning button state for Gamepad 1.
''' @param button Button identifier (GAMEPAD_BUTTON_FIRST..GAMEPAD_BUTTON_LAST).
''' @return Non-zero if held down, 0 otherwise.
DECLARE FUNCTION Input_IsControllerButtonPressed (button AS INTEGER) AS INTEGER

''' @brief TUI navigation: returns true if Up navigation was triggered (Arrow Up, Keypad Up, or Stick Up pulse).
''' @return _TRUE if Up navigation fired, _FALSE otherwise.
DECLARE FUNCTION Input_NavUp () AS _BYTE

''' @brief TUI navigation: returns true if Down navigation was triggered.
''' @return _TRUE if Down navigation fired, _FALSE otherwise.
DECLARE FUNCTION Input_NavDown () AS _BYTE

''' @brief TUI navigation: returns true if Left navigation was triggered.
''' @return _TRUE if Left navigation fired, _FALSE otherwise.
DECLARE FUNCTION Input_NavLeft () AS _BYTE

''' @brief TUI navigation: returns true if Right navigation was triggered.
''' @return _TRUE if Right navigation fired, _FALSE otherwise.
DECLARE FUNCTION Input_NavRight () AS _BYTE

''' @brief TUI navigation: returns true if Confirm action was triggered (Enter, Space, or Gamepad Button A / Start).
''' @return _TRUE if Confirm fired, _FALSE otherwise.
DECLARE FUNCTION Input_NavConfirm () AS _BYTE

''' @brief TUI navigation: returns true if Cancel action was triggered (Escape or Gamepad Button B / Back).
''' @return _TRUE if Cancel fired, _FALSE otherwise.
DECLARE FUNCTION Input_NavCancel () AS _BYTE

''' @brief TUI navigation: returns true if Page Up navigation was triggered (PageUp or Left Bumper).
''' @return _TRUE if Page Up fired, _FALSE otherwise.
DECLARE FUNCTION Input_NavPageUp () AS _BYTE

''' @brief TUI navigation: returns true if Page Down navigation was triggered (PageDown or Right Bumper).
''' @return _TRUE if Page Down fired, _FALSE otherwise.
DECLARE FUNCTION Input_NavPageDown () AS _BYTE

''' @brief TUI navigation: returns true if Home was triggered (Home or Keypad Home).
''' @return _TRUE if Home fired, _FALSE otherwise.
DECLARE FUNCTION Input_NavHome () AS _BYTE

''' @brief TUI navigation: returns true if End was triggered (End or Keypad End).
''' @return _TRUE if End fired, _FALSE otherwise.
DECLARE FUNCTION Input_NavEnd () AS _BYTE

''' @brief Returns true if window resize or close occurred.
''' @return _TRUE if a window event occurred, _FALSE otherwise.
DECLARE FUNCTION Input_HasWindowEvent () AS _BYTE

''' @brief Returns true if window close was requested.
''' @return _TRUE if window close was requested, _FALSE otherwise.
DECLARE FUNCTION Input_WindowShouldClose () AS _BYTE

''' @brief Sets the window should close state.
''' @param shouldClose _TRUE to flag the window for closing, _FALSE to clear.
DECLARE SUB Input_SetWindowShouldClose (shouldClose AS _BYTE)

''' @brief Returns true if the window was resized this frame.
''' @return _TRUE if resized this frame, _FALSE otherwise.
DECLARE FUNCTION Input_WasWindowResized () AS _BYTE

''' @brief Returns the new window width if resized.
''' @return New window width.
DECLARE FUNCTION Input_GetWindowResizeWidth () AS SINGLE

''' @brief Returns the new window height if resized.
''' @return New window height.
DECLARE FUNCTION Input_GetWindowResizeHeight () AS SINGLE

''' @brief Gets the new window size vector if resized.
''' @param size Output vector receiving the new window dimensions.
DECLARE SUB Input_GetWindowResizeSize (size AS Vector2f)

''' @brief Returns true if one or more files were dropped onto the window during this frame.
''' @return _TRUE if dropped files are available, _FALSE otherwise.
''' @note The application must call _ACCEPTFILEDROP after creating its graphics window.
DECLARE FUNCTION Input_HasDroppedFiles () AS _BYTE

''' @brief Returns the number of files dropped onto the window during this frame.
''' @return Count of dropped files (0 if none).
DECLARE FUNCTION Input_GetDroppedFileCount () AS LONG

''' @brief Returns a dropped file path by 1-based index for the current frame.
''' @param index 1-based dropped file index (1..Input_GetDroppedFileCount).
''' @return Dropped file path string, or empty string if index is out of bounds.
DECLARE FUNCTION Input_GetDroppedFile (index AS LONG) AS STRING
