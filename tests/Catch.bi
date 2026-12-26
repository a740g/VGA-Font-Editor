'-----------------------------------------------------------------------------------------------------------------------
' Minimalistic test framework library for QB64-PE
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

$IF TEST_STRICT = DEFINED AND TEST_STRICT = TRUE THEN
    _DEFINE A-Z AS LONG
    OPTION _EXPLICITARRAY
    OPTION _EXPLICIT
$END IF

$IF TEST_CONSOLE_ONLY = DEFINED AND TEST_CONSOLE_ONLY = TRUE THEN
    $CONSOLE:ONLY
$ELSE
    $CONSOLE
$END IF

'$INCLUDE:'../source/Time.bi'

CONST __TEST_COLOR_HEADER~%% = 36~%% ' light cyan
CONST __TEST_COLOR_PASS~%% = 32~%% ' light green
CONST __TEST_COLOR_FAIL~%% = 31~%% ' light red
CONST __TEST_COLOR_SKIP~%% = 33~%% ' yellow
CONST __TEST_COLOR_NOTE~%% = 90~%% ' dark gray
CONST __TEST_COLOR_NAME~%% = 97~%% ' white
CONST __TEST_COLOR_ARROW~%% = 94~%% ' light blue
CONST __TEST_COLOR_KIND~%% = 35~%% ' magenta
CONST __TEST_SEPARATOR_WIDTH& = 79&

TYPE __Test_StateData
    testsRun AS LONG
    assertions AS LONG
    failures AS LONG
    currentTestName AS STRING
    currentTestChecks AS LONG
    currentTestFails AS LONG
    abortCurrentTest AS _BYTE
    skipCurrentTest AS _BYTE
    testStart AS _INTEGER64
    filter AS STRING
    errorHandlerEnabled AS _BYTE
    colorDisabled AS _BYTE
    exitOnEndDisabled AS _BYTE
    rngSeed AS _UNSIGNED _INTEGER64
END TYPE

DIM __Test_State AS __Test_StateData

ON ERROR GOTO __Test_ErrorHandler

__Test_ErrorHandler:
IF __Test_State.errorHandlerEnabled THEN
    DIM __Test_ErrorLine AS _UNSIGNED _INTEGER64: __Test_ErrorLine = _INCLERRORLINE
    DIM __Test_ErrorFile AS STRING

    IF __Test_ErrorLine THEN
        __Test_ErrorFile = _INCLERRORFILE$
    ELSE
        __Test_ErrorLine = _ERRORLINE
        IF __Test_ErrorLine = 0 THEN __Test_ErrorLine = ERL

        __Test_ErrorFile = _INCLERRORFILE$
        IF LEN(__Test_ErrorFile) = 0 THEN __Test_ErrorFile = "main module"
    END IF

    __Test_SetColor __TEST_COLOR_FAIL: __Test_PrintLn "Runtime error" + STR$(ERR) + " (" + LCASE$(_ERRORMESSAGE$) + ") on line" + STR$(__Test_ErrorLine) + " in " + __Test_ErrorFile

    __Test_ResetColor

    IF __Test_State.exitOnEndDisabled THEN
        END 1
    ELSE
        SYSTEM 1
    END IF
ELSE
    __Test_State.errorHandlerEnabled = _TRUE
END IF

''' @brief Initializes the test framework, resets counters, and prints test environment information.
SUB TEST_BEGIN_ALL ()
    SHARED __Test_State AS __Test_StateData

    __Test_State.testsRun = 0
    __Test_State.assertions = 0
    __Test_State.failures = 0
    __Test_State.filter = _TRIM$(COMMAND$)

    IF __Test_State.rngSeed = 0 THEN
        DO
            __Test_State.rngSeed = TIMER(0.001) * 1000
        LOOP UNTIL __Test_State.rngSeed

        RANDOMIZE __Test_State.rngSeed
    END IF

    __Test_SetColor __TEST_COLOR_HEADER: __Test_PrintLn "OS: " + _OS$
    __Test_SetColor __TEST_COLOR_HEADER: __Test_PrintLn "Date: " + DATE$
    __Test_SetColor __TEST_COLOR_HEADER: __Test_PrintLn "Time: " + TIME$
    __Test_SetColor __TEST_COLOR_HEADER: __Test_PrintLn "Executable: " + COMMAND$(0)
    __Test_SetColor __TEST_COLOR_HEADER: __Test_PrintLn "Working directory: " + _CWD$
    __Test_SetColor __TEST_COLOR_HEADER: __Test_PrintLn "Random number seed:" + STR$(__Test_State.rngSeed)
    __Test_SetColor __TEST_COLOR_HEADER: __Test_PrintLn "Runtime error handler: " + _IIF(__Test_State.errorHandlerEnabled, "enabled", "disabled")
    __Test_SetColor __TEST_COLOR_HEADER: __Test_PrintLn "Color output: " + _IIF(__Test_State.colorDisabled, "disabled", "enabled")
    __Test_SetColor __TEST_COLOR_HEADER: __Test_PrintLn "Auto exit: " + _IIF(__Test_State.exitOnEndDisabled, "disabled", "enabled")
    __Test_SetColor __TEST_COLOR_HEADER: __Test_PrintLn "Catch test framework library for QB64-PE initialized"
    __Test_SetColor __TEST_COLOR_NOTE: __Test_PrintLn STRING$(__TEST_SEPARATOR_WIDTH, "-")

    IF LEN(__Test_State.filter) THEN
        __Test_SetColor __TEST_COLOR_NOTE: __Test_PrintLn "Filter: " + _CHR_QUOTE + __Test_State.filter + _CHR_QUOTE
    END IF

    __Test_ResetColor
END SUB

''' @brief Finalizes the test run, prints summary statistics, and exits with a status code.
SUB TEST_END_ALL ()
    SHARED __Test_State AS __Test_StateData

    __Test_SetColor __TEST_COLOR_NOTE: __Test_PrintLn STRING$(__TEST_SEPARATOR_WIDTH, "-")
    __Test_SetColor __TEST_COLOR_NOTE: __Test_Print "Tests run :": __Test_SetColor __TEST_COLOR_NAME: __Test_PrintLn STR$(__Test_State.testsRun)
    __Test_SetColor __TEST_COLOR_NOTE: __Test_Print "Asserts   :": __Test_SetColor __TEST_COLOR_NAME: __Test_PrintLn STR$(__Test_State.assertions)
    __Test_SetColor __TEST_COLOR_NOTE: __Test_Print "Failures  :": __Test_SetColor __TEST_COLOR_NAME: __Test_PrintLn STR$(__Test_State.failures)

    IF __Test_State.failures THEN
        __Test_SetColor __TEST_COLOR_FAIL: __Test_PrintLn "RESULT    : FAILURE"
    ELSE
        __Test_SetColor __TEST_COLOR_PASS: __Test_PrintLn "RESULT    : SUCCESS"
    END IF

    __Test_ResetColor

    IF NOT __Test_State.exitOnEndDisabled THEN
        SYSTEM _IIF(__Test_State.failures > 0, 1, 0)
    END IF
END SUB

''' @brief Starts a new test case with the specified name.
''' @param testName The descriptive name of the test case.
SUB TEST_CASE_BEGIN (testName AS STRING)
    SHARED __Test_State AS __Test_StateData

    __Test_State.currentTestName = testName
    __Test_State.currentTestChecks = 0
    __Test_State.currentTestFails = 0
    __Test_State.abortCurrentTest = _FALSE
    __Test_State.skipCurrentTest = _FALSE
    __Test_State.testsRun = __Test_State.testsRun + 1
    __Test_State.testStart = Time_GetMilliseconds

    IF LEN(__Test_State.filter) THEN
        IF INSTR(UCASE$(testName), UCASE$(__Test_State.filter)) = 0 THEN
            __Test_State.skipCurrentTest = _TRUE
            __Test_State.abortCurrentTest = _TRUE
        END IF
    END IF

    __Test_SetColor __TEST_COLOR_ARROW: __Test_Print "->": __Test_ResetColor: __Test_Print " "
    __Test_SetColor __TEST_COLOR_NAME: __Test_Print testName
    IF __Test_State.skipCurrentTest THEN
        __Test_Print " "
        __Test_PrintTag "SKIP", __TEST_COLOR_SKIP
    END IF
    __Test_PrintLn _STR_EMPTY

    __Test_ResetColor
END SUB

''' @brief Ends the current test case and prints its results and execution duration.
SUB TEST_CASE_END
    SHARED __Test_State AS __Test_StateData

    DIM durMs AS _INTEGER64: durMs = Time_GetMilliseconds - __Test_State.testStart

    __Test_Print "  "
    IF __Test_State.skipCurrentTest THEN
        __Test_PrintTag "SKIP", __TEST_COLOR_SKIP
        __Test_SetColor __TEST_COLOR_NOTE: __Test_PrintLn "(0 asserts, 0 fails," + STR$(durMs) + " ms)"
    ELSEIF __Test_State.currentTestFails = 0 THEN
        __Test_PrintTag "OK", __TEST_COLOR_PASS
        __Test_SetColor __TEST_COLOR_NOTE: __Test_PrintLn "(" + _TOSTR$(__Test_State.currentTestChecks) + " asserts, 0 fails," + STR$(durMs) + " ms)"
    ELSE
        __Test_PrintTag "FAIL", __TEST_COLOR_FAIL
        __Test_SetColor __TEST_COLOR_NOTE: __Test_PrintLn "(" + _TOSTR$(__Test_State.currentTestChecks) + " asserts," + STR$(__Test_State.currentTestFails) + " fails," + STR$(durMs) + " ms)"
    END IF

    __Test_ResetColor
END SUB

''' @brief Asserts that a condition is true; records a failure if false without aborting the test.
''' @param cond The condition expression to test.
''' @param expr The string representation of the expression being tested.
SUB TEST_CHECK (cond AS _INTEGER64, expr AS STRING)
    SHARED __Test_State AS __Test_StateData

    IF __Test_State.abortCurrentTest THEN EXIT SUB

    __Test_State.assertions = __Test_State.assertions + 1
    __Test_State.currentTestChecks = __Test_State.currentTestChecks + 1

    IF cond THEN EXIT SUB

    __Test_State.failures = __Test_State.failures + 1
    __Test_State.currentTestFails = __Test_State.currentTestFails + 1
    __Test_PrintFailure "TEST_CHECK", expr
END SUB

''' @brief Asserts that a condition is true without an expression label.
''' @param cond The condition expression to test.
SUB TEST_CHECK2 (cond AS _INTEGER64)
    TEST_CHECK cond, _STR_EMPTY
END SUB

''' @brief Asserts that a condition is false; records a failure if true without aborting the test.
''' @param cond The condition expression to test.
''' @param expr The string representation of the expression being tested.
SUB TEST_CHECK_FALSE (cond AS _INTEGER64, expr AS STRING)
    SHARED __Test_State AS __Test_StateData

    IF __Test_State.abortCurrentTest THEN EXIT SUB

    __Test_State.assertions = __Test_State.assertions + 1
    __Test_State.currentTestChecks = __Test_State.currentTestChecks + 1

    IF _NEGATE cond THEN EXIT SUB

    __Test_State.failures = __Test_State.failures + 1
    __Test_State.currentTestFails = __Test_State.currentTestFails + 1
    __Test_PrintFailure "TEST_CHECK_FALSE", expr
END SUB

''' @brief Asserts that a condition is false without an expression label.
''' @param cond The condition expression to test.
SUB TEST_CHECK_FALSE2 (cond AS _INTEGER64)
    TEST_CHECK_FALSE cond, _STR_EMPTY
END SUB

''' @brief Asserts that a condition is true; aborts the current test case immediately if false.
''' @param cond The condition expression to test.
''' @param expr The string representation of the expression being tested.
SUB TEST_REQUIRE (cond AS _INTEGER64, expr AS STRING)
    SHARED __Test_State AS __Test_StateData

    IF __Test_State.abortCurrentTest THEN EXIT SUB

    __Test_State.assertions = __Test_State.assertions + 1
    __Test_State.currentTestChecks = __Test_State.currentTestChecks + 1

    IF cond THEN EXIT SUB

    __Test_State.failures = __Test_State.failures + 1
    __Test_State.currentTestFails = __Test_State.currentTestFails + 1
    __Test_PrintFailure "TEST_REQUIRE", expr
    __Test_State.abortCurrentTest = _TRUE
END SUB

''' @brief Asserts that a condition is true and aborts on failure without an expression label.
''' @param cond The condition expression to test.
SUB TEST_REQUIRE2 (cond AS _INTEGER64)
    TEST_REQUIRE cond, _STR_EMPTY
END SUB

''' @brief Asserts that a condition is false; aborts the current test case immediately if true.
''' @param cond The condition expression to test.
''' @param expr The string representation of the expression being tested.
SUB TEST_REQUIRE_FALSE (cond AS _INTEGER64, expr AS STRING)
    SHARED __Test_State AS __Test_StateData

    IF __Test_State.abortCurrentTest THEN EXIT SUB

    __Test_State.assertions = __Test_State.assertions + 1
    __Test_State.currentTestChecks = __Test_State.currentTestChecks + 1

    IF _NEGATE cond THEN EXIT SUB

    __Test_State.failures = __Test_State.failures + 1
    __Test_State.currentTestFails = __Test_State.currentTestFails + 1
    __Test_PrintFailure "TEST_REQUIRE_FALSE", expr
    __Test_State.abortCurrentTest = _TRUE
END SUB

''' @brief Asserts that a condition is false and aborts on failure without an expression label.
''' @param cond The condition expression to test.
SUB TEST_REQUIRE_FALSE2 (cond AS _INTEGER64)
    TEST_REQUIRE_FALSE cond, _STR_EMPTY
END SUB

''' @brief Checks whether the current test case was aborted by a failed requirement.
''' @return _TRUE if the current test case was aborted, _FALSE otherwise.
FUNCTION TEST_ABORTED () AS _BYTE
    SHARED __Test_State AS __Test_StateData
    TEST_ABORTED = __Test_State.abortCurrentTest
END FUNCTION

''' @brief Enables or disables ANSI color output in test reports.
''' @param enable _TRUE to enable colored output, _FALSE to disable.
SUB TEST_ENABLE_COLOR (enable AS _INTEGER64)
    SHARED __Test_State AS __Test_StateData
    __Test_State.colorDisabled = (enable = _FALSE)
END SUB

''' @brief Enables or disables automatic termination of the process when TEST_END_ALL completes.
''' @param enable _TRUE to call SYSTEM/END on completion, _FALSE to return normally.
SUB TEST_ENABLE_EXIT_ON_END (enable AS _INTEGER64)
    SHARED __Test_State AS __Test_StateData
    __Test_State.exitOnEndDisabled = (enable = _FALSE)
END SUB

''' @brief Sets the pseudo-random number generator seed used for the test run.
''' @param rngSeed The 64-bit seed value.
SUB TEST_SET_RNG_SEED (rngSeed AS _UNSIGNED _INTEGER64)
    SHARED __Test_State AS __Test_StateData
    __Test_State.rngSeed = rngSeed
    RANDOMIZE rngSeed
END SUB

''' @brief Internal helper to set terminal foreground color via ANSI escape codes.
''' @param fg The ANSI color code number.
SUB __Test_SetColor (fg AS _UNSIGNED _BYTE)
    SHARED __Test_State AS __Test_StateData
    IF NOT __Test_State.colorDisabled THEN __Test_Print _CHR_ESC + "[" + _TOSTR$(fg) + "m"
END SUB

''' @brief Internal helper to reset terminal color to defaults.
SUB __Test_ResetColor ()
    SHARED __Test_State AS __Test_StateData
    IF NOT __Test_State.colorDisabled THEN __Test_Print _CHR_ESC + "[0m"
END SUB

''' @brief Internal helper to print a formatted status tag enclosed in brackets.
''' @param tag The tag text to display (e.g., "OK", "FAIL", "SKIP").
''' @param fg The ANSI color code for the tag.
SUB __Test_PrintTag (tag AS STRING, fg AS _UNSIGNED _BYTE)
    __Test_SetColor fg: __Test_Print "[" + tag + "] "
    __Test_ResetColor
END SUB

''' @brief Internal helper to print a formatted assertion failure message.
''' @param kind The assertion kind (e.g., "TEST_CHECK", "TEST_REQUIRE").
''' @param expr The expression string that failed.
SUB __Test_PrintFailure (kind AS STRING, expr AS STRING)
    __Test_SetColor __TEST_COLOR_FAIL: __Test_Print "    "
    __Test_PrintTag "FAIL", __TEST_COLOR_FAIL
    IF LEN(expr) THEN
        __Test_SetColor __TEST_COLOR_KIND: __Test_Print kind + ": "
        __Test_SetColor __TEST_COLOR_NAME: __Test_PrintLn expr
    ELSE
        __Test_SetColor __TEST_COLOR_KIND: __Test_PrintLn kind
    END IF

    __Test_ResetColor
END SUB

''' @brief Internal helper to print a message to standard output without a newline.
''' @param message The text string to print.
SUB __Test_Print (message AS STRING)
    DECLARE LIBRARY
        SUB __Test_PrintF ALIAS "::printf" (formatText AS STRING, message AS STRING)
    END DECLARE

    __Test_PrintF "%s" + _CHR_NUL, message + _CHR_NUL
END SUB

''' @brief Internal helper to print a message to standard output followed by a newline.
''' @param message The text string to print.
SUB __Test_PrintLn (message AS STRING)
    DECLARE LIBRARY
        SUB __Test_PutS ALIAS "::puts" (message AS STRING)
    END DECLARE

    __Test_PutS message + _CHR_NUL
END SUB
