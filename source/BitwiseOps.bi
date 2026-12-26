'-----------------------------------------------------------------------------------------------------------------------
' Bitwise operation routines
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$INCLUDEONCE

' Reverses the bits in an 8-bit number
FUNCTION ReverseBitsByte~%% (x AS _UNSIGNED _BYTE)
    DIM reversedX AS _UNSIGNED _BYTE: reversedX = _SHL(x AND &H55, 1) OR _SHR(x AND &HAA, 1)
    reversedX = _SHL(reversedX AND &H33, 2) OR _SHR(reversedX AND &HCC, 2)
    ReverseBitsByte = _SHR(reversedX, 4) OR _SHL(reversedX, 4)
END FUNCTION
