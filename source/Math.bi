'-----------------------------------------------------------------------------------------------------------------------
' Math routines
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

''' @brief Reverses the bit order of an 8-bit unsigned value.
''' @param value The byte whose bits should be reversed.
''' @return The byte with all 8 bits reversed.
DECLARE FUNCTION Math_ReverseBitsByte (value AS _UNSIGNED _BYTE) AS _UNSIGNED _BYTE

''' @brief Generates a random integer within an inclusive range.
''' @param minimum Inclusive lower bound.
''' @param maximum Inclusive upper bound, greater than or equal to minimum.
''' @return A random integer between minimum and maximum.
DECLARE FUNCTION Math_GetRandomBetween (minimum AS LONG, maximum AS LONG) AS LONG
