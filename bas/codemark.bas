'===============================================================================
' codemark ('$IMPORT:'codemark')
'===============================================================================
' QR codes and barcodes as plain BASIC statements:
'
'   '$IMPORT:'codemark'
'   QrSavePng "hello.png", "https://example.com"     a QR code in a PNG file
'   QrSaveSvg "hello.svg", "https://example.com"     or an SVG file
'   PRINT QrText("Hello")                            or text for a console
'   QrDraw "Hello", 10, 10, 4                        or drawn on the screen
'
'   BarSavePng "milk.png", Ean13Bars("885012345678") a barcode: EAN-13,
'   BarDraw Code128Bars("INV-2026-0042"), 10, 200    EAN-8, UPC-A, Code 128
'
' QR codes have every version (1 to 40, the smallest that fits is taken) and
' the four error levels L, M, Q and H; text is put in as digits, capitals or
' bytes (UTF-8), whichever is smallest. Barcodes are strings of 1 (a bar) and
' 0 (a space), one character for each module.
'
' Written in QBNex BASIC only. Names that start with cm are the module's own
' and may change.
'===============================================================================

' the QR symbol made last
DIM SHARED cmgQ(0 TO 176, 0 TO 176) AS _BYTE ' 1 = dark
DIM SHARED cmgFn(0 TO 176, 0 TO 176) AS _BYTE ' 1 = a function module
DIM SHARED cmgSize AS LONG, cmgVersion AS LONG, cmgMask AS LONG, cmgLevel AS LONG ' level 0 L, 1 M, 2 Q, 3 H
DIM SHARED cmgError AS STRING, cmgReady AS LONG

' GF(256) for Reed-Solomon, the codewords, the error correction of each block
DIM SHARED cmgExp(0 TO 511) AS LONG, cmgLog(0 TO 255) AS LONG
DIM SHARED cmgCw(0 TO 3705) AS LONG, cmgOut(0 TO 3705) AS LONG
DIM SHARED cmgEc(0 TO 80, 0 TO 29) AS LONG, cmgGen(0 TO 30) AS LONG
DIM SHARED cmgEcTable(0 TO 3, 1 TO 40) AS LONG, cmgBlockTable(0 TO 3, 1 TO 40) AS LONG

' Code 128 patterns, CRC-32 table
DIM SHARED cmgC128(0 TO 106) AS STRING, cmgCrc(0 TO 255) AS _UNSIGNED LONG

'-------------------------------------------------------------------------------
' QR codes
'-------------------------------------------------------------------------------

' Makes the QR code of text; -1 when it fits, 0 when it is too long (CodeError
' says why). level is "L" (7% of the code can be lost), "M" (15%, the
' default), "Q" (25%) or "H" (30%). Then QrSize and QrDark read it.
FUNCTION QrMake% (text AS STRING, OPTIONAL level AS STRING = "M")
    DIM lv AS LONG, md AS LONG, v AS LONG, need AS LONG, bits AS STRING
    DIM nData AS LONG, i AS LONG, n AS LONG
    cmInit
    QrMake% = 0: cmgError = "": cmgReady = 0
    SELECT CASE UCASE$(level)
        CASE "L": lv = 0
        CASE "M", "": lv = 1
        CASE "Q": lv = 2
        CASE "H": lv = 3
        CASE ELSE: cmgError = "the level is L, M, Q or H": EXIT FUNCTION
    END SELECT
    md = cmMode(text)
    FOR v = 1 TO 40
        need = 4 + cmCountBits(md, v) + cmDataBits(md, LEN(text))
        IF need <= cmDataCodewords(v, lv) * 8 THEN EXIT FOR
    NEXT
    IF v > 40 THEN cmgError = "the text is too long for a QR code at level " + MID$("LMQH", lv + 1, 1): EXIT FUNCTION
    cmgVersion = v: cmgLevel = lv: cmgSize = v * 4 + 17

    ' the bits: mode, count, text, end, padding
    bits = MID$("000100100100", md * 4 + 1, 4) + cmBin$(LEN(text), cmCountBits(md, v)) + cmEncode$(md, text)
    nData = cmDataCodewords(v, lv)
    n = nData * 8 - LEN(bits): IF n > 4 THEN n = 4
    bits = bits + STRING$(n, "0")
    IF LEN(bits) MOD 8 THEN bits = bits + STRING$(8 - LEN(bits) MOD 8, "0")
    FOR i = 0 TO LEN(bits) \ 8 - 1
        cmgCw(i) = VAL("&B" + MID$(bits, i * 8 + 1, 8))
    NEXT
    FOR i = LEN(bits) \ 8 TO nData - 1
        IF (i - LEN(bits) \ 8) MOD 2 = 0 THEN cmgCw(i) = &HEC ELSE cmgCw(i) = &H11
    NEXT
    cmInterleave v, lv
    cmBuild
    cmgReady = -1
    QrMake% = -1
END FUNCTION

' The number of modules on a side of the QR code QrMake made (21 to 177),
' without the quiet zone; 0 before QrMake.
FUNCTION QrSize&
    IF cmgReady THEN QrSize& = cmgSize ELSE QrSize& = 0
END FUNCTION

' -1 when the module at column x, row y (from 0) of the QR code is dark.
FUNCTION QrDark% (x AS LONG, y AS LONG)
    QrDark% = 0
    IF NOT cmgReady OR x < 0 OR y < 0 OR x >= cmgSize OR y >= cmgSize THEN EXIT FUNCTION
    IF cmgQ(y, x) THEN QrDark% = -1
END FUNCTION

' The version (1 to 40) of the QR code QrMake made; 0 when it made none.
FUNCTION QrVersion%
    IF cmgReady THEN QrVersion% = cmgVersion ELSE QrVersion% = 0
END FUNCTION

' The mask (0 to 7) QrMake chose: the one with the lowest penalty (0 when it
' made no code).
FUNCTION QrMask%
    IF cmgReady THEN QrMask% = cmgMask ELSE QrMask% = 0
END FUNCTION

' Why the last QrMake, Ean13Bars ... failed; "" when it did not.
FUNCTION CodeError$
    CodeError$ = cmgError
END FUNCTION

' The QR code of text as lines of text for a console. style "blocks" (the
' default) puts two rows in a line with the characters full block, upper half
' and lower half, for a console with a dark background (the light modules are
' drawn); "ascii" uses ## and two spaces for a module, "invert" is blocks for a
' light background. A border of 4 modules is around it.
FUNCTION QrText$ (text AS STRING, OPTIONAL level AS STRING = "M", OPTIONAL style AS STRING = "blocks", OPTIONAL border AS LONG = 4)
    DIM r AS STRING, x AS LONG, y AS LONG, top AS LONG, bottom AS LONG, st AS STRING, lightOn AS LONG
    DIM full AS STRING, upper AS STRING, lower AS STRING, bo AS LONG
    QrText$ = ""
    IF NOT QrMake(text, level) THEN EXIT FUNCTION
    bo = cmLeast(border, 0)
    st = LCASE$(style)
    IF st = "ascii" THEN
        FOR y = -bo TO cmgSize + bo - 1
            FOR x = -bo TO cmgSize + bo - 1
                IF QrDark(x, y) THEN r = r + "##" ELSE r = r + "  "
            NEXT
            r = r + CHR$(10)
        NEXT
        QrText$ = r: EXIT FUNCTION
    END IF
    lightOn = (st <> "invert") ' draw the light modules on a dark console
    full = CHR$(&HE2) + CHR$(&H96) + CHR$(&H88)
    upper = CHR$(&HE2) + CHR$(&H96) + CHR$(&H80)
    lower = CHR$(&HE2) + CHR$(&H96) + CHR$(&H84)
    FOR y = -bo TO cmgSize + bo - 1 STEP 2
        FOR x = -bo TO cmgSize + bo - 1
            top = QrDark(x, y): bottom = QrDark(x, y + 1)
            IF y + 1 > cmgSize + bo - 1 THEN bottom = lightOn ' past the last row: left as the console is
            IF lightOn THEN top = NOT top: bottom = NOT bottom
            IF top AND bottom THEN
                r = r + full
            ELSEIF top THEN
                r = r + upper
            ELSEIF bottom THEN
                r = r + lower
            ELSE
                r = r + " "
            END IF
        NEXT
        r = r + CHR$(10)
    NEXT
    QrText$ = r
END FUNCTION

' Draws the QR code of text on the current image (_DEST) at x, y: scale pixels
' for a module, a light border of border modules. ink and paper are the colours
' (black and white in a 32-bit image).
SUB QrDraw (text AS STRING, x AS LONG, y AS LONG, OPTIONAL scale AS LONG = 4, OPTIONAL border AS LONG = 4, OPTIONAL level AS STRING = "M", OPTIONAL ink AS _UNSIGNED LONG = &HFF000000~&, OPTIONAL paper AS _UNSIGNED LONG = &HFFFFFFFF~&)
    DIM i AS LONG, j AS LONG, side AS LONG, sc AS LONG, bo AS LONG
    IF NOT QrMake(text, level) THEN EXIT SUB
    sc = cmLeast(scale, 1): bo = cmLeast(border, 0)
    side = (cmgSize + bo * 2) * sc
    LINE (x, y)-(x + side - 1, y + side - 1), paper, BF
    FOR j = 0 TO cmgSize - 1
        FOR i = 0 TO cmgSize - 1
            IF cmgQ(j, i) THEN LINE (x + (i + bo) * sc, y + (j + bo) * sc)-STEP(sc - 1, sc - 1), ink, BF
        NEXT
    NEXT
END SUB

' Saves the QR code of text as a PNG picture (black on white):
' scale pixels for a module and a border of border modules (4 is what readers
' expect). A text that does not fit makes no file (see CodeError).
SUB QrSavePng (file AS STRING, text AS STRING, OPTIONAL scale AS LONG = 8, OPTIONAL border AS LONG = 4, OPTIONAL level AS STRING = "M")
    DIM s AS STRING
    s = QrPng$(text, scale, border, level)
    IF s <> "" THEN cmWriteFile file, s
END SUB

' Saves the QR code of text as an SVG picture: scale is the size of a module
' in the picture's units.
SUB QrSaveSvg (file AS STRING, text AS STRING, OPTIONAL scale AS LONG = 8, OPTIONAL border AS LONG = 4, OPTIONAL level AS STRING = "M")
    DIM s AS STRING
    s = QrSvg$(text, scale, border, level)
    IF s <> "" THEN cmWriteFile file, s
END SUB

' The bytes of the PNG that QrSavePng saves, without a file: to send a code to a
' browser or to keep it in a database. "" when the text does not fit.
FUNCTION QrPng$ (text AS STRING, OPTIONAL scale AS LONG = 8, OPTIONAL border AS LONG = 4, OPTIONAL level AS STRING = "M")
    DIM w AS LONG, px AS STRING, rowBytes AS STRING, x AS LONG, y AS LONG, k AS LONG, sc AS LONG, bo AS LONG
    IF NOT QrMake(text, level) THEN EXIT FUNCTION
    sc = cmLeast(scale, 1): bo = cmLeast(border, 0)
    w = (cmgSize + bo * 2) * sc
    FOR y = 0 TO cmgSize + bo * 2 - 1
        rowBytes = ""
        FOR x = 0 TO cmgSize + bo * 2 - 1
            IF QrDark(x - bo, y - bo) THEN rowBytes = rowBytes + STRING$(sc, "0") ELSE rowBytes = rowBytes + STRING$(sc, "1")
        NEXT
        rowBytes = cmPngRow$(rowBytes)
        FOR k = 1 TO sc
            px = px + rowBytes
        NEXT
    NEXT
    QrPng$ = cmPng$(w, w, px)
END FUNCTION

' The text of the SVG that QrSaveSvg saves. It can stand in the HTML of a page as
' it is. "" when the text does not fit.
FUNCTION QrSvg$ (text AS STRING, OPTIONAL scale AS LONG = 8, OPTIONAL border AS LONG = 4, OPTIONAL level AS STRING = "M")
    DIM s AS STRING, x AS LONG, y AS LONG, run1 AS LONG, side AS LONG, q AS STRING, sc AS LONG, bo AS LONG
    IF NOT QrMake(text, level) THEN EXIT FUNCTION
    sc = cmLeast(scale, 1): bo = cmLeast(border, 0)
    q = CHR$(34)
    side = cmgSize + bo * 2
    s = cmSvgHead$(side * sc, side * sc, side, side)
    s = s + "<path d=" + q
    FOR y = 0 TO cmgSize - 1
        x = 0
        DO WHILE x < cmgSize
            IF cmgQ(y, x) THEN
                run1 = x
                DO WHILE x < cmgSize
                    IF cmgQ(y, x) = 0 THEN EXIT DO
                    x = x + 1
                LOOP
                s = s + "M" + cmN$(run1 + bo) + " " + cmN$(y + bo) + "h" + cmN$(x - run1) + "v1h-" + cmN$(x - run1) + "z"
            ELSE
                x = x + 1
            END IF
        LOOP
    NEXT
    s = s + q + " fill=" + q + "#000" + q + "/></svg>" + CHR$(10)
    QrSvg$ = s
END FUNCTION

'-------------------------------------------------------------------------------
' Barcodes
'-------------------------------------------------------------------------------

' The check digit (0 to 9) of the GS1 digits before it: for EAN-13 give 12
' digits, for EAN-8 7, for UPC-A 11. -1 when digits holds anything else.
FUNCTION EanCheckDigit% (digits AS STRING)
    DIM i AS LONG, sum AS LONG, w AS LONG, c AS STRING
    EanCheckDigit% = -1
    IF LEN(digits) = 0 THEN EXIT FUNCTION
    w = 3
    FOR i = LEN(digits) TO 1 STEP -1
        c = MID$(digits, i, 1)
        IF c < "0" OR c > "9" THEN EXIT FUNCTION
        sum = sum + VAL(c) * w
        w = 4 - w
    NEXT
    EanCheckDigit% = (10 - sum MOD 10) MOD 10
END FUNCTION

' -1 when code is 8, 12 or 13 digits whose last is the right check digit
' (EAN-8, UPC-A, EAN-13).
FUNCTION EanValid% (code AS STRING)
    EanValid% = 0
    SELECT CASE LEN(code)
        CASE 8, 12, 13
            IF EanCheckDigit(LEFT$(code, LEN(code) - 1)) = VAL(RIGHT$(code, 1)) AND cmAllDigits(code) THEN EanValid% = -1
    END SELECT
END FUNCTION

' The bars of an EAN-13 code: 95 modules of 1 and 0. Give 12 digits (the check
' digit is added) or 13 (it is checked). "" when it is not a code (CodeError).
FUNCTION Ean13Bars$ (digits AS STRING)
    DIM d AS STRING, r AS STRING, par AS STRING, i AS LONG
    Ean13Bars$ = ""
    d = cmEanDigits$(digits, 13): IF d = "" THEN EXIT FUNCTION
    par = MID$("LLLLLLLLGLGGLLGGLGLLGGGLLGLLGGLGGLLGLGGGLLLGLGLGLGLGGLLGGLGL", VAL(LEFT$(d, 1)) * 6 + 1, 6)
    r = "101"
    FOR i = 2 TO 7
        r = r + cmEanDigit$(MID$(d, i, 1), MID$(par, i - 1, 1))
    NEXT
    r = r + "01010"
    FOR i = 8 TO 13
        r = r + cmEanDigit$(MID$(d, i, 1), "R")
    NEXT
    Ean13Bars$ = r + "101"
END FUNCTION

' The bars of an EAN-8 code: 67 modules. Give 7 digits or 8.
FUNCTION Ean8Bars$ (digits AS STRING)
    DIM d AS STRING, r AS STRING, i AS LONG
    Ean8Bars$ = ""
    d = cmEanDigits$(digits, 8): IF d = "" THEN EXIT FUNCTION
    r = "101"
    FOR i = 1 TO 4: r = r + cmEanDigit$(MID$(d, i, 1), "L"): NEXT
    r = r + "01010"
    FOR i = 5 TO 8: r = r + cmEanDigit$(MID$(d, i, 1), "R"): NEXT
    Ean8Bars$ = r + "101"
END FUNCTION

' The bars of a UPC-A code: 95 modules. Give 11 digits or 12.
FUNCTION UpcaBars$ (digits AS STRING)
    DIM d AS STRING
    UpcaBars$ = ""
    d = cmEanDigits$(digits, 12): IF d = "" THEN EXIT FUNCTION
    UpcaBars$ = Ean13Bars$("0" + d)
END FUNCTION

' The bars of a Code 128 code of text (the characters 32 to 126): letters
' and signs in set B, runs of digits in set C (two digits a symbol), with the
' check symbol and the stop. "" when text has other characters.
FUNCTION Code128Bars$ (text AS STRING)
    DIM i AS LONG, n AS LONG, cur AS LONG, run1 AS LONG, k AS LONG, a AS LONG
    DIM vals(0 TO 300) AS LONG, nv AS LONG, sum AS LONG, r AS STRING
    cmInit
    Code128Bars$ = "": cmgError = ""
    n = LEN(text)
    IF n = 0 THEN cmgError = "there is no text": EXIT FUNCTION
    FOR i = 1 TO n
        a = ASC(text, i)
        IF a < 32 OR a > 126 THEN cmgError = "Code 128 here takes the characters 32 to 126 only": EXIT FUNCTION
    NEXT
    i = 1: cur = 0 ' 0 none yet, 1 set B, 2 set C
    DO WHILE i <= n
        run1 = 0
        DO WHILE i + run1 <= n
            a = ASC(text, i + run1)
            IF a < 48 OR a > 57 THEN EXIT DO
            run1 = run1 + 1
        LOOP
        ' set C pays when the run is long enough: 4 at the start or end, 6 between
        IF run1 >= 2 AND ((cur = 0 AND (run1 >= 4 OR run1 = n)) OR (run1 >= 4 AND i + run1 > n) OR run1 >= 6) THEN
            IF run1 MOD 2 = 1 AND cur <> 2 THEN
                ' an odd run: one digit in set B first
                IF cur = 0 THEN vals(nv) = 104: nv = nv + 1: cur = 1
                vals(nv) = ASC(text, i) - 32: nv = nv + 1: i = i + 1: run1 = run1 - 1
            END IF
            IF cur = 0 THEN vals(nv) = 105: nv = nv + 1
            IF cur = 1 THEN vals(nv) = 99: nv = nv + 1
            cur = 2
            FOR k = 1 TO run1 \ 2
                IF nv > 290 THEN EXIT FOR
                vals(nv) = VAL(MID$(text, i, 2)): nv = nv + 1: i = i + 2
            NEXT
        ELSE
            IF cur = 0 THEN vals(nv) = 104: nv = nv + 1
            IF cur = 2 THEN vals(nv) = 100: nv = nv + 1
            cur = 1
            vals(nv) = ASC(text, i) - 32: nv = nv + 1: i = i + 1
        END IF
        IF nv > 290 THEN cmgError = "the text is too long": EXIT FUNCTION
    LOOP
    sum = vals(0)
    FOR i = 1 TO nv - 1
        sum = sum + vals(i) * i
    NEXT
    vals(nv) = sum MOD 103: nv = nv + 1
    FOR i = 0 TO nv - 1
        r = r + cmgC128(vals(i))
    NEXT
    Code128Bars$ = r + cmgC128(106)
END FUNCTION

' Draws bars (a string of 1 and 0 from Ean13Bars, Code128Bars ...) on the
' current image at x, y: moduleWidth pixels for a module, height pixels high,
' with a light quiet zone of border modules on both sides.
SUB BarDraw (bars AS STRING, x AS LONG, y AS LONG, OPTIONAL moduleWidth AS LONG = 2, OPTIONAL height AS LONG = 60, OPTIONAL border AS LONG = 10, OPTIONAL ink AS _UNSIGNED LONG = &HFF000000~&, OPTIONAL paper AS _UNSIGNED LONG = &HFFFFFFFF~&)
    DIM i AS LONG, mw AS LONG, ht AS LONG, bo AS LONG
    IF bars = "" THEN EXIT SUB
    mw = cmLeast(moduleWidth, 1): ht = cmLeast(height, 1): bo = cmLeast(border, 0)
    LINE (x, y)-(x + (LEN(bars) + bo * 2) * mw - 1, y + ht - 1), paper, BF
    FOR i = 1 TO LEN(bars)
        IF MID$(bars, i, 1) = "1" THEN LINE (x + (i - 1 + bo) * mw, y)-STEP(mw - 1, ht - 1), ink, BF
    NEXT
END SUB

' Saves bars as a PNG picture, black on white.
SUB BarSavePng (file AS STRING, bars AS STRING, OPTIONAL moduleWidth AS LONG = 2, OPTIONAL height AS LONG = 60, OPTIONAL border AS LONG = 10)
    DIM rowBytes AS STRING, px AS STRING, i AS LONG, w AS LONG, mw AS LONG, ht AS LONG, bo AS LONG
    IF bars = "" THEN EXIT SUB
    mw = cmLeast(moduleWidth, 1): ht = cmLeast(height, 1): bo = cmLeast(border, 0)
    rowBytes = STRING$(bo * mw, "1")
    FOR i = 1 TO LEN(bars)
        IF MID$(bars, i, 1) = "1" THEN rowBytes = rowBytes + STRING$(mw, "0") ELSE rowBytes = rowBytes + STRING$(mw, "1")
    NEXT
    rowBytes = rowBytes + STRING$(bo * mw, "1")
    w = LEN(rowBytes)
    rowBytes = cmPngRow$(rowBytes)
    FOR i = 1 TO ht
        px = px + rowBytes
    NEXT
    cmWriteFile file, cmPng$(w, ht, px)
END SUB

' Saves bars as an SVG picture: moduleWidth and height in the picture's units.
SUB BarSaveSvg (file AS STRING, bars AS STRING, OPTIONAL moduleWidth AS LONG = 2, OPTIONAL height AS LONG = 60, OPTIONAL border AS LONG = 10)
    DIM s AS STRING, i AS LONG, j AS LONG, q AS STRING, total AS LONG, mw AS LONG, ht AS LONG, bo AS LONG
    IF bars = "" THEN EXIT SUB
    mw = cmLeast(moduleWidth, 1): ht = cmLeast(height, 1): bo = cmLeast(border, 0)
    q = CHR$(34)
    total = LEN(bars) + bo * 2
    s = cmSvgHead$(total * mw, ht, total, ht / mw)
    s = s + "<path d=" + q
    i = 1
    DO WHILE i <= LEN(bars)
        IF MID$(bars, i, 1) = "1" THEN
            j = i
            DO WHILE j <= LEN(bars)
                IF MID$(bars, j, 1) <> "1" THEN EXIT DO
                j = j + 1
            LOOP
            s = s + "M" + cmN$(i - 1 + bo) + " 0h" + cmN$(j - i) + "v" + cmN$(ht / mw) + "h-" + cmN$(j - i) + "z"
            i = j
        ELSE
            i = i + 1
        END IF
    LOOP
    s = s + q + " fill=" + q + "#000" + q + "/></svg>" + CHR$(10)
    cmWriteFile file, s
END SUB

'-------------------------------------------------------------------------------
' The module's own: QR
'-------------------------------------------------------------------------------

SUB cmInit
    DIM i AS LONG, x AS LONG, k AS LONG, c AS _UNSIGNED LONG, t AS STRING
    STATIC done AS LONG
    IF done THEN EXIT SUB
    done = -1
    x = 1
    FOR i = 0 TO 254
        cmgExp(i) = x: cmgLog(x) = i
        x = x * 2: IF x > 255 THEN x = x XOR &H11D
    NEXT
    FOR i = 255 TO 511: cmgExp(i) = cmgExp(i - 255): NEXT
    ' error correction codewords per block, then blocks (ISO/IEC 18004 table 9)
    cmTable 0, 0, "7,10,15,20,26,18,20,24,30,18,20,24,26,30,22,24,28,30,28,28,28,28,30,30,26,28,30,30,30,30,30,30,30,30,30,30,30,30,30,30"
    cmTable 0, 1, "10,16,26,18,24,16,18,22,22,26,30,22,22,24,24,28,28,26,26,26,26,28,28,28,28,28,28,28,28,28,28,28,28,28,28,28,28,28,28,28"
    cmTable 0, 2, "13,22,18,26,18,24,18,22,20,24,28,26,24,20,30,24,28,28,26,30,28,30,30,30,30,28,30,30,30,30,30,30,30,30,30,30,30,30,30,30"
    cmTable 0, 3, "17,28,22,16,22,28,26,26,24,28,24,28,22,24,24,30,28,28,26,28,30,24,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30,30"
    cmTable 1, 0, "1,1,1,1,1,2,2,2,2,4,4,4,4,4,6,6,6,6,7,8,8,9,9,10,12,12,12,13,14,15,16,17,18,19,19,20,21,22,24,25"
    cmTable 1, 1, "1,1,1,2,2,4,4,4,5,5,5,8,9,9,10,10,11,13,14,16,17,17,18,20,21,23,25,26,28,29,31,33,35,37,38,40,43,45,47,49"
    cmTable 1, 2, "1,1,2,2,4,4,6,6,8,8,8,10,12,16,12,17,16,18,21,20,23,23,25,27,29,34,34,35,38,40,43,45,48,51,53,56,59,62,65,68"
    cmTable 1, 3, "1,1,2,4,4,4,5,6,8,8,11,11,16,16,18,16,19,21,25,25,25,34,30,32,35,37,40,42,45,48,51,54,57,60,63,66,70,74,77,81"
    ' Code 128: the 106 symbols and the stop with its last bar
    t = ""
    t = t + "11011001100110011011001100110011010010011000100100011001000100110010011001000100110001001000110010011001001000"
    t = t + "11001000100110001001001011001110010011011100100110011101011100110010011101100100111001101100111001011001011100"
    t = t + "11001001110110111001001100111010011101101110111010011001110010110011100100110111011001001110011010011100110010"
    t = t + "11011011000110110001101100011011010100011000100010110001000100011010110001000100011010001000110001011010001000"
    t = t + "11000101000110001000101011011100010110001110100011011101011101100010111000110100011101101110111011011010001110"
    t = t + "11000101110110111010001101110001011011101110111010110001110100011011100010110111011010001110110001011100011010"
    t = t + "11101111010110010000101111000101010100110000101000011001001011000010010000110100001011001000010011010110010000"
    t = t + "10110000100100110100001001100001010000110100100001100101100001001011001010000111101110101100001010010001111010"
    t = t + "10100111100100101111001001001111010111100100100111101001001111001011110100100111100101001111001001011011011110"
    t = t + "11011110110111101101101010111100010100011110100010111101011110100010111100010111101010001111010001010111011110"
    t = t + "101111011101110101111011110101110110100001001101001000011010011100"
    FOR i = 0 TO 105
        cmgC128(i) = MID$(t, i * 11 + 1, 11)
    NEXT
    cmgC128(106) = "1100011101011"
    FOR i = 0 TO 255
        c = i
        FOR k = 1 TO 8
            IF c AND 1 THEN c = (c \ 2) XOR &HEDB88320~& ELSE c = c \ 2
        NEXT
        cmgCrc(i) = c
    NEXT
END SUB

' Fills one row of the block tables from a list of 40 numbers.
SUB cmTable (which AS LONG, lv AS LONG, list AS STRING)
    DIM v AS LONG, p AS LONG, q AS LONG
    p = 1
    FOR v = 1 TO 40
        q = INSTR(p, list + ",", ",")
        IF which = 0 THEN cmgEcTable(lv, v) = VAL(MID$(list, p, q - p)) ELSE cmgBlockTable(lv, v) = VAL(MID$(list, p, q - p))
        p = q + 1
    NEXT
END SUB

' 0 digits, 1 capitals (alphanumeric), 2 bytes
FUNCTION cmMode% (text AS STRING)
    DIM i AS LONG, c AS STRING, alnum AS LONG
    IF LEN(text) = 0 THEN cmMode% = 2: EXIT FUNCTION
    cmMode% = 0
    FOR i = 1 TO LEN(text)
        c = MID$(text, i, 1)
        IF c < "0" OR c > "9" THEN cmMode% = 1: alnum = -1: EXIT FOR
    NEXT
    IF NOT alnum THEN EXIT FUNCTION
    FOR i = 1 TO LEN(text)
        IF INSTR("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:", MID$(text, i, 1)) = 0 THEN cmMode% = 2: EXIT FUNCTION
    NEXT
END FUNCTION

' Bits of the character count for mode md in version v.
FUNCTION cmCountBits% (md AS LONG, v AS LONG)
    DIM band AS LONG
    band = 2
    IF v <= 26 THEN band = 1
    IF v <= 9 THEN band = 0
    SELECT CASE md
        CASE 0: cmCountBits% = 10 + band * 2
        CASE 1: cmCountBits% = 9 + band * 2
        CASE ELSE: IF band = 0 THEN cmCountBits% = 8 ELSE cmCountBits% = 16
    END SELECT
END FUNCTION

FUNCTION cmDataBits& (md AS LONG, n AS LONG)
    SELECT CASE md
        CASE 0: cmDataBits& = 10 * (n \ 3) + VAL(MID$("047", n MOD 3 + 1, 1))
        CASE 1: cmDataBits& = 11 * (n \ 2) + 6 * (n MOD 2)
        CASE ELSE: cmDataBits& = 8 * n
    END SELECT
END FUNCTION

FUNCTION cmEncode$ (md AS LONG, text AS STRING)
    DIM r AS STRING, i AS LONG, n AS LONG, cs AS STRING
    n = LEN(text)
    SELECT CASE md
        CASE 0
            FOR i = 1 TO n STEP 3
                IF i + 2 <= n THEN
                    r = r + cmBin$(VAL(MID$(text, i, 3)), 10)
                ELSEIF i + 1 <= n THEN
                    r = r + cmBin$(VAL(MID$(text, i, 2)), 7)
                ELSE
                    r = r + cmBin$(VAL(MID$(text, i, 1)), 4)
                END IF
            NEXT
        CASE 1
            cs = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:"
            FOR i = 1 TO n STEP 2
                IF i + 1 <= n THEN
                    r = r + cmBin$((INSTR(cs, MID$(text, i, 1)) - 1) * 45 + INSTR(cs, MID$(text, i + 1, 1)) - 1, 11)
                ELSE
                    r = r + cmBin$(INSTR(cs, MID$(text, i, 1)) - 1, 6)
                END IF
            NEXT
        CASE ELSE
            FOR i = 1 TO n
                r = r + cmBin$(ASC(text, i), 8)
            NEXT
    END SELECT
    cmEncode$ = r
END FUNCTION

' value as bits, most significant first.
FUNCTION cmBin$ (value AS LONG, bits AS LONG)
    DIM r AS STRING, i AS LONG
    FOR i = bits - 1 TO 0 STEP -1
        IF value AND 2 ^ i THEN r = r + "1" ELSE r = r + "0"
    NEXT
    cmBin$ = r
END FUNCTION

' Modules that hold codewords and remainder bits in version v.
FUNCTION cmRawModules& (v AS LONG)
    DIM r AS LONG, na AS LONG
    r = (16 * v + 128) * v + 64
    IF v >= 2 THEN
        na = v \ 7 + 2
        r = r - (25 * na - 10) * na + 55
        IF v >= 7 THEN r = r - 36
    END IF
    cmRawModules& = r
END FUNCTION

FUNCTION cmDataCodewords& (v AS LONG, lv AS LONG)
    cmDataCodewords& = cmRawModules(v) \ 8 - cmgEcTable(lv, v) * cmgBlockTable(lv, v)
END FUNCTION

' Splits the data codewords into blocks, adds the error correction of each,
' and interleaves them into cmgOut.
SUB cmInterleave (v AS LONG, lv AS LONG)
    DIM nb AS LONG, ecLen AS LONG, raw AS LONG, nShort AS LONG, shortLen AS LONG
    DIM b AS LONG, i AS LONG, k AS LONG, pos1 AS LONG, dLen AS LONG, factor AS LONG, maxD AS LONG
    DIM startAt(0 TO 80) AS LONG, lenOf(0 TO 80) AS LONG
    nb = cmgBlockTable(lv, v): ecLen = cmgEcTable(lv, v)
    raw = cmRawModules(v) \ 8
    nShort = nb - raw MOD nb: shortLen = raw \ nb
    cmGenerator ecLen
    pos1 = 0
    FOR b = 0 TO nb - 1
        dLen = shortLen - ecLen: IF b >= nShort THEN dLen = dLen + 1
        startAt(b) = pos1: lenOf(b) = dLen
        FOR k = 0 TO ecLen - 1: cmgEc(b, k) = 0: NEXT
        FOR i = 0 TO dLen - 1
            factor = cmgCw(pos1 + i) XOR cmgEc(b, 0)
            FOR k = 0 TO ecLen - 2
                cmgEc(b, k) = cmgEc(b, k + 1) XOR cmMul(cmgGen(k), factor)
            NEXT
            cmgEc(b, ecLen - 1) = cmMul(cmgGen(ecLen - 1), factor)
        NEXT
        pos1 = pos1 + dLen
        IF dLen > maxD THEN maxD = dLen
    NEXT
    k = 0
    FOR i = 0 TO maxD - 1
        FOR b = 0 TO nb - 1
            IF i < lenOf(b) THEN cmgOut(k) = cmgCw(startAt(b) + i): k = k + 1
        NEXT
    NEXT
    FOR i = 0 TO ecLen - 1
        FOR b = 0 TO nb - 1
            cmgOut(k) = cmgEc(b, i): k = k + 1
        NEXT
    NEXT
END SUB

' The Reed-Solomon divisor of degree n, highest term left out.
SUB cmGenerator (n AS LONG)
    DIM i AS LONG, j AS LONG, root AS LONG
    FOR i = 0 TO n - 1: cmgGen(i) = 0: NEXT
    cmgGen(n - 1) = 1
    root = 1
    FOR i = 0 TO n - 1
        FOR j = 0 TO n - 1
            cmgGen(j) = cmMul(cmgGen(j), root)
            IF j + 1 < n THEN cmgGen(j) = cmgGen(j) XOR cmgGen(j + 1)
        NEXT
        root = cmMul(root, 2)
    NEXT
END SUB

FUNCTION cmMul& (a AS LONG, b AS LONG)
    IF a = 0 OR b = 0 THEN cmMul& = 0 ELSE cmMul& = cmgExp(cmgLog(a) + cmgLog(b))
END FUNCTION

' Draws the symbol: function patterns, codewords, the best mask, format and
' version.
SUB cmBuild
    DIM x AS LONG, y AS LONG, i AS LONG, best AS LONG, bestPen AS LONG, p AS LONG, m AS LONG
    DIM al(0 TO 7) AS LONG, na AS LONG, stp AS LONG, j AS LONG
    FOR y = 0 TO cmgSize - 1
        FOR x = 0 TO cmgSize - 1
            cmgQ(y, x) = 0: cmgFn(y, x) = 0
        NEXT
    NEXT
    FOR i = 0 TO cmgSize - 1
        cmSet 6, i, (i MOD 2 = 0): cmSet i, 6, (i MOD 2 = 0)
    NEXT
    cmFinder 3, 3: cmFinder cmgSize - 4, 3: cmFinder 3, cmgSize - 4
    IF cmgVersion > 1 THEN
        na = cmgVersion \ 7 + 2
        IF cmgVersion = 32 THEN stp = 26 ELSE stp = ((cmgVersion * 4 + na * 2 + 1) \ (na * 2 - 2)) * 2
        al(0) = 6
        FOR i = 1 TO na - 1
            al(na - i) = cmgSize - 7 - (i - 1) * stp
        NEXT
        FOR i = 0 TO na - 1
            FOR j = 0 TO na - 1
                IF NOT ((i = 0 AND j = 0) OR (i = 0 AND j = na - 1) OR (i = na - 1 AND j = 0)) THEN cmAlign al(i), al(j)
            NEXT
        NEXT
    END IF
    cmFormat 0 ' reserves the format modules
    cmVersionInfo
    cmPlace
    bestPen = 2147483647
    FOR m = 0 TO 7
        cmApplyMask m
        cmFormat m
        p = cmPenalty
        IF p < bestPen THEN bestPen = p: best = m
        cmApplyMask m ' XOR again: undone
    NEXT
    cmgMask = best
    cmApplyMask best
    cmFormat best
END SUB

' Sets a function module (x column, y row).
SUB cmSet (x AS LONG, y AS LONG, dark AS LONG)
    IF dark THEN cmgQ(y, x) = 1 ELSE cmgQ(y, x) = 0
    cmgFn(y, x) = 1
END SUB

SUB cmFinder (cx AS LONG, cy AS LONG)
    DIM dx AS LONG, dy AS LONG, d AS LONG, x AS LONG, y AS LONG
    FOR dy = -4 TO 4
        FOR dx = -4 TO 4
            x = cx + dx: y = cy + dy
            IF x >= 0 AND x < cmgSize AND y >= 0 AND y < cmgSize THEN
                d = ABS(dx): IF ABS(dy) > d THEN d = ABS(dy)
                cmSet x, y, (d <> 2 AND d <> 4)
            END IF
        NEXT
    NEXT
END SUB

SUB cmAlign (cx AS LONG, cy AS LONG)
    DIM dx AS LONG, dy AS LONG, d AS LONG
    FOR dy = -2 TO 2
        FOR dx = -2 TO 2
            d = ABS(dx): IF ABS(dy) > d THEN d = ABS(dy)
            cmSet cx + dx, cy + dy, (d <> 1)
        NEXT
    NEXT
END SUB

SUB cmFormat (mask AS LONG)
    DIM dat AS LONG, remv AS LONG, bits AS LONG, i AS LONG
    dat = VAL(MID$("1032", cmgLevel + 1, 1)) * 8 + mask
    remv = dat
    FOR i = 1 TO 10
        remv = (remv * 2) XOR ((remv \ 512) * &H537)
    NEXT
    bits = ((dat * 1024) OR remv) XOR &H5412
    FOR i = 0 TO 5: cmSet 8, i, cmBit(bits, i): NEXT
    cmSet 8, 7, cmBit(bits, 6)
    cmSet 8, 8, cmBit(bits, 7)
    cmSet 7, 8, cmBit(bits, 8)
    FOR i = 9 TO 14: cmSet 14 - i, 8, cmBit(bits, i): NEXT
    FOR i = 0 TO 7: cmSet cmgSize - 1 - i, 8, cmBit(bits, i): NEXT
    FOR i = 8 TO 14: cmSet 8, cmgSize - 15 + i, cmBit(bits, i): NEXT
    cmSet 8, cmgSize - 8, -1
END SUB

SUB cmVersionInfo
    DIM remv AS LONG, bits AS LONG, i AS LONG, a AS LONG, b AS LONG
    IF cmgVersion < 7 THEN EXIT SUB
    remv = cmgVersion
    FOR i = 1 TO 12
        remv = (remv * 2) XOR ((remv \ 2048) * &H1F25)
    NEXT
    bits = cmgVersion * 4096 OR remv
    FOR i = 0 TO 17
        a = cmgSize - 11 + i MOD 3: b = i \ 3
        cmSet a, b, cmBit(bits, i)
        cmSet b, a, cmBit(bits, i)
    NEXT
END SUB

FUNCTION cmBit% (value AS LONG, i AS LONG)
    IF (value \ 2 ^ i) AND 1 THEN cmBit% = -1 ELSE cmBit% = 0
END FUNCTION

' Puts the codewords in the zigzag order of the standard.
SUB cmPlace
    DIM i AS LONG, total AS LONG, rightCol AS LONG, vert AS LONG, j AS LONG, x AS LONG, y AS LONG, up AS LONG
    total = (cmRawModules(cmgVersion) \ 8) * 8
    rightCol = cmgSize - 1
    DO WHILE rightCol >= 1
        IF rightCol = 6 THEN rightCol = 5
        up = ((rightCol + 1) AND 2) = 0
        FOR vert = 0 TO cmgSize - 1
            FOR j = 0 TO 1
                x = rightCol - j
                IF up THEN y = cmgSize - 1 - vert ELSE y = vert
                IF cmgFn(y, x) = 0 AND i < total THEN
                    IF (cmgOut(i \ 8) \ 2 ^ (7 - (i AND 7))) AND 1 THEN cmgQ(y, x) = 1
                    i = i + 1
                END IF
            NEXT
        NEXT
        rightCol = rightCol - 2
    LOOP
END SUB

SUB cmApplyMask (m AS LONG)
    DIM x AS LONG, y AS LONG, inv AS LONG
    FOR y = 0 TO cmgSize - 1
        FOR x = 0 TO cmgSize - 1
            IF cmgFn(y, x) = 0 THEN
                SELECT CASE m
                    CASE 0: inv = (x + y) MOD 2 = 0
                    CASE 1: inv = y MOD 2 = 0
                    CASE 2: inv = x MOD 3 = 0
                    CASE 3: inv = (x + y) MOD 3 = 0
                    CASE 4: inv = (x \ 3 + y \ 2) MOD 2 = 0
                    CASE 5: inv = (x * y) MOD 2 + (x * y) MOD 3 = 0
                    CASE 6: inv = ((x * y) MOD 2 + (x * y) MOD 3) MOD 2 = 0
                    CASE ELSE: inv = ((x + y) MOD 2 + (x * y) MOD 3) MOD 2 = 0
                END SELECT
                IF inv THEN cmgQ(y, x) = 1 - cmgQ(y, x)
            END IF
        NEXT
    NEXT
END SUB

' The penalty of the symbol as it is (rules N1 to N4 of the standard).
FUNCTION cmPenalty&
    DIM p AS LONG, x AS LONG, y AS LONG, n AS LONG, dark AS LONG, k AS LONG, total AS LONG
    DIM side AS LONG, bit1 AS LONG, last AS LONG, run1 AS LONG, seen AS LONG
    ' N1 (runs of 5 or more) and N3 (finder-like patterns) of every row and column
    FOR side = 0 TO 1
        FOR y = 0 TO cmgSize - 1
            last = -1: run1 = 0: seen = 0
            FOR x = 0 TO cmgSize - 1
                IF side THEN bit1 = cmgQ(x, y) ELSE bit1 = cmgQ(y, x): dark = dark + bit1
                IF bit1 = last THEN
                    run1 = run1 + 1
                ELSE
                    IF run1 >= 5 THEN p = p + run1 - 2
                    run1 = 1: last = bit1
                END IF
                ' the last 11 modules: 1011101 with 0000 after or before it
                seen = ((seen * 2) AND 2047) + bit1
                IF x >= 10 THEN IF seen = 1488 OR seen = 93 THEN p = p + 40
            NEXT
            IF run1 >= 5 THEN p = p + run1 - 2
        NEXT
    NEXT
    FOR y = 0 TO cmgSize - 2
        FOR x = 0 TO cmgSize - 2
            n = cmgQ(y, x) + cmgQ(y, x + 1) + cmgQ(y + 1, x) + cmgQ(y + 1, x + 1)
            IF n = 0 OR n = 4 THEN p = p + 3
        NEXT
    NEXT
    total = cmgSize * cmgSize
    k = INT(ABS(dark * 100 / total - 50) / 5)
    cmPenalty& = p + k * 10
END FUNCTION

'-------------------------------------------------------------------------------
' The module's own: barcodes
'-------------------------------------------------------------------------------

' digits with the check digit: n - 1 digits get it, n digits are checked.
FUNCTION cmEanDigits$ (digits AS STRING, n AS LONG)
    DIM c AS LONG
    cmInit
    cmgError = "": cmEanDigits$ = ""
    IF NOT cmAllDigits(digits) OR (LEN(digits) <> n AND LEN(digits) <> n - 1) THEN
        cmgError = "give " + cmN$(n - 1) + " or " + cmN$(n) + " digits": EXIT FUNCTION
    END IF
    IF LEN(digits) = n - 1 THEN
        cmEanDigits$ = digits + cmN$(EanCheckDigit(digits))
    ELSE
        c = EanCheckDigit(LEFT$(digits, n - 1))
        IF c <> VAL(RIGHT$(digits, 1)) THEN cmgError = "the check digit should be " + cmN$(c): EXIT FUNCTION
        cmEanDigits$ = digits
    END IF
END FUNCTION

' The 7 modules of a digit: set L, G or R.
FUNCTION cmEanDigit$ (digit AS STRING, set1 AS STRING)
    DIM d AS LONG, l AS STRING, r AS STRING, i AS LONG
    d = VAL(digit)
    l = MID$("0001101001100100100110111101010001101100010101111011101101101110001011", d * 7 + 1, 7)
    FOR i = 1 TO 7 ' R is L with 0 and 1 swapped, G is R backwards
        IF MID$(l, i, 1) = "1" THEN r = r + "0" ELSE r = r + "1"
    NEXT
    SELECT CASE set1
        CASE "L": cmEanDigit$ = l
        CASE "R": cmEanDigit$ = r
        CASE ELSE
            l = ""
            FOR i = 7 TO 1 STEP -1: l = l + MID$(r, i, 1): NEXT
            cmEanDigit$ = l
    END SELECT
END FUNCTION

FUNCTION cmAllDigits% (s AS STRING)
    DIM i AS LONG, c AS STRING
    cmAllDigits% = 0
    IF LEN(s) = 0 THEN EXIT FUNCTION
    FOR i = 1 TO LEN(s)
        c = MID$(s, i, 1)
        IF c < "0" OR c > "9" THEN EXIT FUNCTION
    NEXT
    cmAllDigits% = -1
END FUNCTION

'-------------------------------------------------------------------------------
' The module's own: files
'-------------------------------------------------------------------------------

' A size as it is used: a scale, module width or height below 1 counts as 1, a border below 0
' as 0.
FUNCTION cmLeast& (v AS LONG, least AS LONG)
    IF v < least THEN cmLeast& = least ELSE cmLeast& = v
END FUNCTION

FUNCTION cmN$ (n AS DOUBLE)
    cmN$ = LTRIM$(STR$(n))
END FUNCTION

FUNCTION cmSvgHead$ (w AS LONG, h AS LONG, vw AS DOUBLE, vh AS DOUBLE)
    DIM q AS STRING
    q = CHR$(34)
    cmSvgHead$ = "<svg xmlns=" + q + "http://www.w3.org/2000/svg" + q + " width=" + q + cmN$(w) + q + " height=" + q + cmN$(h) + q + " viewBox=" + q + "0 0 " + cmN$(vw) + " " + cmN$(vh) + q + " shape-rendering=" + q + "crispEdges" + q + "><rect width=" + q + "100%" + q + " height=" + q + "100%" + q + " fill=" + q + "#fff" + q + "/>"
END FUNCTION

' Writes text to file, replacing what was there.
SUB cmWriteFile (file AS STRING, text AS STRING)
    DIM f AS LONG, s AS STRING
    IF _FILEEXISTS(file) THEN KILL file
    f = FREEFILE
    OPEN file FOR BINARY AS #f
    s = text
    PUT #f, , s
    CLOSE #f
END SUB

' A row of a PNG from its pixels (1 white, 0 black): filter none, 8 pixels in
' a byte.
FUNCTION cmPngRow$ (pixels AS STRING)
    DIM r AS STRING, i AS LONG
    r = CHR$(0)
    FOR i = 1 TO LEN(pixels) STEP 8
        r = r + CHR$(VAL("&B" + LEFT$(MID$(pixels, i, 8) + "0000000", 8)))
    NEXT
    cmPngRow$ = r
END FUNCTION

' A PNG of w x h black and white pixels; rows are made by cmPngRow.
FUNCTION cmPng$ (w AS LONG, h AS LONG, rows AS STRING)
    DIM s AS STRING
    s = CHR$(137) + "PNG" + CHR$(13) + CHR$(10) + CHR$(26) + CHR$(10)
    s = s + cmChunk$("IHDR", cmBe32$(w) + cmBe32$(h) + CHR$(1) + CHR$(0) + CHR$(0) + CHR$(0) + CHR$(0))
    s = s + cmChunk$("IDAT", _DEFLATE$(rows))
    cmPng$ = s + cmChunk$("IEND", "")
END FUNCTION

FUNCTION cmChunk$ (kind AS STRING, content AS STRING)
    cmChunk$ = cmBe32$(LEN(content)) + kind + content + cmBe32$(cmCrc32~&(kind + content))
END FUNCTION

FUNCTION cmBe32$ (v AS _UNSIGNED LONG)
    cmBe32$ = CHR$((v \ 16777216) AND 255) + CHR$((v \ 65536) AND 255) + CHR$((v \ 256) AND 255) + CHR$(v AND 255)
END FUNCTION

FUNCTION cmCrc32~& (s AS STRING)
    DIM c AS _UNSIGNED LONG, i AS LONG
    cmInit
    c = &HFFFFFFFF~&
    FOR i = 1 TO LEN(s)
        c = cmgCrc((c XOR ASC(s, i)) AND 255) XOR (c \ 256)
    NEXT
    cmCrc32~& = c XOR &HFFFFFFFF~&
END FUNCTION
