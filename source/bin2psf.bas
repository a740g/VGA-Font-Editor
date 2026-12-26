'-----------------------------------------------------------------------------------------------------------------------
' Tiny tool to convert raw VGA character ROM to PSF1 (PC Screen Font v1) format
' See https://github.com/spacerace/romfont to learn more about VGA ROM fonts or character ROM
' See https://www.win.tue.nl/~aeb/linux/kbd/font-formats-1.html to learn about the PSF format
'
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

_DEFINE A-Z AS LONG
OPTION _EXPLICIT
OPTION BASE 1
'$STATIC

$CONSOLE:ONLY

'$INCLUDE:'PSF1.bi'

' Change to the directory specified by the environment
CHDIR _STARTDIR$

' If there are no command line parameters just show some info and exit
IF _COMMANDCOUNT < 1 THEN
    PRINT
    PRINT "Bin2PSF: Converts raw VGA ROM fonts to PSF1 (PC Screen Font v1)"
    PRINT
    PRINT "Copyright (c) 2026 Samuel Gomes"
    PRINT
    PRINT "https://github.com/a740g"
    PRINT
    PRINT "Usage: bin2psf [filespec]"
    PRINT
    PRINT "Note:"
    PRINT " * This will create filespec.psf"
    PRINT " * Bulk convert files using wildcards"
    PRINT " * If filespec.psf already exists, then it will not be overwritten"
    PRINT " * The tool assumes that the file includes all 256 glyphs"
    PRINT
    SYSTEM
END IF

PRINT

DIM AS LONG i, fontHeight

' Convert all files requested
FOR i = 1 TO _COMMANDCOUNT
    PRINT "Attempting to convert "; COMMAND$(i); " ... ";
    fontHeight = __App_ConvertBin2PSF(COMMAND$(i), COMMAND$(i) + ".psf")
    IF fontHeight > 0 THEN
        PRINT "8 x"; fontHeight; "done!"
    ELSE
        PRINT "failed!"
    END IF
NEXT i

SYSTEM

''' @brief Converts a raw 256-glyph VGA ROM font file to PSF1 format.
''' @param binFileName Source raw ROM font file path.
''' @param psfFileName Destination PSF1 file path. Must not already exist.
''' @return Detected font height in pixels on success, or 0 on failure.
FUNCTION __App_ConvertBin2PSF (binFileName AS STRING, psfFileName AS STRING) AS LONG
    IF _FILEEXISTS(binFileName) _ANDALSO NOT _FILEEXISTS(psfFileName) THEN
        ' Open the raw ROM font file
        DIM binFileHandle AS LONG: binFileHandle = FREEFILE
        OPEN binFileName FOR BINARY ACCESS READ AS binFileHandle

        ' Get and store the raw file size
        DIM fontHeight AS LONG: fontHeight = LOF(binFileHandle)

        ' Basic check: the raw font should be a nonzero multiple of 256 bytes
        IF fontHeight MOD 256 <> 0 _ORELSE fontHeight = 0 THEN
            CLOSE binFileHandle
            EXIT FUNCTION
        END IF

        ' Open the PSF file
        DIM psfFileHandle AS LONG: psfFileHandle = FREEFILE
        OPEN psfFileName FOR BINARY ACCESS WRITE AS psfFileHandle

        ' Calculate font height
        fontHeight = fontHeight \ 256

        ' Write the magic ID
        DIM buffer AS STRING: buffer = CHR$(PSF1_MAGIC0) + CHR$(PSF1_MAGIC1)
        PUT psfFileHandle, , buffer

        ' Write mode (zero)
        buffer = CHR$(_ASC_NUL)
        PUT psfFileHandle, , buffer

        ' Write character height
        buffer = CHR$(fontHeight)
        PUT psfFileHandle, , buffer

        ' Read and write the font data
        buffer = INPUT$(fontHeight * 256, binFileHandle)
        PUT psfFileHandle, , buffer

        ' Close all files
        CLOSE psfFileHandle, binFileHandle

        __App_ConvertBin2PSF = fontHeight
    END IF
END FUNCTION
