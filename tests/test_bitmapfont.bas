'-----------------------------------------------------------------------------------------------------------------------
' Automated tests for BitmapFont
' Copyright (c) 2026 Samuel Gomes
'-----------------------------------------------------------------------------------------------------------------------

$LET TEST_STRICT = TRUE
$LET TEST_CONSOLE_ONLY = TRUE

'$INCLUDE:'Catch.bi'
'$INCLUDE:'../source/BitmapFont.bi'

CONST __TEST_TMP_PSF = "_tmp_test_out.psf"

TEST_BEGIN_ALL

Test_CreateCloneFree
Test_PixelAndBitmapMultiWidth
Test_GlyphTransformsAndLines
Test_ResizeCanvasAndResample
Test_RawImportAndRejection
Test_PSF1EncodeAndSave
Test_BDFEncodeAndSave
Test_BuiltinGlyph
Test_SoftwareAtlasAndDirtyUpdate
Test_RenderAndScaling
Test_LoadFontAndProbing
Test_AtlasImports
Test_AtlasScalers
Test_PSFHeaderInspection
Test_AutoLoadAndLosslessExport
Test_StressLoadCloneFree

TEST_END_ALL

''' @brief Verifies Create, Clone (including self-clone), Free, and dimension error handling.
SUB Test_CreateCloneFree ()
    TEST_CASE_BEGIN "Create / Clone / Free"

    DIM fontA AS BitmapFont
    DIM fontB AS BitmapFont

    TEST_CHECK_FALSE BitmapFont_Create(fontA, 0, 16), "reject zero width"
    TEST_CHECK fontA.lastError = BITMAPFONT_ERR_BAD_DIMENSIONS, "zero width error code"

    TEST_CHECK_FALSE BitmapFont_Create(fontA, 8, 0), "reject zero height"
    TEST_CHECK fontA.lastError = BITMAPFONT_ERR_BAD_DIMENSIONS, "zero height error code"

    TEST_REQUIRE BitmapFont_Create(fontA, 8, 16), "create 8x16"
    TEST_CHECK fontA.isValid, "fontA isValid"
    TEST_CHECK BitmapFont_GetWidth(fontA) = 8, "width = 8"
    TEST_CHECK BitmapFont_GetHeight(fontA) = 16, "height = 16"
    TEST_CHECK fontA.rowBytes = 1, "rowBytes = 1"
    TEST_CHECK fontA.glyphBytes = 16, "glyphBytes = 16"
    TEST_CHECK LEN(fontA.glyphData) = 4096, "glyphData len = 4096"
    TEST_CHECK BitmapFont_GetStringWidth(fontA, "ABC") = 24, "string width"
    TEST_CHECK BitmapFont_GetStringWidthScaled(fontA, "ABC", 1.5!) = 36, "scaled string width"
    TEST_CHECK BitmapFont_GetStringWidthScaled(fontA, "ABC", 0!) = 0, "scaled string width rejects 0"
    TEST_CHECK BitmapFont_GetLastError(fontA) = BITMAPFONT_OK, "last error OK"
    TEST_CHECK BitmapFont_GetErrorText(BITMAPFONT_ERR_WIDTH_NOT_8) = "PSF1 export requires glyph width of 8 pixels", "error text"

    BitmapFont_SetGlyphPixel fontA, 65, 3, 5, _TRUE
    BitmapFont_Clone fontA, fontB
    TEST_CHECK fontB.isValid, "cloned font isValid"
    TEST_CHECK BitmapFont_GetGlyphPixel(fontB, 65, 3, 5), "cloned pixel set"

    BitmapFont_SetGlyphPixel fontB, 65, 3, 5, _FALSE
    TEST_CHECK BitmapFont_GetGlyphPixel(fontA, 65, 3, 5), "clone is independent"

    BitmapFont_Clone fontA, fontA
    TEST_CHECK fontA.isValid, "self-clone keeps font valid"
    TEST_CHECK BitmapFont_GetGlyphPixel(fontA, 65, 3, 5), "self-clone preserves pixels"

    BitmapFont_Free fontA
    TEST_CHECK_FALSE fontA.isValid, "freed font invalid"
    TEST_CHECK LEN(fontA.glyphData) = 0, "freed buffer empty"
    TEST_CHECK BitmapFont_GetWidth(fontA) = 0, "freed width 0"
    BitmapFont_Free fontA ' idempotent
    BitmapFont_Free fontB

    TEST_CASE_END
END SUB

''' @brief Verifies pixel read/write, masking, and packed bitmap access across widths 1, 7, 8, 9, 16, and 25.
SUB Test_PixelAndBitmapMultiWidth ()
    TEST_CASE_BEGIN "Pixel and bitmap ops across multi-byte widths"

    DIM widths(1 TO 6) AS LONG
    widths(1) = 1
    widths(2) = 7
    widths(3) = 8
    widths(4) = 9
    widths(5) = 16
    widths(6) = 25

    DIM fontA AS BitmapFont
    DIM AS LONG i, w, h, expectedRowBytes
    DIM bmp AS STRING

    h = 5
    FOR i = 1 TO 6
        w = widths(i)
        expectedRowBytes = (w + 7) \ 8

        TEST_REQUIRE BitmapFont_Create(fontA, w, h), "create width " + _TOSTR$(w)
        TEST_CHECK fontA.rowBytes = expectedRowBytes, "rowBytes width " + _TOSTR$(w)

        ' Set first and last pixel of row 0 and row h-1
        BitmapFont_SetGlyphPixel fontA, 0, 0, 0, _TRUE
        BitmapFont_SetGlyphPixel fontA, 0, w - 1, 0, _TRUE
        BitmapFont_SetGlyphPixel fontA, 255, w - 1, h - 1, _TRUE

        TEST_CHECK BitmapFont_GetGlyphPixel(fontA, 0, 0, 0), "first px set w=" + _TOSTR$(w)
        TEST_CHECK BitmapFont_GetGlyphPixel(fontA, 0, w - 1, 0), "last px set w=" + _TOSTR$(w)
        TEST_CHECK BitmapFont_GetGlyphPixel(fontA, 255, w - 1, h - 1), "glyph 255 px set w=" + _TOSTR$(w)
        TEST_CHECK_FALSE BitmapFont_GetGlyphPixel(fontA, 0, w, 0), "oob x false w=" + _TOSTR$(w)
        TEST_CHECK_FALSE BitmapFont_GetGlyphPixel(fontA, 256, 0, 0), "oob glyph false w=" + _TOSTR$(w)

        ' Fill must keep trailing unused bits cleared
        BitmapFont_FillGlyph fontA, 1
        bmp = BitmapFont_GetGlyphBitmap(fontA, 1)
        TEST_CHECK LEN(bmp) = expectedRowBytes * h, "bitmap len w=" + _TOSTR$(w)
        IF (w AND 7) <> 0 THEN
            DIM unusedMask AS _UNSIGNED _BYTE
            unusedMask = (_SHL(1~%%, 8 - (w AND 7)) - 1~%%) AND 255~%%
            TEST_CHECK (ASC(bmp, expectedRowBytes) AND unusedMask) = 0, "trailing bits masked w=" + _TOSTR$(w)
        END IF

        BitmapFont_SetGlyphBitmap fontA, 2, bmp
        TEST_CHECK BitmapFont_GetGlyphBitmap(fontA, 2) = bmp, "SetGlyphBitmap round-trip w=" + _TOSTR$(w)

        BitmapFont_SetGlyphBitmap fontA, 2, "X"
        TEST_CHECK fontA.lastError = BITMAPFONT_ERR_INVALID_ARG, "SetGlyphBitmap rejects bad len"
    NEXT i

    BitmapFont_Free fontA
    TEST_CASE_END
END SUB

''' @brief Verifies Clear, Fill, Invert, FlipH, FlipV, Shift (clip/wrap), and H/V line helpers.
SUB Test_GlyphTransformsAndLines ()
    TEST_CASE_BEGIN "Glyph transforms and lines"

    DIM fontA AS BitmapFont
    TEST_REQUIRE BitmapFont_Create(fontA, 9, 6), "create 9x6"

    BitmapFont_SetGlyphPixel fontA, 65, 0, 0, _TRUE
    BitmapFont_SetGlyphPixel fontA, 65, 2, 1, _TRUE

    DIM origBmp AS STRING: origBmp = BitmapFont_GetGlyphBitmap(fontA, 65)

    ' Double FlipH is identity
    BitmapFont_FlipGlyphH fontA, 65
    TEST_CHECK BitmapFont_GetGlyphPixel(fontA, 65, 8, 0), "FlipH moves x=0 to x=8"
    TEST_CHECK BitmapFont_GetGlyphPixel(fontA, 65, 6, 1), "FlipH moves x=2 to x=6"
    BitmapFont_FlipGlyphH fontA, 65
    TEST_CHECK BitmapFont_GetGlyphBitmap(fontA, 65) = origBmp, "double FlipH identity"

    ' Double FlipV is identity
    BitmapFont_FlipGlyphV fontA, 65
    TEST_CHECK BitmapFont_GetGlyphPixel(fontA, 65, 0, 5), "FlipV moves y=0 to y=5"
    BitmapFont_FlipGlyphV fontA, 65
    TEST_CHECK BitmapFont_GetGlyphBitmap(fontA, 65) = origBmp, "double FlipV identity"

    ' Double Invert is identity
    BitmapFont_InvertGlyph fontA, 65
    TEST_CHECK_FALSE BitmapFont_GetGlyphPixel(fontA, 65, 0, 0), "Invert clears set pixel"
    TEST_CHECK BitmapFont_GetGlyphPixel(fontA, 65, 1, 0), "Invert sets clear pixel"
    BitmapFont_InvertGlyph fontA, 65
    TEST_CHECK BitmapFont_GetGlyphBitmap(fontA, 65) = origBmp, "double Invert identity"

    ' Shift wrap vs clip
    BitmapFont_ShiftGlyph fontA, 65, -1, -1, _TRUE
    TEST_CHECK BitmapFont_GetGlyphPixel(fontA, 65, 8, 5), "Shift wrap (-1,-1) -> (8,5)"
    TEST_CHECK BitmapFont_GetGlyphPixel(fontA, 65, 1, 0), "Shift wrap (2,1) -> (1,0)"

    BitmapFont_ShiftGlyph fontA, 65, 2, 0, _FALSE
    TEST_CHECK_FALSE BitmapFont_GetGlyphPixel(fontA, 65, 1, 5), "Shift clip discards wrapped x=8"
    TEST_CHECK BitmapFont_GetGlyphPixel(fontA, 65, 3, 0), "Shift clip moves x=1 to x=3"

    ' H/V lines and Clear
    BitmapFont_ClearGlyph fontA, 65
    BitmapFont_DrawGlyphLineH fontA, 65, 3, _TRUE
    TEST_CHECK BitmapFont_GetGlyphPixel(fontA, 65, 0, 3), "H line start"
    TEST_CHECK BitmapFont_GetGlyphPixel(fontA, 65, 8, 3), "H line end"
    BitmapFont_DrawGlyphLineH fontA, 65, 3, _FALSE
    TEST_CHECK_FALSE BitmapFont_GetGlyphPixel(fontA, 65, 4, 3), "H line cleared"

    BitmapFont_DrawGlyphLineV fontA, 65, 8, _TRUE
    TEST_CHECK BitmapFont_GetGlyphPixel(fontA, 65, 8, 0), "V line top"
    TEST_CHECK BitmapFont_GetGlyphPixel(fontA, 65, 8, 5), "V line bottom"

    BitmapFont_Free fontA
    TEST_CASE_END
END SUB

''' @brief Verifies ResizeCanvas alignments and box-area Resample (including in-place aliasing).
SUB Test_ResizeCanvasAndResample ()
    TEST_CASE_BEGIN "ResizeCanvas and Resample"

    DIM srcFont AS BitmapFont
    DIM dstFont AS BitmapFont

    TEST_REQUIRE BitmapFont_Create(srcFont, 4, 4), "create 4x4"
    BitmapFont_FillGlyph srcFont, 10
    BitmapFont_SetGlyphPixel srcFont, 20, 0, 0, _TRUE

    ' Pad left/top -> (0,0) stays at (0,0)
    TEST_REQUIRE BitmapFont_ResizeCanvas(srcFont, dstFont, 8, 8, BITMAPFONT_ALIGN_LEFT, BITMAPFONT_VALIGN_TOP), "pad TL"
    TEST_CHECK BitmapFont_GetWidth(dstFont) = 8 _ANDALSO BitmapFont_GetHeight(dstFont) = 8, "new dims 8x8"
    TEST_CHECK BitmapFont_GetGlyphPixel(dstFont, 20, 0, 0), "TL preserves (0,0)"
    TEST_CHECK_FALSE BitmapFont_GetGlyphPixel(dstFont, 20, 4, 4), "TL leaves padded area empty"

    ' Pad center -> offset (2,2)
    TEST_REQUIRE BitmapFont_ResizeCanvas(srcFont, dstFont, 8, 8, BITMAPFONT_ALIGN_CENTER, BITMAPFONT_VALIGN_CENTER), "pad center"
    TEST_CHECK BitmapFont_GetGlyphPixel(dstFont, 20, 2, 2), "center moves (0,0) to (2,2)"

    ' Pad right/bottom -> offset (4,4)
    TEST_REQUIRE BitmapFont_ResizeCanvas(srcFont, dstFont, 8, 8, BITMAPFONT_ALIGN_RIGHT, BITMAPFONT_VALIGN_BOTTOM), "pad BR"
    TEST_CHECK BitmapFont_GetGlyphPixel(dstFont, 20, 4, 4), "BR moves (0,0) to (4,4)"

    ' Exact 1:1 resample is identity
    TEST_REQUIRE BitmapFont_Resample(srcFont, dstFont, 4, 4, 128), "resample 1:1"
    TEST_CHECK BitmapFont_GetGlyphBitmap(dstFont, 20) = BitmapFont_GetGlyphBitmap(srcFont, 20), "1:1 identity"

    ' Upscale 4x4 -> 8x8 doubles filled area
    TEST_REQUIRE BitmapFont_Resample(srcFont, dstFont, 8, 8, 128), "resample 4x4 -> 8x8"
    TEST_CHECK BitmapFont_GetGlyphPixel(dstFont, 20, 0, 0), "upscale (0,0)"
    TEST_CHECK BitmapFont_GetGlyphPixel(dstFont, 20, 1, 1), "upscale (1,1)"
    TEST_CHECK_FALSE BitmapFont_GetGlyphPixel(dstFont, 20, 2, 0), "upscale leaves (2,0) clear"

    ' Downscale 8x8 -> 4x4 with threshold 128 recovers glyph 10 solid and glyph 20 single pixel
    TEST_REQUIRE BitmapFont_Resample(dstFont, dstFont, 4, 4, 128), "resample in-place 8x8 -> 4x4"
    TEST_CHECK BitmapFont_GetGlyphBitmap(dstFont, 10) = BitmapFont_GetGlyphBitmap(srcFont, 10), "downscale solid glyph"
    TEST_CHECK BitmapFont_GetGlyphPixel(dstFont, 20, 0, 0), "downscale recovers (0,0)"

    BitmapFont_Free srcFont
    BitmapFont_Free dstFont
    TEST_CASE_END
END SUB

''' @brief Verifies raw VGA ROM font loading and rejection of Unicode text lists and invalid buffers.
SUB Test_RawImportAndRejection ()
    TEST_CASE_BEGIN "Raw import and rejection"

    DIM fontA AS BitmapFont

    TEST_CHECK BitmapFont_LoadRaw(fontA, "../fonts/raw/A1.fnt"), "load A1.fnt"
    TEST_CHECK BitmapFont_GetWidth(fontA) = 8 _ANDALSO BitmapFont_GetHeight(fontA) = 16, "A1.fnt 8x16"
    TEST_CHECK fontA.meta.sourceFormat = BITMAPFONT_SRC_RAW, "sourceFormat = RAW"

    TEST_CHECK BitmapFont_LoadRaw(fontA, "../fonts/raw/SANSERIF.F16"), "load SANSERIF.F16"
    TEST_CHECK BitmapFont_GetWidth(fontA) = 8 _ANDALSO BitmapFont_GetHeight(fontA) = 16, "SANSERIF.F16 8x16"

    ' Plain-text *.256 Unicode table must be rejected cleanly
    TEST_CHECK_FALSE BitmapFont_LoadRaw(fontA, "../fonts/raw/Lat2.256"), "reject Lat2.256"
    TEST_CHECK fontA.lastError = BITMAPFONT_ERR_UNSUPPORTED_FMT, "Lat2.256 error code"

    TEST_CHECK_FALSE BitmapFont_LoadRaw(fontA, "../fonts/raw/does_not_exist.fnt"), "missing file fails"
    TEST_CHECK fontA.lastError = BITMAPFONT_ERR_FILE_NOT_FOUND, "missing file error code"

    TEST_CHECK_FALSE BitmapFont_LoadRawMemory(fontA, _STR_EMPTY), "reject empty buffer"
    TEST_CHECK fontA.lastError = BITMAPFONT_ERR_BAD_DIMENSIONS, "empty buffer error"

    TEST_CHECK_FALSE BitmapFont_LoadRawMemory(fontA, STRING$(300, _ASC_NUL)), "reject non-multiple of 256"
    TEST_CHECK fontA.lastError = BITMAPFONT_ERR_BAD_DIMENSIONS, "non-256 error"

    TEST_CHECK_FALSE BitmapFont_LoadRawMemory(fontA, STRING$(256 * 256, _ASC_NUL)), "reject height > 255"
    TEST_CHECK fontA.lastError = BITMAPFONT_ERR_HEIGHT_RANGE, "height > 255 error"

    BitmapFont_Free fontA
    TEST_CASE_END
END SUB

''' @brief Verifies PSF1 encoding constraints, byte-exact round-trip, and overwrite refusal.
SUB Test_PSF1EncodeAndSave ()
    TEST_CASE_BEGIN "PSF1 encode and save constraints"

    DIM fontA AS BitmapFont
    DIM fontB AS BitmapFont
    DIM buf AS STRING

    IF _FILEEXISTS(__TEST_TMP_PSF) THEN KILL __TEST_TMP_PSF

    ' Reject width <> 8
    TEST_REQUIRE BitmapFont_Create(fontA, 9, 16), "create 9x16"
    TEST_CHECK_FALSE BitmapFont_EncodePSF1(fontA, buf), "reject width 9"
    TEST_CHECK fontA.lastError = BITMAPFONT_ERR_WIDTH_NOT_8, "width error code"

    ' Reject height > 255
    TEST_REQUIRE BitmapFont_Create(fontA, 8, 256), "create 8x256"
    TEST_CHECK_FALSE BitmapFont_EncodePSF1(fontA, buf), "reject height 256"
    TEST_CHECK fontA.lastError = BITMAPFONT_ERR_HEIGHT_RANGE, "height error code"

    ' Valid 8x16 encode and save round-trip
    TEST_REQUIRE BitmapFont_LoadRaw(fontA, "../fonts/raw/A1.fnt"), "load A1.fnt"
    IF TEST_ABORTED THEN
        BitmapFont_Free fontA
        TEST_CASE_END
        EXIT SUB
    END IF
    TEST_REQUIRE BitmapFont_EncodePSF1(fontA, buf), "encode A1.fnt"
    TEST_CHECK LEN(buf) = 4 + 4096, "PSF1 len = 4100"
    TEST_CHECK ASC(buf, 1) = &H36 _ANDALSO ASC(buf, 2) = &H04, "PSF1 magic"
    TEST_CHECK ASC(buf, 3) = 0, "PSF1 mode 0"
    TEST_CHECK ASC(buf, 4) = 16, "PSF1 height 16"
    TEST_CHECK MID$(buf, 5) = fontA.glyphData, "PSF1 payload exact match"

    TEST_REQUIRE BitmapFont_SavePSF1(fontA, __TEST_TMP_PSF, _FALSE), "save new PSF1"
    TEST_CHECK_FALSE BitmapFont_SavePSF1(fontA, __TEST_TMP_PSF, _FALSE), "refuse overwrite"
    TEST_CHECK fontA.lastError = BITMAPFONT_ERR_FILE_EXISTS, "overwrite error code"
    TEST_CHECK BitmapFont_SavePSF1(fontA, __TEST_TMP_PSF, _TRUE), "allow explicit overwrite"

    DIM diskBytes AS STRING: diskBytes = _READFILE$(__TEST_TMP_PSF)
    TEST_CHECK diskBytes = buf, "saved file matches encoded buffer"

    TEST_REQUIRE BitmapFont_LoadRawMemory(fontB, MID$(diskBytes, 5)), "reload payload"
    TEST_CHECK fontB.glyphData = fontA.glyphData, "round-trip payload identical"

    IF _FILEEXISTS(__TEST_TMP_PSF) THEN KILL __TEST_TMP_PSF
    BitmapFont_Free fontA
    BitmapFont_Free fontB
    TEST_CASE_END
END SUB

''' @brief Verifies built-in CP437 glyph copy populates non-empty pixels for 'A'.
SUB Test_BuiltinGlyph ()
    TEST_CASE_BEGIN "SetGlyphBuiltin"

    DIM fontA AS BitmapFont
    TEST_REQUIRE BitmapFont_Create(fontA, 8, 16), "create 8x16"

    BitmapFont_SetGlyphBuiltin fontA, ASC("A")
    TEST_CHECK fontA.lastError = BITMAPFONT_OK, "builtin glyph OK"

    DIM setCount AS LONG
    DIM AS LONG x, y
    FOR y = 0 TO 15
        FOR x = 0 TO 7
            IF BitmapFont_GetGlyphPixel(fontA, ASC("A"), x, y) THEN setCount = setCount + 1
        NEXT x
    NEXT y
    TEST_CHECK setCount > 0, "glyph 'A' has lit pixels"

    BitmapFont_Free fontA
    TEST_CASE_END
END SUB

''' @brief Verifies lazy software atlas allocation, layout/color updates, and single-cell dirty updates.
SUB Test_SoftwareAtlasAndDirtyUpdate ()
    TEST_CASE_BEGIN "Software atlas and single-cell dirty update"

    DIM fontA AS BitmapFont
    TEST_REQUIRE BitmapFont_Create(fontA, 8, 16), "create 8x16"
    TEST_CHECK fontA.swAtlas = 0, "atlas is lazy (not allocated on Create)"

    DIM atlasH AS LONG: atlasH = BitmapFont_GetSoftwareAtlas(fontA)
    TEST_REQUIRE atlasH < _INVALID_IMAGE, "atlas allocated"
    TEST_CHECK _WIDTH(atlasH) = 128 _ANDALSO _HEIGHT(atlasH) = 256, "default 16x16 layout = 128x256"
    TEST_CHECK_FALSE fontA.swDirty, "swDirty cleared after build"

    ' Modify a single pixel in glyph 65 ('A', col=1, row=4 -> x=8, y=64)
    BitmapFont_SetGlyphPixel fontA, 65, 2, 3, _TRUE
    TEST_CHECK fontA.swAtlas = atlasH, "atlas handle reused on edit"
    TEST_CHECK_FALSE fontA.swDirty, "single-cell update does not mark full rebuild"

    DIM memImg AS _MEM: memImg = _MEMIMAGE(atlasH)
    DIM pxCol AS _UNSIGNED LONG
    _MEMGET memImg, memImg.OFFSET + (CLNG(64 + 3) * 128 + (8 + 2)) * 4, pxCol
    TEST_CHECK pxCol = &HFFFFFFFF~&, "atlas pixel updated immediately"
    _MEMGET memImg, memImg.OFFSET + (CLNG(64 + 3) * 128 + (8 + 1)) * 4, pxCol
    TEST_CHECK pxCol = &H00000000~&, "neighbor pixel stays transparent"
    _MEMFREE memImg

    ' Change colors -> full dirty mark until EnsureSoftwareAtlas
    BitmapFont_SetAtlasColors fontA, &HFF00FF00~&, &HFF000000~&
    TEST_CHECK fontA.swDirty, "SetAtlasColors marks dirty"
    TEST_REQUIRE BitmapFont_EnsureSoftwareAtlas(fontA), "rebuild after color change"
    memImg = _MEMIMAGE(fontA.swAtlas)
    _MEMGET memImg, memImg.OFFSET + (CLNG(64 + 3) * 128 + (8 + 2)) * 4, pxCol
    TEST_CHECK pxCol = &HFF00FF00~&, "rebuilt fg color green"
    _MEMGET memImg, memImg.OFFSET + (CLNG(64 + 3) * 128 + (8 + 1)) * 4, pxCol
    TEST_CHECK pxCol = &HFF000000~&, "rebuilt bg color opaque black"
    _MEMFREE memImg

    ' Change layout to 32x8 -> 256x128
    BitmapFont_SetAtlasLayout fontA, 32
    atlasH = BitmapFont_GetSoftwareAtlas(fontA)
    TEST_CHECK _WIDTH(atlasH) = 256 _ANDALSO _HEIGHT(atlasH) = 128, "32x8 layout = 256x128"

    BitmapFont_ReleaseSoftwareAtlas fontA
    TEST_CHECK fontA.swAtlas = 0, "atlas released"
    TEST_CHECK fontA.isValid, "glyph data still valid after atlas release"

    BitmapFont_Free fontA
    TEST_CASE_END
END SUB

''' @brief Verifies 1:1, 2x, targetH, and fractional 1.5x rendering with no inter-glyph seams.
SUB Test_RenderAndScaling ()
    TEST_CASE_BEGIN "Rendering and scaling"

    DIM fontA AS BitmapFont
    TEST_REQUIRE BitmapFont_Create(fontA, 4, 8), "create 4x8"
    BitmapFont_FillGlyph fontA, 65
    BitmapFont_FillGlyph fontA, 66

    DIM canvas AS LONG: canvas = _NEWIMAGE(128, 64, 32)
    TEST_REQUIRE canvas < _INVALID_IMAGE, "create canvas"
    IF TEST_ABORTED THEN
        BitmapFont_Free fontA
        TEST_CASE_END
        EXIT SUB
    END IF

    DIM bgBlack AS _UNSIGNED LONG: bgBlack = &HFF000000~&
    DIM memImg AS _MEM: memImg = _MEMIMAGE(canvas)
    _MEMFILL memImg, memImg.OFFSET, memImg.SIZE, bgBlack
    _MEMFREE memImg

    ' 1:1 draw tinted red
    BitmapFont_DrawGlyph fontA, 65, 2, 2, canvas, &HFFFF0000~&, &H00000000~&
    memImg = _MEMIMAGE(canvas)
    DIM pxCol AS _UNSIGNED LONG
    _MEMGET memImg, memImg.OFFSET + (2 * 128 + 2) * 4, pxCol
    TEST_CHECK pxCol = &HFFFF0000~&, "1:1 glyph pixel red"
    _MEMGET memImg, memImg.OFFSET + (2 * 128 + 6) * 4, pxCol
    TEST_CHECK pxCol = &HFF000000~&, "1:1 glyph stops at width 4"

    ' 2x string "AB" -> spans x=10..25 (16 px wide)
    _MEMFILL memImg, memImg.OFFSET, memImg.SIZE, bgBlack
    _MEMFREE memImg
    BitmapFont_DrawStringScaled fontA, "AB", 10, 4, 2!, 0, canvas, &HFF00FF00~&, &HFF000000~&, _FALSE
    memImg = _MEMIMAGE(canvas)
    _MEMGET memImg, memImg.OFFSET + (4 * 128 + 10) * 4, pxCol
    TEST_CHECK pxCol = &HFF00FF00~&, "2x string start"
    _MEMGET memImg, memImg.OFFSET + (4 * 128 + 25) * 4, pxCol
    TEST_CHECK pxCol = &HFF00FF00~&, "2x string end"
    _MEMGET memImg, memImg.OFFSET + (4 * 128 + 26) * 4, pxCol
    TEST_CHECK pxCol = &HFF000000~&, "2x string ends cleanly"

    ' Fractional 1.5x string "ABAB" -> 4 * 6 = 24 px with zero gaps
    _MEMFILL memImg, memImg.OFFSET, memImg.SIZE, bgBlack
    _MEMFREE memImg
    BitmapFont_DrawStringScaled fontA, "ABAB", 0, 0, 1.5!, 0, canvas, &HFFFFFFFF~&, &HFF000000~&, _FALSE
    memImg = _MEMIMAGE(canvas)
    DIM AS LONG x, gapCount
    FOR x = 0 TO 23
        _MEMGET memImg, memImg.OFFSET + (2 * 128 + x) * 4, pxCol
        IF pxCol <> &HFFFFFFFF~& THEN gapCount = gapCount + 1
    NEXT x
    TEST_CHECK gapCount = 0, "1.5x solid string has zero gaps"

    ' targetH = 24 -> 4x8 scales to 12x24
    _MEMFILL memImg, memImg.OFFSET, memImg.SIZE, bgBlack
    _MEMFREE memImg
    BitmapFont_DrawStringAtHeight fontA, "A", 5, 5, 24, 0, canvas, &HFF0000FF~&, &HFF000000~&, _FALSE
    memImg = _MEMIMAGE(canvas)
    _MEMGET memImg, memImg.OFFSET + (28 * 128 + 16) * 4, pxCol
    TEST_CHECK pxCol = &HFF0000FF~&, "targetH=24 bottom-right corner"
    _MEMGET memImg, memImg.OFFSET + (29 * 128 + 16) * 4, pxCol
    TEST_CHECK pxCol = &HFF000000~&, "targetH=24 ends at y=28"
    _MEMFREE memImg

    _FREEIMAGE canvas
    BitmapFont_Free fontA
    TEST_CASE_END
END SUB

''' @brief Verifies _LOADFONT probing and import across PSF1, PSF2, TTF, BDF, and PCF assets.
SUB Test_LoadFontAndProbing ()
    TEST_CASE_BEGIN "_LOADFONT probing and imports"

    DIM fontA AS BitmapFont
    DIM lfOpts AS BitmapFont_LoadFontOptions
    DIM AS LONG minS, maxS
    DIM AS _INTEGER64 t0, elapsedMs

    lfOpts.threshold = 128
    lfOpts.clipToAscender = _FALSE

    ' PSF1 8x6, 8x7, 8x16
    TEST_CHECK BitmapFont_ProbeFontSizes("../fonts/8x6/CM-4X6.F06.psf", 0, minS, maxS), "probe 8x6"
    TEST_CHECK minS = 6 _ANDALSO maxS = 6, "8x6 probed size = 6"
    TEST_CHECK BitmapFont_ImportLoadFont(fontA, "../fonts/8x6/CM-4X6.F06.psf", lfOpts), "import 8x6"
    TEST_CHECK BitmapFont_GetHeight(fontA) = 6, "8x6 height = 6"

    TEST_CHECK BitmapFont_ProbeFontSizes("../fonts/8x7/CM-7X7.F07.psf", 0, minS, maxS), "probe 8x7"
    TEST_CHECK minS = 7 _ANDALSO maxS = 7, "8x7 probed size = 7"

    TEST_CHECK BitmapFont_ImportLoadFont(fontA, "../fonts/8x16/16.F16.psf", lfOpts), "import 8x16"
    TEST_CHECK BitmapFont_GetWidth(fontA) = 8 _ANDALSO BitmapFont_GetHeight(fontA) = 16, "8x16 dims"
    TEST_CHECK fontA.meta.sourceFormat = BITMAPFONT_SRC_LOADFONT, "sourceFormat = LOADFONT"

    ' PSF2
    TEST_CHECK BitmapFont_ProbeFontSizes("../fonts/unsorted/lat1-12.psf", 0, minS, maxS), "probe PSF2 lat1-12"
    TEST_CHECK minS = 12 _ANDALSO maxS = 12, "PSF2 probed size = 12"
    TEST_CHECK BitmapFont_ImportLoadFont(fontA, "../fonts/unsorted/lat1-12.psf", lfOpts), "import PSF2 lat1-12"

    ' Scalable TTF skips probing
    t0 = Time_GetMilliseconds
    TEST_CHECK BitmapFont_ProbeFontSizes("../fonts/freetype_supported/Nouveau_IBM.ttf", 0, minS, maxS), "probe TTF"
    TEST_CHECK minS = BITMAPFONT_SCALABLE_SIZE_MIN _ANDALSO maxS = BITMAPFONT_SCALABLE_SIZE_MAX, "TTF returns scalable range"
    lfOpts.requestedHeight = 16
    TEST_CHECK BitmapFont_ImportLoadFont(fontA, "../fonts/freetype_supported/Nouveau_IBM.ttf", lfOpts), "import TTF at 16"

    ' BDF & PCF (benchmark probe latency)
    lfOpts.requestedHeight = 0
    t0 = Time_GetMilliseconds
    TEST_CHECK BitmapFont_ProbeFontSizes("../fonts/freetype_supported/spleen-8x16.bdf", 0, minS, maxS), "probe spleen-8x16.bdf"
    elapsedMs = Time_GetMilliseconds - t0
    TEST_CHECK minS = 16 _ANDALSO maxS = 16, "spleen-8x16.bdf size = 16 (" + _TOSTR$(elapsedMs) + " ms)"
    TEST_CHECK BitmapFont_ImportLoadFont(fontA, "../fonts/freetype_supported/spleen-8x16.bdf", lfOpts), "import spleen-8x16.bdf"

    TEST_CHECK BitmapFont_ProbeFontSizes("../fonts/freetype_supported/unscii-16.pcf", 0, minS, maxS), "probe unscii-16.pcf"
    TEST_CHECK BitmapFont_ImportLoadFont(fontA, "../fonts/freetype_supported/unscii-16.pcf", lfOpts), "import unscii-16.pcf"

    ' Benchmark 10.7 MB BDF probe latency
    t0 = Time_GetMilliseconds
    DIM unifontOk AS _BYTE: unifontOk = BitmapFont_ProbeFontSizes("../fonts/freetype_supported/unifont-15.1.05.bdf", 0, minS, maxS)
    elapsedMs = Time_GetMilliseconds - t0
    PRINT "    [INFO] unifont-15.1.05.bdf probe: ok="; unifontOk; " min="; minS; " max="; maxS; " ms="; elapsedMs
    TEST_CHECK unifontOk, "probe unifont-15.1.05.bdf"

    BitmapFont_Free fontA
    TEST_CASE_END
END SUB

''' @brief Verifies smart atlas auto-detection (32x8, border bg, alpha) on tricky real-world atlas images.
SUB Test_AtlasImports ()
    TEST_CASE_BEGIN "Bitmap atlas imports"

    DIM fontA AS BitmapFont
    DIM opts AS BitmapFont_AtlasOptions
    opts.bgMode = BITMAPFONT_BG_AUTO
    opts.threshold = 128

    ' Magenta bg
    TEST_REQUIRE BitmapFont_ImportAtlas(fontA, "../fonts/atlas/08x16_B816_unknown.png", opts), "08x16 magenta"
    TEST_CHECK BitmapFont_GetWidth(fontA) = 8 _ANDALSO BitmapFont_GetHeight(fontA) = 16, "08x16 dims"
    TEST_CHECK fontA.meta.detectedBgColor = &HFFFF00FF~&, "detected magenta bg"

    ' Filled white corner, magenta bg elsewhere
    TEST_REQUIRE BitmapFont_ImportAtlas(fontA, "../fonts/atlas/25x57_HVDosBox_Procon.png", opts), "25x57 filled corner"
    TEST_CHECK BitmapFont_GetWidth(fontA) = 25 _ANDALSO BitmapFont_GetHeight(fontA) = 57, "25x57 dims"
    TEST_CHECK fontA.meta.detectedBgColor = &HFFFF00FF~&, "25x57 detected magenta bg (not corner white)"

    ' Filled orange corner on black bg
    TEST_REQUIRE BitmapFont_ImportAtlas(fontA, "../fonts/atlas/it2.png", opts), "it2.png orange corner"
    TEST_CHECK fontA.meta.detectedBgColor = &HFF000000~&, "it2.png detected black bg"
    TEST_CHECK __Test_CountGlyphPixels(fontA, 0) > 0, "it2.png glyph 0 extracted"

    ' Dark gray (4,4,4) bg
    TEST_REQUIRE BitmapFont_ImportAtlas(fontA, "../fonts/atlas/Font8x8.bmp", opts), "Font8x8.bmp"
    TEST_CHECK BitmapFont_GetWidth(fontA) = 8 _ANDALSO BitmapFont_GetHeight(fontA) = 8, "Font8x8 dims"
    TEST_CHECK __Test_CountGlyphPixels(fontA, ASC("A")) > 0, "Font8x8 glyph A non-empty"

    ' 32-bpp ARGB
    TEST_REQUIRE BitmapFont_ImportAtlas(fontA, "../fonts/atlas/sm_16x16.png", opts), "sm_16x16.png"
    TEST_CHECK BitmapFont_GetWidth(fontA) = 16 _ANDALSO BitmapFont_GetHeight(fontA) = 16, "sm_16x16 dims"

    ' 32x8 layout 9x14
    TEST_REQUIRE BitmapFont_ImportAtlas(fontA, "../fonts/atlas/mdacp437.png", opts), "mdacp437.png"
    TEST_CHECK fontA.meta.detectedCols = 32 _ANDALSO fontA.meta.detectedRows = 8, "mdacp437 32x8"
    TEST_CHECK BitmapFont_GetWidth(fontA) = 9 _ANDALSO BitmapFont_GetHeight(fontA) = 14, "mdacp437 9x14"

    ' Ambiguous 256xH fntcol16 must prefer 32x8 (width 8)
    TEST_REQUIRE BitmapFont_ImportAtlas(fontA, "../fonts/atlas/fntcol16/cp437-19.bmp", opts), "cp437-19.bmp"
    TEST_CHECK fontA.meta.detectedCols = 32 _ANDALSO fontA.meta.detectedRows = 8, "cp437-19 prefers 32x8"
    TEST_CHECK BitmapFont_GetWidth(fontA) = 8, "cp437-19 width = 8"

    BitmapFont_Free fontA
    TEST_CASE_END
END SUB

''' @brief Verifies auto-dispatch Load and lossless SaveAtlasImage round-trips for PNG/BMP/GIF/QOI/TGA/WEBP plus rejections.
SUB Test_AutoLoadAndLosslessExport ()
    TEST_CASE_BEGIN "Auto-load and lossless atlas export"

    DIM fontA AS BitmapFont
    DIM fontB AS BitmapFont
    DIM opts AS BitmapFont_AtlasOptions
    opts.gridCols = 16
    opts.gridRows = 16
    opts.bgMode = BITMAPFONT_BG_CUSTOM
    opts.bgColor = &HFF000000~&
    opts.threshold = 128

    ' Auto-dispatch
    TEST_CHECK BitmapFont_Load(fontA, "../fonts/raw/A1.fnt", 0), "auto-load raw .fnt"
    TEST_CHECK fontA.meta.sourceFormat = BITMAPFONT_SRC_RAW, "auto-load raw format"
    TEST_CHECK BitmapFont_Load(fontA, "../fonts/atlas/Font8x8.bmp", 0), "auto-load atlas .bmp"
    TEST_CHECK fontA.meta.sourceFormat = BITMAPFONT_SRC_ATLAS, "auto-load atlas format"
    TEST_CHECK BitmapFont_Load(fontA, "../fonts/8x16/16.F16.psf", 0), "auto-load psf"
    TEST_CHECK fontA.meta.sourceFormat = BITMAPFONT_SRC_LOADFONT, "auto-load psf format"

    ' Unknown extension routes straight to raw VGA ROM loader
    DIM rawBuf AS STRING: rawBuf = _READFILE$("../fonts/raw/A1.fnt")
    _WRITEFILE "_tmp_unknown_rom.xyz", rawBuf
    TEST_CHECK BitmapFont_Load(fontA, "_tmp_unknown_rom.xyz", 0), "unknown extension loads as raw"
    TEST_CHECK fontA.meta.sourceFormat = BITMAPFONT_SRC_RAW, "unknown ext source is RAW"
    IF _FILEEXISTS("_tmp_unknown_rom.xyz") THEN KILL "_tmp_unknown_rom.xyz"

    _WRITEFILE "_tmp_bad_rom.xyz", "not a valid rom font"
    TEST_CHECK_FALSE BitmapFont_Load(fontA, "_tmp_bad_rom.xyz", 0), "invalid unknown extension rejected"
    IF _FILEEXISTS("_tmp_bad_rom.xyz") THEN KILL "_tmp_bad_rom.xyz"

    TEST_REQUIRE BitmapFont_LoadRaw(fontA, "../fonts/raw/A1.fnt"), "load A1.fnt for export"

    ' Reject lossy / mismatch extensions
    TEST_CHECK_FALSE BitmapFont_SaveAtlasImage(fontA, "_tmp_out.jpg", "PNG", 16, &HFFFFFFFF~&, &HFF000000~&, 1, _TRUE), "reject .jpg extension"
    TEST_CHECK fontA.lastError = BITMAPFONT_ERR_LOSSY_FORMAT, ".jpg error code"
    TEST_CHECK_FALSE BitmapFont_SaveAtlasImage(fontA, "_tmp_out.png", "JPG", 16, &HFFFFFFFF~&, &HFF000000~&, 1, _TRUE), "reject JPG format"
    TEST_CHECK_FALSE BitmapFont_SaveAtlasImage(fontA, "_tmp_out.bmp", "PNG", 16, &HFFFFFFFF~&, &HFF000000~&, 1, _TRUE), "reject extension mismatch"
    TEST_CHECK fontA.lastError = BITMAPFONT_ERR_EXT_MISMATCH, "mismatch error code"
    TEST_CHECK_FALSE BitmapFont_SaveAtlasImage(fontA, "_tmp_out.png", "PNG", 10, &HFFFFFFFF~&, &HFF000000~&, 1, _TRUE), "reject non-divisor cols"

    ' Round-trip all 6 lossless formats
    DIM fmts(1 TO 6) AS STRING
    fmts(1) = "PNG"
    fmts(2) = "BMP"
    fmts(3) = "GIF"
    fmts(4) = "QOI"
    fmts(5) = "TGA"
    fmts(6) = "WEBP"

    DIM i AS LONG
    DIM outPath AS STRING
    FOR i = 1 TO 6
        outPath = "_tmp_export." + LCASE$(fmts(i))
        IF _FILEEXISTS(outPath) THEN KILL outPath

        TEST_CHECK BitmapFont_SaveAtlasImage(fontA, outPath, fmts(i), 16, &HFFFFFFFF~&, &HFF000000~&, 1, _FALSE), "export " + fmts(i)
        IF fmts(i) = "PNG" THEN
            TEST_CHECK_FALSE BitmapFont_SaveAtlasImage(fontA, outPath, fmts(i), 16, &HFFFFFFFF~&, &HFF000000~&, 1, _FALSE), "refuse overwrite PNG"
        END IF

        TEST_CHECK BitmapFont_ImportAtlas(fontB, outPath, opts), "re-import " + fmts(i)
        TEST_CHECK fontB.glyphData = fontA.glyphData, "lossless round-trip " + fmts(i)

        IF _FILEEXISTS(outPath) THEN KILL outPath
    NEXT i

    BitmapFont_Free fontA
    BitmapFont_Free fontB
    TEST_CASE_END
END SUB

''' @brief Verifies BDF 2.1 encoding, CP437-to-Unicode round-trip via _LOADFONT, non-8-wide support, and overwrite refusal.
SUB Test_BDFEncodeAndSave ()
    TEST_CASE_BEGIN "BDF 2.1 encode, save, and CP437 round-trip"

    DIM fontA AS BitmapFont
    DIM fontB AS BitmapFont
    DIM buf AS STRING
    DIM tmpBDF AS STRING: tmpBDF = "_tmp_test_out.bdf"
    IF _FILEEXISTS(tmpBDF) THEN KILL tmpBDF

    TEST_REQUIRE BitmapFont_LoadRaw(fontA, "../fonts/raw/A1.fnt"), "load A1.fnt"
    IF TEST_ABORTED THEN
        BitmapFont_Free fontA
        TEST_CASE_END
        EXIT SUB
    END IF

    TEST_REQUIRE BitmapFont_EncodeBDF(fontA, "Test Font-A1", buf), "encode BDF"
    TEST_CHECK LEFT$(buf, 13) = "STARTFONT 2.1", "BDF header version"
    TEST_CHECK INSTR(buf, "FONT -VGAFontEditor-Test_Font_A1-") > 0, "sanitized XLFD name"
    TEST_CHECK INSTR(buf, "FONTBOUNDINGBOX 8 16 0 -4") > 0, "FONTBOUNDINGBOX 8 16"
    TEST_CHECK INSTR(buf, "CHARS 256") > 0, "CHARS 256"
    TEST_CHECK INSTR(buf, "ENCODING " + _TOSTR$(_MAPUNICODE(128))) > 0, "CP437 slot 128 mapped to Unicode"
    TEST_CHECK INSTR(buf, "ENCODING " + _TOSTR$(_MAPUNICODE(219))) > 0, "CP437 slot 219 mapped to Unicode"
    TEST_CHECK INSTR(buf, "ENDFONT") > 0, "ENDFONT trailer"

    TEST_REQUIRE BitmapFont_SaveBDF(fontA, tmpBDF, "", _FALSE), "save new BDF"
    TEST_CHECK_FALSE BitmapFont_SaveBDF(fontA, tmpBDF, "", _FALSE), "refuse overwrite BDF"
    TEST_CHECK fontA.lastError = BITMAPFONT_ERR_FILE_EXISTS, "BDF overwrite error code"
    TEST_CHECK BitmapFont_SaveBDF(fontA, tmpBDF, "A1Font", _TRUE), "allow explicit BDF overwrite"

    ' Round-trip through QB64-PE _LOADFONT and verify ASCII + extended CP437 glyphs match
    DIM lfOpts AS BitmapFont_LoadFontOptions
    lfOpts.requestedHeight = 16
    lfOpts.threshold = 128
    TEST_REQUIRE BitmapFont_ImportLoadFont(fontB, tmpBDF, lfOpts), "reload BDF via _LOADFONT"
    TEST_CHECK fontB.glyphW = 8 _ANDALSO fontB.glyphH = 16, "reloaded BDF dims 8x16"
    TEST_CHECK BitmapFont_GetGlyphBitmap(fontB, 65) = BitmapFont_GetGlyphBitmap(fontA, 65), "BDF round-trip glyph A exact"
    TEST_CHECK BitmapFont_GetGlyphBitmap(fontB, 128) = BitmapFont_GetGlyphBitmap(fontA, 128), "BDF round-trip glyph 128 exact"
    TEST_CHECK BitmapFont_GetGlyphBitmap(fontB, 219) = BitmapFont_GetGlyphBitmap(fontA, 219), "BDF round-trip glyph 219 exact"
    TEST_CHECK BitmapFont_GetGlyphBitmap(fontB, 1) = BitmapFont_GetGlyphBitmap(fontA, 1), "BDF round-trip glyph 1 exact"

    ' Non-8-wide font (12x20) encodes with 4-hex-digit (2-byte) rows cleanly
    TEST_REQUIRE BitmapFont_Create(fontA, 12, 20), "create 12x20"
    BitmapFont_SetGlyphPixel fontA, 65, 0, 0, _TRUE
    BitmapFont_SetGlyphPixel fontA, 65, 11, 19, _TRUE
    TEST_REQUIRE BitmapFont_EncodeBDF(fontA, "Wide12x20", buf), "encode 12x20 BDF"
    TEST_CHECK INSTR(buf, "FONTBOUNDINGBOX 12 20 0 -5") > 0, "12x20 FONTBOUNDINGBOX"
    TEST_CHECK INSTR(buf, "8000") > 0 _ANDALSO INSTR(buf, "0010") > 0, "12x20 MSB-first 2-byte hex rows"

    IF _FILEEXISTS(tmpBDF) THEN KILL tmpBDF
    BitmapFont_Free fontA
    BitmapFont_Free fontB
    TEST_CASE_END
END SUB

''' @brief Verifies BitmapFont_GetScalerName and _LOADIMAGE load-time pixel scalers on atlases.
SUB Test_AtlasScalers ()
    TEST_CASE_BEGIN "Built-in _LOADIMAGE atlas scalers"

    TEST_CHECK LEN(BitmapFont_GetScalerName(BITMAPFONT_SCALER_NONE)) = 0, "NONE scaler name empty"
    TEST_CHECK BitmapFont_GetScalerName(BITMAPFONT_SCALER_SXBR2) = "SXBR2", "SXBR2 name"
    TEST_CHECK BitmapFont_GetScalerName(BITMAPFONT_SCALER_SXBR3) = "SXBR3", "SXBR3 name"
    TEST_CHECK BitmapFont_GetScalerName(BITMAPFONT_SCALER_SXBR4) = "SXBR4", "SXBR4 name"
    TEST_CHECK BitmapFont_GetScalerName(BITMAPFONT_SCALER_MMPX2) = "MMPX2", "MMPX2 name"
    TEST_CHECK BitmapFont_GetScalerName(BITMAPFONT_SCALER_HQ2XA) = "HQ2XA", "HQ2XA name"
    TEST_CHECK BitmapFont_GetScalerName(BITMAPFONT_SCALER_HQ2XB) = "HQ2XB", "HQ2XB name"
    TEST_CHECK BitmapFont_GetScalerName(BITMAPFONT_SCALER_HQ3XA) = "HQ3XA", "HQ3XA name"
    TEST_CHECK BitmapFont_GetScalerName(BITMAPFONT_SCALER_HQ3XB) = "HQ3XB", "HQ3XB name"

    TEST_CHECK BitmapFont_GetScalerFactor(BITMAPFONT_SCALER_NONE) = 1, "NONE factor 1"
    TEST_CHECK BitmapFont_GetScalerFactor(BITMAPFONT_SCALER_SXBR2) = 2, "SXBR2 factor 2"
    TEST_CHECK BitmapFont_GetScalerFactor(BITMAPFONT_SCALER_SXBR3) = 3, "SXBR3 factor 3"
    TEST_CHECK BitmapFont_GetScalerFactor(BITMAPFONT_SCALER_SXBR4) = 4, "SXBR4 factor 4"
    TEST_CHECK BitmapFont_GetScalerFactor(BITMAPFONT_SCALER_MMPX2) = 2, "MMPX2 factor 2"
    TEST_CHECK BitmapFont_GetScalerFactor(BITMAPFONT_SCALER_HQ3XB) = 3, "HQ3XB factor 3"

    DIM fontA AS BitmapFont
    DIM opts AS BitmapFont_AtlasOptions
    opts.bgMode = BITMAPFONT_BG_AUTO
    opts.threshold = 128

    opts.scaler = BITMAPFONT_SCALER_SXBR2
    TEST_REQUIRE BitmapFont_ImportAtlas(fontA, "../fonts/atlas/Font8x8.bmp", opts), "Font8x8 SXBR2"
    TEST_CHECK fontA.glyphW = 16 _ANDALSO fontA.glyphH = 16, "SXBR2 doubled 8x8 -> 16x16"
    TEST_CHECK fontA.meta.detectedBgColor = &HFF040404~&, "SXBR2 preserves opaque border bg instead of alpha"

    opts.scaler = BITMAPFONT_SCALER_SXBR4
    TEST_REQUIRE BitmapFont_ImportAtlas(fontA, "../fonts/atlas/Font8x8.bmp", opts), "Font8x8 SXBR4"
    TEST_CHECK fontA.glyphW = 32 _ANDALSO fontA.glyphH = 32, "SXBR4 quadrupled 8x8 -> 32x32"
    TEST_CHECK fontA.meta.detectedBgColor = &HFF040404~&, "SXBR4 preserves opaque border bg instead of alpha"

    opts.scaler = BITMAPFONT_SCALER_HQ3XA
    TEST_REQUIRE BitmapFont_ImportAtlas(fontA, "../fonts/atlas/Font8x8.bmp", opts), "Font8x8 HQ3XA"
    TEST_CHECK fontA.glyphW = 24 _ANDALSO fontA.glyphH = 24, "HQ3XA tripled 8x8 -> 24x24"

    ' 09x08_readabl_unknown.png (144x128) must stay 16x16 even after 2x scaling to 288x256
    opts.scaler = BITMAPFONT_SCALER_MMPX2
    TEST_REQUIRE BitmapFont_ImportAtlas(fontA, "../fonts/atlas/09x08_readabl_unknown.png", opts), "09x08 MMPX2"
    TEST_CHECK fontA.meta.detectedCols = 16 _ANDALSO fontA.meta.detectedRows = 16, "MMPX2 keeps 16x16 grid"
    TEST_CHECK fontA.glyphW = 18 _ANDALSO fontA.glyphH = 16, "MMPX2 doubled 9x8 -> 18x16"

    opts.scaler = BITMAPFONT_SCALER_SXBR2
    TEST_REQUIRE BitmapFont_ImportAtlas(fontA, "../fonts/atlas/09x08_readabl_unknown.png", opts), "09x08 SXBR2"
    TEST_CHECK fontA.meta.detectedCols = 16 _ANDALSO fontA.meta.detectedRows = 16, "SXBR2 keeps 16x16 grid"
    TEST_CHECK fontA.meta.detectedBgColor = &HFFFF00FF~&, "SXBR2 preserves magenta border bg"

    BitmapFont_Free fontA
    TEST_CASE_END
END SUB

''' @brief Verifies non-invasive PSF1/PSF2 header detection for lossless direct Save eligibility.
SUB Test_PSFHeaderInspection ()
    TEST_CASE_BEGIN "PSF1/PSF2 lossless Save header inspection"

    DIM isMode0 AS _BYTE
    DIM h AS LONG
    DIM tmpPath AS STRING: tmpPath = "_tmp_psf_hdr.psf"
    IF _FILEEXISTS(tmpPath) THEN KILL tmpPath

    ' Plain PSF1 mode 0 (256 glyphs, no Unicode table)
    _WRITEFILE tmpPath, CHR$(&H36) + CHR$(&H04) + CHR$(0) + CHR$(16) + STRING$(256 * 16, 0)
    TEST_CHECK __BitmapFont_InspectPSFHeader(tmpPath, isMode0, h), "PSF1 mode 0 recognized"
    TEST_CHECK isMode0, "PSF1 mode 0 eligible for direct Save"
    TEST_CHECK h = 16, "PSF1 height 16"

    ' PSF1 MODE512
    _WRITEFILE tmpPath, CHR$(&H36) + CHR$(&H04) + CHR$(1) + CHR$(16) + STRING$(512 * 16, 0)
    TEST_CHECK __BitmapFont_InspectPSFHeader(tmpPath, isMode0, h), "PSF1 mode 512 recognized"
    TEST_CHECK_FALSE isMode0, "PSF1 mode 512 rejected for direct Save"

    ' PSF1 MODEHASTAB
    _WRITEFILE tmpPath, CHR$(&H36) + CHR$(&H04) + CHR$(2) + CHR$(16) + STRING$(256 * 16, 0)
    TEST_CHECK __BitmapFont_InspectPSFHeader(tmpPath, isMode0, h), "PSF1 unicode table recognized"
    TEST_CHECK_FALSE isMode0, "PSF1 unicode table rejected for direct Save"

    ' PSF2 header
    DIM psf2Hdr AS STRING
    psf2Hdr = CHR$(&H72) + CHR$(&HB5) + CHR$(&H4A) + CHR$(&H86) + MKL$(0) + MKL$(32) + MKL$(0) + MKL$(256) + MKL$(16) + MKL$(16) + MKL$(8)
    _WRITEFILE tmpPath, psf2Hdr + STRING$(256 * 16, 0)
    TEST_CHECK __BitmapFont_InspectPSFHeader(tmpPath, isMode0, h), "PSF2 header recognized"
    TEST_CHECK_FALSE isMode0, "PSF2 rejected for direct PSF1 Save"
    TEST_CHECK h = 16, "PSF2 height 16"

    IF _FILEEXISTS(tmpPath) THEN KILL tmpPath
    TEST_CASE_END
END SUB

''' @brief Exercises 200 Load / EnsureSoftwareAtlas / Clone / Free cycles to detect handle leaks or corruption.
SUB Test_StressLoadCloneFree ()
    TEST_CASE_BEGIN "200-cycle Load / Atlas / Clone / Free"

    DIM fontA AS BitmapFont
    DIM fontB AS BitmapFont
    DIM i AS LONG
    DIM ok AS _BYTE: ok = _TRUE

    FOR i = 1 TO 200
        IF NOT BitmapFont_LoadRaw(fontA, "../fonts/raw/A1.fnt") THEN ok = _FALSE: EXIT FOR
        IF BitmapFont_GetSoftwareAtlas(fontA) >= _INVALID_IMAGE THEN ok = _FALSE: EXIT FOR
        BitmapFont_Clone fontA, fontB
        IF BitmapFont_GetSoftwareAtlas(fontB) >= _INVALID_IMAGE THEN ok = _FALSE: EXIT FOR
        BitmapFont_Free fontA
        BitmapFont_Free fontB
    NEXT i

    TEST_CHECK ok, "200 cycles completed cleanly"
    TEST_CASE_END
END SUB

''' @brief Counts set pixels in a single glyph for test assertions.
''' @param fontData Font instance.
''' @param glyphIdx Glyph index (0 to 255).
''' @return Number of lit pixels in the glyph.
FUNCTION __Test_CountGlyphPixels (fontData AS BitmapFont, glyphIdx AS LONG) AS LONG
    DIM AS LONG x, y, count
    FOR y = 0 TO fontData.glyphH - 1
        FOR x = 0 TO fontData.glyphW - 1
            IF BitmapFont_GetGlyphPixel(fontData, glyphIdx, x, y) THEN count = count + 1
        NEXT x
    NEXT y
    __Test_CountGlyphPixels = count
END FUNCTION

'$INCLUDE:'../source/BitmapFont.bm'
'$INCLUDE:'../source/Time.bm'
