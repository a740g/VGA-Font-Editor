'-----------------------------------------------------------------------------------------------------------------------
' Math routines
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

' Reverses the bits in an 8-bit number
FUNCTION ReverseBitsByte~%% (x AS _UNSIGNED _BYTE)
    DIM reversedX AS _UNSIGNED _BYTE: reversedX = _SHL(x AND &H55, 1) OR _SHR(x AND &HAA, 1)
    reversedX = _SHL(reversedX AND &H33, 2) OR _SHR(reversedX AND &HCC, 2)
    ReverseBitsByte = _SHR(reversedX, 4) OR _SHL(reversedX, 4)
END FUNCTION

''' @brief Generates a random integer within an inclusive range.
''' @param minimum Inclusive lower bound.
''' @param maximum Inclusive upper bound, greater than or equal to minimum.
''' @return A random integer between minimum and maximum.
FUNCTION Math_GetRandomBetween (minimum AS LONG, maximum AS LONG) AS LONG
    Math_GetRandomBetween = INT(RND * (maximum - minimum + 1)) + minimum
END FUNCTION
