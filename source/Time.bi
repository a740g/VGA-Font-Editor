'-----------------------------------------------------------------------------------------------------------------------
' Time related routines
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

CONST TIME_MILLISECONDS_PER_SECOND~&& = 1000~&&

DECLARE LIBRARY
    ''' @brief Retrieves the number of ticks since the application started.
    ''' @return Number of ticks (1000 ticks = 1 second) as a 64-bit integer.
    FUNCTION Time_GetMilliseconds ALIAS "::GetTicks" () AS _UNSIGNED _INTEGER64
END DECLARE

''' @brief Measures the number of times this function is called per second.
''' @return The number of calls per second.
DECLARE FUNCTION Time_MeasureHertz () AS _UNSIGNED LONG
