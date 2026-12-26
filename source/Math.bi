'-----------------------------------------------------------------------------------------------------------------------
' Math routines
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

''' @brief Generates a random integer within an inclusive range.
''' @param minimum Inclusive lower bound.
''' @param maximum Inclusive upper bound, greater than or equal to minimum.
''' @return A random integer between minimum and maximum.
FUNCTION Math_GetRandomBetween (minimum AS LONG, maximum AS LONG) AS LONG
    Math_GetRandomBetween = INT(RND * (maximum - minimum + 1)) + minimum
END FUNCTION
