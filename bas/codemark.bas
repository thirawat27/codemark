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
' 0 (a space), one character for each module; codes with rows are the same with
' CHR$(10) after each row (QrGrid).
'
' The rest is in modules of its own, so that a program only compiles what it uses:
'   codemark_phone   text for a phone: QrWifi QrVcard QrMeCard QrMail QrSms ...
'   codemark_bars    more barcodes: UPC-E ISBN ISSN Code 39 Code 93 Codabar ITF GS1
'   codemark_grids   Data Matrix, PDF417, Aztec, Micro QR, QR codes in parts
'   codemark_draw    any code with its text under it, colours, shapes, a logo, as
'                    PNG SVG EPS BMP or drawn, and sheets of labels: CodeSave ...
'   codemark_read    reads QR codes and barcodes in pictures: CodeRead ...
'   codemark_thai    PromptPay codes and Thai captions in a console
' codemark_draw brings codemark_bars, codemark_read brings codemark_draw, and all bring
' this one.
'
' Written in QBNex BASIC only. Names that start with cm are the module's own
' and may change.
'===============================================================================

'$IMPORT:'hash'

' the QR symbol made last, its rows one after the other
DIM SHARED cmgQ(0 TO 31328) AS _UNSIGNED _BYTE ' 1 = dark; while a symbol is made, one bit for each of the 8 masks
DIM SHARED cmgFn(0 TO 31328) AS _BYTE ' 1 = a function module
DIM SHARED cmgSize AS LONG, cmgVersion AS LONG, cmgMask AS LONG, cmgLevel AS LONG ' level 0 L, 1 M, 2 Q, 3 H
DIM SHARED cmgError AS STRING, cmgReady AS LONG, cmgN(0 TO 999) AS STRING
DIM SHARED cmgTurn(0 TO 143) AS LONG ' the modules that the masks turn round, which repeat after 12, a bit for each mask

' a Galois field for Reed-Solomon: the powers of 2 and their logarithms; the codewords
DIM SHARED cmgFx(0 TO 8191) AS LONG, cmgFl(0 TO 4095) AS LONG
DIM SHARED cmgCw(0 TO 3705) AS LONG, cmgOut(0 TO 3705) AS LONG
DIM SHARED cmgEcTable(0 TO 3, 1 TO 40) AS LONG, cmgBlockTable(0 TO 3, 1 TO 40) AS LONG

' Code 128 patterns
DIM SHARED cmgC128(0 TO 106) AS STRING

'-------------------------------------------------------------------------------
' QR codes
'-------------------------------------------------------------------------------

' Makes the QR code of text; -1 when it fits, 0 when it is too long (CodeError
' says why). level is "L" (7% of the code can be lost), "M" (15%, the
' default), "Q" (25%) or "H" (30%). version 1 to 40 is a size that is wanted (0: the
' smallest that fits), mask 0 to 7 a mask (-1: the best). eci says which characters the
' bytes are, 26 for UTF-8 (-1: it is not said; phones know). Then QrSize and QrDark
' read the code.
FUNCTION QrMake% (text AS STRING, OPTIONAL level AS STRING = "M", OPTIONAL version AS LONG = 0, OPTIONAL mask AS LONG = -1, OPTIONAL eci AS LONG = -1)
    DIM head AS STRING
    QrMake% = 0: cmgError = "": cmgReady = 0
    IF eci > 999999 THEN cmgError = "the ECI is 0 to 999999": EXIT FUNCTION
    IF eci >= 0 THEN head = cmEciBits$(eci)
    QrMake% = cmQrBuild%(head, cmMode(text), text, level, version, mask)
END FUNCTION

' Makes the QR code of text in mode md, with the bits of head before it.
FUNCTION cmQrBuild% (head AS STRING, md AS LONG, text AS STRING, level AS STRING, version AS LONG, mask AS LONG)
    DIM lv AS LONG, v AS LONG, need AS LONG, bits AS STRING
    DIM nData AS LONG, i AS LONG, n AS LONG
    cmInit
    cmQrBuild% = 0: cmgError = "": cmgReady = 0
    lv = cmLevelOf&(level)
    IF lv < 0 THEN cmgError = "the level is L, M, Q or H": EXIT FUNCTION
    IF version < 0 OR version > 40 THEN cmgError = "the version is 1 to 40": EXIT FUNCTION
    IF mask < -1 OR mask > 7 THEN cmgError = "the mask is 0 to 7": EXIT FUNCTION
    FOR v = 1 TO 40
        need = LEN(head) + 4 + cmCountBits(md, v) + cmDataBits(md, LEN(text))
        IF need <= cmDataCodewords(v, lv) * 8 AND v >= version THEN EXIT FOR
    NEXT
    IF v > 40 THEN cmgError = "the text is too long for a QR code at level " + MID$("LMQH", lv + 1, 1): EXIT FUNCTION
    IF version > 0 AND v > version THEN cmgError = "the text is too long for version " + cmN$(version) + " at level " + MID$("LMQH", lv + 1, 1): EXIT FUNCTION
    cmgVersion = v: cmgLevel = lv: cmgSize = v * 4 + 17

    ' the bits: mode, count, text, end, padding
    bits = head + MID$("000100100100", md * 4 + 1, 4) + cmBin$(LEN(text), cmCountBits(md, v)) + cmEncode$(md, text)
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
    cmBuild mask
    cmgReady = -1
    cmQrBuild% = -1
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
    IF cmgQ(y * cmgSize + x) THEN QrDark% = -1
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
    QrText$ = ""
    IF QrMake(text, level) THEN QrText$ = cmLines$(cmSymbol$, cmgSize, cmgSize, style, cmLeast(border, 0))
END FUNCTION

' Draws the QR code of text on the current image (_DEST) at x, y: scale pixels
' for a module, a light border of border modules. ink and paper are the colours
' (black and white in a 32-bit image).
SUB QrDraw (text AS STRING, x AS LONG, y AS LONG, OPTIONAL scale AS LONG = 4, OPTIONAL border AS LONG = 4, OPTIONAL level AS STRING = "M", OPTIONAL ink AS _UNSIGNED LONG = &HFF000000~&, OPTIONAL paper AS _UNSIGNED LONG = &HFFFFFFFF~&)
    DIM s AS STRING, j AS LONG, side AS LONG, sc AS LONG, bo AS LONG
    IF NOT QrMake(text, level) THEN EXIT SUB
    sc = cmLeast(scale, 1): bo = cmLeast(border, 0)
    side = (cmgSize + bo * 2) * sc
    LINE (x, y)-(x + side - 1, y + side - 1), paper, BF
    s = cmSymbol$
    FOR j = 0 TO cmgSize - 1
        cmDrawRow MID$(s, j * (cmgSize + 1) + 1, cmgSize), x + bo * sc, y + (j + bo) * sc, sc, sc, ink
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
    DIM w AS LONG, s AS STRING, px AS STRING, light AS STRING, y AS LONG, sc AS LONG, bo AS LONG
    IF NOT QrMake(text, level) THEN EXIT FUNCTION
    sc = cmLeast(scale, 1): bo = cmLeast(border, 0)
    w = cmPngSize&(cmgSize + bo * 2, sc, 0): IF w = 0 THEN EXIT FUNCTION
    s = cmSymbol$
    light = cmPngRows$("", w, bo, sc, bo * sc)
    px = light
    FOR y = 0 TO cmgSize - 1
        px = px + cmPngRows$(MID$(s, y * (cmgSize + 1) + 1, cmgSize), w, bo, sc, sc)
    NEXT
    QrPng$ = cmPng$(w, w, px + light)
END FUNCTION

' The text of the SVG that QrSaveSvg saves. It can stand in the HTML of a page as
' it is. "" when the text does not fit.
FUNCTION QrSvg$ (text AS STRING, OPTIONAL scale AS LONG = 8, OPTIONAL border AS LONG = 4, OPTIONAL level AS STRING = "M")
    DIM s AS STRING, r AS STRING, y AS LONG, side AS LONG, sc AS LONG, bo AS LONG
    IF NOT QrMake(text, level) THEN EXIT FUNCTION
    sc = cmLeast(scale, 1): bo = cmLeast(border, 0)
    side = cmgSize + bo * 2
    r = cmSvgHead$(CDBL(side) * sc, CDBL(side) * sc, side, side)
    s = cmSymbol$
    FOR y = 0 TO cmgSize - 1
        r = r + cmSvgRow$(MID$(s, y * (cmgSize + 1) + 1, cmgSize), bo, cmN$(y + bo), "1")
    NEXT
    QrSvg$ = r + cmSvgEnd$
END FUNCTION

' The QR code of text as rows of 1 (dark) and 0, each ending in CHR$(10): what
' CodeDraw, CodeSave and the other Code statements take. version (1 to 40), mask (0 to
' 7) and eci are as in QrMake.
FUNCTION QrGrid$ (text AS STRING, OPTIONAL level AS STRING = "M", OPTIONAL version AS LONG = 0, OPTIONAL mask AS LONG = -1, OPTIONAL eci AS LONG = -1)
    QrGrid$ = ""
    IF QrMake(text, level, version, mask, eci) THEN QrGrid$ = cmSymbol$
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
' addon is 2 or 5 more digits that stand right of it, or "".
FUNCTION Ean13Bars$ (digits AS STRING, OPTIONAL addon AS STRING = "")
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
    Ean13Bars$ = cmWithAddOn$(r + "101", addon)
END FUNCTION

' The bars of an EAN-8 code: 67 modules. Give 7 digits or 8.
FUNCTION Ean8Bars$ (digits AS STRING, OPTIONAL addon AS STRING = "")
    DIM d AS STRING, r AS STRING, i AS LONG
    Ean8Bars$ = ""
    d = cmEanDigits$(digits, 8): IF d = "" THEN EXIT FUNCTION
    r = "101"
    FOR i = 1 TO 4: r = r + cmEanDigit$(MID$(d, i, 1), "L"): NEXT
    r = r + "01010"
    FOR i = 5 TO 8: r = r + cmEanDigit$(MID$(d, i, 1), "R"): NEXT
    Ean8Bars$ = cmWithAddOn$(r + "101", addon)
END FUNCTION

' The bars of a UPC-A code: 95 modules. Give 11 digits or 12.
FUNCTION UpcaBars$ (digits AS STRING, OPTIONAL addon AS STRING = "")
    DIM d AS STRING
    UpcaBars$ = ""
    d = cmEanDigits$(digits, 12): IF d = "" THEN EXIT FUNCTION
    UpcaBars$ = Ean13Bars$("0" + d, addon)
END FUNCTION

' The bars of the 2-digit add-on that stands right of an EAN or UPC (the number of a
' magazine): 20 modules.
FUNCTION Ean2Bars$ (digits AS STRING)
    DIM par AS STRING
    Ean2Bars$ = "": cmgError = ""
    IF LEN(digits) <> 2 OR NOT cmAllDigits(digits) THEN cmgError = "give 2 digits": EXIT FUNCTION
    par = MID$("LLLGGLGG", (VAL(digits) MOD 4) * 2 + 1, 2)
    Ean2Bars$ = "1011" + cmEanDigit$(LEFT$(digits, 1), LEFT$(par, 1)) + "01" + cmEanDigit$(RIGHT$(digits, 1), RIGHT$(par, 1))
END FUNCTION

' The bars of the 5-digit add-on (the price of a book): 47 modules.
FUNCTION Ean5Bars$ (digits AS STRING)
    DIM i AS LONG, sum AS LONG, r AS STRING, par AS STRING
    Ean5Bars$ = "": cmgError = ""
    IF LEN(digits) <> 5 OR NOT cmAllDigits(digits) THEN cmgError = "give 5 digits": EXIT FUNCTION
    FOR i = 1 TO 5
        IF i MOD 2 = 1 THEN sum = sum + VAL(MID$(digits, i, 1)) * 3 ELSE sum = sum + VAL(MID$(digits, i, 1)) * 9
    NEXT
    par = cmEan5Sets$(sum MOD 10)
    r = "1011"
    FOR i = 1 TO 5
        IF i > 1 THEN r = r + "01"
        r = r + cmEanDigit$(MID$(digits, i, 1), MID$(par, i, 1))
    NEXT
    Ean5Bars$ = r
END FUNCTION

' The bars of a Code 128 code of text (the characters 32 to 126): letters
' and signs in set B, runs of digits in set C (two digits a symbol), with the
' check symbol and the stop. "" when text has other characters.
FUNCTION Code128Bars$ (text AS STRING)
    Code128Bars$ = cmCode128$(text, 0)
END FUNCTION

' Draws bars (a string of 1 and 0 from Ean13Bars, Code128Bars ...) on the
' current image at x, y: moduleWidth pixels for a module, height pixels high,
' with a light quiet zone of border modules on both sides.
SUB BarDraw (bars AS STRING, x AS LONG, y AS LONG, OPTIONAL moduleWidth AS LONG = 2, OPTIONAL height AS LONG = 60, OPTIONAL border AS LONG = 10, OPTIONAL ink AS _UNSIGNED LONG = &HFF000000~&, OPTIONAL paper AS _UNSIGNED LONG = &HFFFFFFFF~&)
    DIM mw AS LONG, ht AS LONG, bo AS LONG
    IF bars = "" THEN EXIT SUB
    mw = cmLeast(moduleWidth, 1): ht = cmLeast(height, 1): bo = cmLeast(border, 0)
    LINE (x, y)-(x + (LEN(bars) + bo * 2) * mw - 1, y + ht - 1), paper, BF
    cmDrawRow bars, x + bo * mw, y, mw, ht, ink
END SUB

' Saves bars as a PNG picture, black on white.
SUB BarSavePng (file AS STRING, bars AS STRING, OPTIONAL moduleWidth AS LONG = 2, OPTIONAL height AS LONG = 60, OPTIONAL border AS LONG = 10)
    DIM s AS STRING
    s = BarPng$(bars, moduleWidth, height, border)
    IF s <> "" THEN cmWriteFile file, s
END SUB

' The bytes of the PNG that BarSavePng saves, without a file; "" for no bars.
FUNCTION BarPng$ (bars AS STRING, OPTIONAL moduleWidth AS LONG = 2, OPTIONAL height AS LONG = 60, OPTIONAL border AS LONG = 10)
    DIM w AS LONG, mw AS LONG, ht AS LONG, bo AS LONG
    BarPng$ = "": cmgError = ""
    IF bars = "" THEN EXIT FUNCTION
    mw = cmLeast(moduleWidth, 1): ht = cmLeast(height, 1): bo = cmLeast(border, 0)
    w = cmPngSize&(LEN(bars) + bo * 2, mw, ht): IF w = 0 THEN EXIT FUNCTION
    BarPng$ = cmPng$(w, ht, cmPngRows$(bars, w, bo, mw, ht))
END FUNCTION

' Saves bars as an SVG picture: moduleWidth and height in the picture's units.
SUB BarSaveSvg (file AS STRING, bars AS STRING, OPTIONAL moduleWidth AS LONG = 2, OPTIONAL height AS LONG = 60, OPTIONAL border AS LONG = 10)
    DIM s AS STRING
    s = BarSvg$(bars, moduleWidth, height, border)
    IF s <> "" THEN cmWriteFile file, s
END SUB

' The text of the SVG that BarSaveSvg saves; it can stand in the HTML of a page.
FUNCTION BarSvg$ (bars AS STRING, OPTIONAL moduleWidth AS LONG = 2, OPTIONAL height AS LONG = 60, OPTIONAL border AS LONG = 10)
    DIM total AS LONG, mw AS LONG, ht AS LONG, bo AS LONG
    BarSvg$ = "": cmgError = ""
    IF bars = "" THEN EXIT FUNCTION
    mw = cmLeast(moduleWidth, 1): ht = cmLeast(height, 1): bo = cmLeast(border, 0)
    total = LEN(bars) + bo * 2
    BarSvg$ = cmSvgHead$(CDBL(total) * mw, ht, total, ht / mw) + cmSvgRow$(bars, bo, "0", cmN$(ht / mw)) + cmSvgEnd$
END FUNCTION

'-------------------------------------------------------------------------------
' The module's own: QR
'-------------------------------------------------------------------------------

SUB cmInit
    DIM lv AS LONG, v AS LONG, i AS LONG, ec AS STRING, blocks AS STRING, t AS STRING
    STATIC done AS LONG
    IF done THEN EXIT SUB
    done = -1
    ' of versions 1 to 40, for L, M, Q and H: the error correction codewords of a block, two
    ' digits each, then the number of blocks (ISO/IEC 18004 table 9)
    ec = "07101520261820243018202426302224283028282828303026283030303030303030303030303030"
    ec = ec + "10162618241618222226302222242428282626262628282828282828282828282828282828282828"
    ec = ec + "13221826182418222024282624203024282826302830303030283030303030303030303030303030"
    ec = ec + "17282216222826262428242822242430282826283024303030303030303030303030303030303030"
    blocks = "01010101010202020204040404040606060607080809091012121213141516171819192021222425"
    blocks = blocks + "01010102020404040505050809091010111314161717182021232526282931333537384043454749"
    blocks = blocks + "01010202040406060808081012161217161821202323252729343435384043454851535659626568"
    blocks = blocks + "01010204040405060808111116161816192125252534303235374042454851545760636670747781"
    FOR lv = 0 TO 3
        FOR v = 1 TO 40
            i = (lv * 40 + v) * 2 - 1
            cmgEcTable(lv, v) = VAL(MID$(ec, i, 2)): cmgBlockTable(lv, v) = VAL(MID$(blocks, i, 2))
        NEXT
    NEXT
    FOR i = 0 TO 143
        FOR v = 0 TO 7
            IF cmMaskAt%(v, i MOD 12, i \ 12) THEN cmgTurn(i) = cmgTurn(i) + 2 ^ v
        NEXT
    NEXT
    ' Code 128: the 106 symbols and the stop with its last bar
    t = "11011001100110011011001100110011010010011000100100011001000100110010011001000100110001001000110010011001001000"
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
END SUB

' 0 digits, 1 capitals (alphanumeric), 2 bytes
FUNCTION cmMode% (text AS STRING)
    DIM i AS LONG, k AS LONG, md AS LONG
    IF text = "" THEN md = 2
    FOR i = 1 TO LEN(text)
        k = INSTR("0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:", MID$(text, i, 1))
        IF k = 0 THEN md = 2: EXIT FOR
        IF k > 10 THEN md = 1
    NEXT
    cmMode% = md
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
    cmBin$ = RIGHT$("00000000000000000000" + _BIN$(value), bits)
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
    DIM nb AS LONG, ec AS LONG, raw AS LONG, nShort AS LONG, dataN AS LONG, shortLen AS LONG
    DIM b AS LONG, i AS LONG, first AS LONG, n AS LONG, e(0 TO 30) AS LONG
    nb = cmgBlockTable(lv, v): ec = cmgEcTable(lv, v)
    raw = cmRawModules(v) \ 8
    nShort = nb - raw MOD nb: shortLen = raw \ nb - ec ' the later blocks have one more
    dataN = raw - nb * ec
    cmField 8, &H11D
    FOR b = 0 TO nb - 1
        n = shortLen: IF b >= nShort THEN n = n + 1
        cmFieldCheck cmgCw(), first, n, e(), ec, 0
        FOR i = 0 TO shortLen - 1: cmgOut(i * nb + b) = cmgCw(first + i): NEXT
        IF b >= nShort THEN cmgOut(shortLen * nb + b - nShort) = cmgCw(first + shortLen)
        FOR i = 0 TO ec - 1: cmgOut(dataN + i * nb + b) = e(i): NEXT
        first = first + n
    NEXT
END SUB

' The tables of a Galois field of 2 ^ bits numbers.
SUB cmField (bits AS LONG, poly AS LONG)
    DIM i AS LONG, x AS LONG, n AS LONG
    STATIC now1 AS LONG
    IF now1 = poly THEN EXIT SUB
    now1 = poly
    n = 2 ^ bits - 1: x = 1
    FOR i = 0 TO n - 1
        cmgFx(i) = x: cmgFx(i + n) = x: cmgFl(x) = i
        x = x * 2: IF x > n THEN x = x XOR poly
    NEXT
END SUB

' Puts the ec check words of the n words in d, from place first on, in e, in the field of
' cmField; the generator has the roots 2 ^ root to 2 ^ (root + ec - 1).
SUB cmFieldCheck (d() AS LONG, first AS LONG, n AS LONG, e() AS LONG, ec AS LONG, root AS LONG)
    DIM g(0 TO ec) AS LONG, i AS LONG, j AS LONG, f AS LONG
    g(0) = 1
    FOR i = 1 TO ec
        FOR j = i TO 1 STEP -1
            g(j) = g(j) XOR cmgFx(cmgFl(g(j - 1)) + i - 1 + root)
        NEXT
    NEXT
    FOR j = 0 TO ec: g(j) = cmgFl(g(j)): e(j) = 0: NEXT ' the logarithms: no factor is 0
    FOR i = first TO first + n - 1
        f = d(i) XOR e(0)
        IF f THEN
            f = cmgFl(f)
            FOR j = 1 TO ec: e(j - 1) = e(j) XOR cmgFx(f + g(j)): NEXT
        ELSE
            FOR j = 1 TO ec: e(j - 1) = e(j): NEXT
        END IF
    NEXT
END SUB

' Draws the symbol: function patterns, codewords, the best mask (or the one asked for),
' format and version. Until the mask is known every module is a byte that has the module
' under mask 0 in bit 0 to the one under mask 7 in bit 7.
SUB cmBuild (mask AS LONG)
    DIM i AS LONG, best AS LONG, al(0 TO 7) AS LONG, na AS LONG, j AS LONG
    ERASE cmgQ, cmgFn
    FOR i = 0 TO cmgSize - 1
        cmSet 6, i, (i MOD 2 = 0): cmSet i, 6, (i MOD 2 = 0)
    NEXT
    cmFinder 3, 3: cmFinder cmgSize - 4, 3: cmFinder 3, cmgSize - 4
    IF cmgVersion > 1 THEN
        cmCenters cmgVersion, al(), na
        FOR i = 0 TO na - 1
            FOR j = 0 TO na - 1
                IF NOT ((i = 0 AND j = 0) OR (i = 0 AND j = na - 1) OR (i = na - 1 AND j = 0)) THEN cmAlign al(i), al(j)
            NEXT
        NEXT
    END IF
    cmFormat
    cmVersionInfo
    cmPlace
    best = mask: IF mask < 0 THEN best = cmBestMask&
    cmgMask = best
    best = 2 ^ best
    FOR i = 0 TO cmgSize * cmgSize - 1
        IF cmgQ(i) AND best THEN cmgQ(i) = 1 ELSE cmgQ(i) = 0
    NEXT
END SUB

' Sets a function module (x column, y row): dark is -1, 0 or a bit for each mask.
SUB cmSet (x AS LONG, y AS LONG, dark AS LONG)
    cmgQ(y * cmgSize + x) = dark AND 255
    cmgFn(y * cmgSize + x) = 1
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

' The level and the mask, 15 bits in two places.
SUB cmFormat
    DIM bits(0 TO 7) AS LONG, m AS LONG, dat AS LONG, i AS LONG, v AS LONG
    FOR m = 0 TO 7
        dat = VAL(MID$("1032", cmgLevel + 1, 1)) * 8 + m
        bits(m) = cmFormatBits&(dat) XOR &H5412
    NEXT
    FOR i = 0 TO 14
        v = 0
        FOR m = 7 TO 0 STEP -1: v = v * 2 + (bits(m) AND 1): bits(m) = bits(m) \ 2: NEXT
        SELECT CASE i
            CASE 0 TO 5: cmSet 8, i, v
            CASE 6, 7: cmSet 8, i + 1, v
            CASE 8: cmSet 7, 8, v
            CASE ELSE: cmSet 14 - i, 8, v
        END SELECT
        IF i < 8 THEN cmSet cmgSize - 1 - i, 8, v ELSE cmSet 8, cmgSize - 15 + i, v
    NEXT
    cmSet 8, cmgSize - 8, -1
END SUB

' 5 bits with their 10 check bits (BCH).
FUNCTION cmFormatBits& (dat AS LONG)
    DIM remv AS LONG, i AS LONG
    remv = dat
    FOR i = 1 TO 10
        remv = (remv * 2) XOR ((remv \ 512) * &H537)
    NEXT
    cmFormatBits& = (dat * 1024) OR remv
END FUNCTION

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

' Puts the codewords in the zigzag order of the standard, each module with the 8 masks.
SUB cmPlace
    DIM i AS LONG, total AS LONG, rightCol AS LONG, vert AS LONG, x AS LONG, y AS LONG, up AS LONG, p AS LONG, v AS LONG, light AS LONG
    total = (cmRawModules(cmgVersion) \ 8) * 8
    rightCol = cmgSize - 1
    DO WHILE rightCol >= 1
        IF rightCol = 6 THEN rightCol = 5
        up = ((rightCol + 1) AND 2) = 0
        FOR vert = 0 TO cmgSize - 1
            IF up THEN y = cmgSize - 1 - vert ELSE y = vert
            FOR x = rightCol TO rightCol - 1 STEP -1
                p = y * cmgSize + x
                IF cmgFn(p) = 0 THEN
                    IF i MOD 8 = 0 THEN v = 0: IF i < total THEN v = cmgOut(i \ 8)
                    v = v * 2
                    light = cmgTurn((y MOD 12) * 12 + x MOD 12)
                    IF v AND 256 THEN cmgQ(p) = 255 - light ELSE cmgQ(p) = light
                    i = i + 1
                END IF
            NEXT
        NEXT
        rightCol = rightCol - 2
    LOOP
END SUB

' -1 where mask m (0 to 7, as in a QR code) turns the module round.
FUNCTION cmMaskAt% (m AS LONG, x AS LONG, y AS LONG)
    SELECT CASE m
        CASE 0: cmMaskAt% = (x + y) MOD 2 = 0
        CASE 1: cmMaskAt% = y MOD 2 = 0
        CASE 2: cmMaskAt% = x MOD 3 = 0
        CASE 3: cmMaskAt% = (x + y) MOD 3 = 0
        CASE 4: cmMaskAt% = (x \ 3 + y \ 2) MOD 2 = 0
        CASE 5: cmMaskAt% = (x * y) MOD 2 + (x * y) MOD 3 = 0
        CASE 6: cmMaskAt% = ((x * y) MOD 2 + (x * y) MOD 3) MOD 2 = 0
        CASE ELSE: cmMaskAt% = ((x + y) MOD 2 + (x * y) MOD 3) MOD 2 = 0
    END SELECT
END FUNCTION

' The mask with the lowest penalty (rules N1 to N4 of the standard). All eight are counted in
' one go: every module is a byte with a bit for each mask, and points(b) are the points of
' the masks whose bits are in b.
FUNCTION cmBestMask&
    DIM points(0 TO 255) AS LONG, darks(0 TO 255) AS LONG, q(0 TO 200) AS LONG, side AS LONG, x AS LONG, y AS LONG, p AS LONG, m AS LONG, v AS LONG
    DIM a AS LONG, same AS LONG, s1 AS LONG, s2 AS LONG, s3 AS LONG, five AS LONG, before AS LONG, dark2 AS LONG, some2 AS LONG, dark1 AS LONG, some1 AS LONG
    DIM total AS LONG, sum(0 TO 7) AS LONG, dark(0 TO 7) AS LONG, best AS LONG
    FOR x = 0 TO 200: q(x) = 255: NEXT ' dark round the line, which is q(10) and what follows
    FOR side = 0 TO 1
        FOR y = 0 TO cmgSize - 1
            IF side THEN p = y ELSE p = y * cmgSize
            FOR x = 10 TO cmgSize + 9
                q(x) = cmgQ(p)
                IF side THEN p = p + cmgSize ELSE p = p + 1
            NEXT
            same = 0: s1 = 0: s2 = 0: s3 = 0: before = 0: a = 0: dark1 = 0: some1 = 255
            p = (y + 1) * cmgSize
            FOR x = 10 TO cmgSize + 9
                ' N1: a run of 5 gives 3 points, every module more 1
                s3 = s2: s2 = s1: s1 = same
                same = 255 - (a XOR q(x)): IF x = 10 THEN same = 0
                a = q(x)
                five = same AND s1 AND s2 AND s3
                IF five THEN points(five) = points(five) + 1
                v = five AND NOT before: IF v THEN points(v) = points(v) + 2
                before = five
                ' N3: 1011101 with 0000 before or after it
                v = a AND q(x - 2) AND q(x - 3) AND q(x - 4)
                IF v THEN
                    v = v AND q(x - 6) AND NOT (q(x - 1) OR q(x - 5))
                    IF v <> 0 AND x >= 16 THEN
                        m = v AND NOT (q(x - 7) OR q(x - 8) OR q(x - 9) OR q(x - 10)): points(m) = points(m) + 40
                        m = v AND NOT (q(x + 1) OR q(x + 2) OR q(x + 3) OR q(x + 4)): points(m) = points(m) + 40
                    END IF
                END IF
                IF side = 0 THEN
                    darks(a) = darks(a) + 1
                    IF y < cmgSize - 1 THEN ' N2: 2 x 2 modules of one colour
                        dark2 = a AND cmgQ(p): some2 = a OR cmgQ(p): p = p + 1
                        v = (dark1 AND dark2) OR (255 - (some1 OR some2)): points(v) = points(v) + 3
                        dark1 = dark2: some1 = some2
                    END IF
                END IF
            NEXT
        NEXT
    NEXT
    total = cmgSize * cmgSize
    FOR v = 1 TO 255
        IF points(v) > 0 OR darks(v) > 0 THEN
            p = v
            FOR m = 0 TO 7
                IF p AND 1 THEN sum(m) = sum(m) + points(v): dark(m) = dark(m) + darks(v)
                p = p \ 2
            NEXT
        END IF
    NEXT
    FOR m = 0 TO 7
        sum(m) = sum(m) + INT(ABS(dark(m) * 100 / total - 50) / 5) * 10 ' N4
        IF sum(m) < sum(best) THEN best = m
    NEXT
    cmBestMask& = best
END FUNCTION

' The level as a number: 0 L, 1 M, 2 Q, 3 H; -1 for another text.
FUNCTION cmLevelOf& (level AS STRING)
    SELECT CASE UCASE$(level)
        CASE "L": cmLevelOf& = 0
        CASE "M", "": cmLevelOf& = 1
        CASE "Q": cmLevelOf& = 2
        CASE "H": cmLevelOf& = 3
        CASE ELSE: cmLevelOf& = -1
    END SELECT
END FUNCTION

' The bits that say which characters the bytes are (ECI).
FUNCTION cmEciBits$ (eci AS LONG)
    IF eci < 128 THEN
        cmEciBits$ = "0111" + cmBin$(eci, 8)
    ELSEIF eci < 16384 THEN
        cmEciBits$ = "011110" + cmBin$(eci, 14)
    ELSE
        cmEciBits$ = "0111110" + cmBin$(eci, 21)
    END IF
END FUNCTION

' The symbol made last as rows of 1 and 0.
FUNCTION cmSymbol$
    DIM s AS STRING, r AS STRING, x AS LONG, y AS LONG
    r = STRING$(cmgSize + 1, 10)
    FOR y = 0 TO cmgSize - 1
        FOR x = 0 TO cmgSize - 1
            ASC(r, x + 1) = 48 + (cmgQ(y * cmgSize + x) AND 1)
        NEXT
        s = s + r
    NEXT
    cmSymbol$ = s
END FUNCTION

' The columns (and rows) of the centres of the alignment patterns; na is their number.
SUB cmCenters (v AS LONG, al() AS LONG, na AS LONG)
    DIM stp AS LONG, i AS LONG
    na = 0
    IF v < 2 THEN EXIT SUB
    na = v \ 7 + 2
    IF v = 32 THEN stp = 26 ELSE stp = ((v * 4 + na * 2 + 1) \ (na * 2 - 2)) * 2
    al(0) = 6
    FOR i = 1 TO na - 1
        al(na - i) = v * 4 + 10 - (i - 1) * stp
    NEXT
END SUB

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
    DIM p AS LONG
    p = VAL(digit) * 7 + 1
    SELECT CASE set1 ' R is L with 0 and 1 swapped, G is R backwards
        CASE "L": cmEanDigit$ = MID$("0001101001100100100110111101010001101100010101111011101101101110001011", p, 7)
        CASE "R": cmEanDigit$ = MID$("1110010110011011011001000010101110010011101010000100010010010001110100", p, 7)
        CASE ELSE: cmEanDigit$ = MID$("0100111011001100110110100001001110101110010000101001000100010010010111", p, 7)
    END SELECT
END FUNCTION

FUNCTION cmAllDigits% (s AS STRING)
    DIM i AS LONG, a AS LONG
    cmAllDigits% = 0
    IF s = "" THEN EXIT FUNCTION
    FOR i = 1 TO LEN(s)
        a = ASC(s, i)
        IF a < 48 OR a > 57 THEN EXIT FUNCTION
    NEXT
    cmAllDigits% = -1
END FUNCTION

' The days of month m of year y.
FUNCTION cmMonthDays& (y AS LONG, m AS LONG)
    DIM n AS LONG
    n = VAL(MID$("312831303130313130313031", m * 2 - 1, 2))
    IF m = 2 AND ((y MOD 4 = 0 AND y MOD 100 <> 0) OR y MOD 400 = 0) THEN n = 29
    cmMonthDays& = n
END FUNCTION

' The bars of a Code 128 code; with gs1 it starts with FNC1, and CHR$(29) is one too.
FUNCTION cmCode128$ (text AS STRING, gs1 AS LONG)
    DIM i AS LONG, n AS LONG, cur AS LONG, run1 AS LONG, k AS LONG, a AS LONG
    DIM vals(0 TO 300) AS LONG, nv AS LONG, sum AS LONG, r AS STRING
    cmInit
    cmCode128$ = "": cmgError = ""
    n = LEN(text)
    IF n = 0 THEN cmgError = "there is no text": EXIT FUNCTION
    FOR i = 1 TO n
        a = ASC(text, i)
        IF (a < 32 OR a > 126) AND NOT (gs1 AND a = 29) THEN cmgError = "Code 128 here takes the characters 32 to 126 only": EXIT FUNCTION
    NEXT
    i = 1: cur = 0 ' 0 none yet, 1 set B, 2 set C
    IF gs1 THEN ' FNC1 comes first, in the set that the text goes on with
        cur = 1: IF n = 2 OR cmAllDigits(LEFT$(text, 4)) THEN cur = 2
        vals(0) = 103 + cur: vals(1) = 102: nv = 2
    END IF
    DO WHILE i <= n
        IF ASC(text, i) = 29 THEN vals(nv) = 102: nv = nv + 1: i = i + 1: _CONTINUE
        run1 = 0
        DO WHILE i + run1 <= n
            a = ASC(text, i + run1)
            IF a < 48 OR a > 57 THEN EXIT DO
            run1 = run1 + 1
        LOOP
        ' set C pays when the run is long enough: 4 at the start or end, 6 between
        IF run1 >= 2 AND (cur = 2 OR (cur = 0 AND (run1 >= 4 OR run1 = n)) OR (run1 >= 4 AND i + run1 > n) OR run1 >= 6) THEN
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
    cmCode128$ = r + cmgC128(106)
END FUNCTION

' bars with the add-on of 2 or 5 digits after a gap of 9 modules.
FUNCTION cmWithAddOn$ (bars AS STRING, addon AS STRING)
    DIM a AS STRING
    cmWithAddOn$ = ""
    IF addon = "" THEN cmWithAddOn$ = bars: EXIT FUNCTION
    IF LEN(addon) = 2 THEN a = Ean2Bars$(addon) ELSE a = Ean5Bars$(addon)
    IF a = "" THEN cmgError = "an add-on has 2 or 5 digits": EXIT FUNCTION
    cmWithAddOn$ = bars + "000000000" + a
END FUNCTION

' The number sets of a 5-digit add-on, by its check digit.
FUNCTION cmEan5Sets$ (check AS LONG)
    cmEan5Sets$ = MID$("GGLLLGLGLLGLLGLGLLLGLGGLLLLGGLLLLGGLGLGLLGLLGLLGLG", check * 5 + 1, 5)
END FUNCTION

'-------------------------------------------------------------------------------
' The module's own: pictures and files
'-------------------------------------------------------------------------------

' A size as it is used: a scale, module width or height below 1 counts as 1, a border below 0
' as 0, and no size is more than a million.
FUNCTION cmLeast& (v AS LONG, least AS LONG)
    cmLeast& = v
    IF v < least THEN cmLeast& = least
    IF v > 1000000 THEN cmLeast& = 1000000
END FUNCTION

' A number as text; the small whole ones, of which a picture has thousands, are kept.
FUNCTION cmN$ (n AS DOUBLE)
    IF n >= 0 AND n < 1000 AND n = INT(n) THEN
        IF cmgN(n) = "" THEN cmgN(n) = LTRIM$(STR$(n))
        cmN$ = cmgN(n)
    ELSE
        cmN$ = LTRIM$(STR$(n))
    END IF
END FUNCTION

' A code of cols x rows modules as lines of text; one row is bars, 16 half lines high.
FUNCTION cmLines$ (code AS STRING, cols AS LONG, rows AS LONG, style AS STRING, bo AS LONG)
    DIM x AS LONG, y AS LONG, r AS STRING, h AS LONG, st AS STRING, k AS LONG, light AS STRING, upper AS STRING, lower AS STRING
    IF bo > 1000 THEN cmgError = "the border is too wide": EXIT FUNCTION
    st = LCASE$(style)
    light = STRING$(cols + bo * 2, 48)
    h = rows: IF h = 1 THEN h = 16
    FOR y = -bo TO h + bo - 1 STEP 2 + (st = "ascii")
        upper = light: lower = light
        IF y >= 0 AND y < h THEN MID$(upper, bo + 1, cols) = MID$(code, (y MOD rows) * (cols + 1) + 1, cols)
        IF y + 1 >= 0 AND y + 1 < h THEN MID$(lower, bo + 1, cols) = MID$(code, ((y + 1) MOD rows) * (cols + 1) + 1, cols)
        FOR x = 1 TO LEN(light)
            IF st = "ascii" THEN
                IF ASC(upper, x) = 49 THEN r = r + "##" ELSE r = r + "  "
            ELSE
                k = (ASC(upper, x) - 48) * 2 + ASC(lower, x) - 48
                IF st <> "invert" THEN ' the light modules on a dark console, but none past the last row
                    IF y + 1 < h + bo THEN k = 3 - k ELSE k = 2 - k
                END IF
                IF k = 0 THEN r = r + " " ELSE r = r + CHR$(&HE2) + CHR$(&H96) + CHR$(VAL(MID$("132128136", k * 3 - 2, 3)))
            END IF
        NEXT
        r = r + CHR$(10)
    NEXT
    cmLines$ = r
END FUNCTION

' Draws the runs of 1 in a row of modules, each module w x h pixels.
SUB cmDrawRow (bits AS STRING, x AS LONG, y AS LONG, w AS LONG, h AS LONG, ink AS _UNSIGNED LONG)
    DIM a AS LONG, b AS LONG
    a = INSTR(bits, "1")
    DO WHILE a
        b = INSTR(a, bits + "0", "0")
        LINE (x + (a - 1) * w, y)-(x + (b - 1) * w - 1, y + h - 1), ink, BF
        a = INSTR(b, bits, "1")
    LOOP
END SUB

' The start of an SVG picture on white, up to the outlines of its path.
FUNCTION cmSvgHead$ (w AS DOUBLE, h AS DOUBLE, vw AS DOUBLE, vh AS DOUBLE)
    DIM q AS STRING
    q = CHR$(34)
    cmSvgHead$ = "<svg xmlns=" + q + "http://www.w3.org/2000/svg" + q + " width=" + q + cmN$(w) + q + " height=" + q + cmN$(h) + q + " viewBox=" + q + "0 0 " + cmN$(vw) + " " + cmN$(vh) + q + " shape-rendering=" + q + "crispEdges" + q + "><rect width=" + q + "100%" + q + " height=" + q + "100%" + q + " fill=" + q + "#fff" + q + "/><path d=" + q
END FUNCTION

' The outlines of the runs of 1 in a row of modules, at height y and h high.
FUNCTION cmSvgRow$ (bits AS STRING, bo AS LONG, y AS STRING, h AS STRING)
    DIM a AS LONG, b AS LONG, n AS STRING, r AS STRING, s AS STRING
    s = bits + "0"
    a = INSTR(s, "1")
    DO WHILE a
        b = INSTR(a, s, "0")
        n = cmN$(b - a)
        r = r + "M" + cmN$(a - 1 + bo) + " " + y + "h" + n + "v" + h + "h-" + n + "z"
        a = INSTR(b, s, "1")
    LOOP
    cmSvgRow$ = r
END FUNCTION

FUNCTION cmSvgEnd$
    cmSvgEnd$ = CHR$(34) + " fill=" + CHR$(34) + "#000" + CHR$(34) + "/></svg>" + CHR$(10)
END FUNCTION

' Writes text to file, replacing what was there; CodeError when it cannot be written.
SUB cmWriteFile (file AS STRING, text AS STRING)
    DIM f AS LONG, s AS STRING, bad AS LONG
    IF file = "" THEN cmgError = "the file has no name": EXIT SUB
    f = FREEFILE
    TRY
        IF _FILEEXISTS(file) THEN KILL file
        OPEN file FOR BINARY AS #f
        s = text
        PUT #f, , s
        CLOSE #f
    CATCH bad
        cmgError = "cannot write the file " + file
        CLOSE #f
    END TRY
END SUB

' A row of modules as times rows of a PNG that is w pixels wide: filter none, 8 pixels in
' a byte, 1 white. bo modules at the left stay light, a module is sc pixels wide.
FUNCTION cmPngRows$ (bits AS STRING, w AS LONG, bo AS LONG, sc AS LONG, times AS LONG)
    DIM r AS STRING, a AS LONG, b AS LONG, p AS LONG, q AS LONG, i AS LONG, j AS LONG, rows AS STRING
    r = CHR$(0) + STRING$((w + 7) \ 8, 255)
    IF w MOD 8 THEN ASC(r, LEN(r)) = 255 AND NOT (255 \ 2 ^ (w MOD 8))
    a = INSTR(bits, "1")
    DO WHILE a
        b = INSTR(a, bits + "0", "0")
        p = (a - 1 + bo) * sc: q = (b - 1 + bo) * sc - 1 ' the first and the last dark pixel
        i = p \ 8 + 2: j = q \ 8 + 2
        p = 255 \ 2 ^ (p MOD 8): q = 255 AND NOT (127 \ 2 ^ (q MOD 8)) ' their bytes: the dark bits
        IF i = j THEN
            ASC(r, i) = ASC(r, i) AND NOT (p AND q)
        ELSE
            ASC(r, i) = ASC(r, i) AND NOT p
            IF j > i + 1 THEN MID$(r, i + 1, j - i - 1) = STRING$(j - i - 1, 0)
            ASC(r, j) = ASC(r, j) AND NOT q
        END IF
        a = INSTR(b, bits, "1")
    LOOP
    FOR i = 1 TO times: rows = rows + r: NEXT
    cmPngRows$ = rows
END FUNCTION

' The width in pixels of a PNG of n modules of sc pixels, h high (0: as high as wide); 0 and
' CodeError when it would take more than 256 MB of memory.
FUNCTION cmPngSize& (n AS LONG, sc AS LONG, h AS LONG)
    DIM w AS DOUBLE, high AS DOUBLE
    w = CDBL(n) * sc: high = h: IF h = 0 THEN high = w
    IF w * high > 2147483648 THEN cmgError = "the picture would be too large" ELSE cmPngSize& = w
END FUNCTION

' A PNG of w x h black and white pixels; rows are made by cmPngRows.
FUNCTION cmPng$ (w AS LONG, h AS LONG, rows AS STRING)
    cmPng$ = cmPngHead$ + cmChunk$("IHDR", cmBe32$(w) + cmBe32$(h) + CHR$(1) + STRING$(4, 0)) + cmChunk$("IDAT", _DEFLATE$(rows)) + cmChunk$("IEND", "")
END FUNCTION

FUNCTION cmPngHead$
    cmPngHead$ = CHR$(137) + "PNG" + CHR$(13) + CHR$(10) + CHR$(26) + CHR$(10)
END FUNCTION

FUNCTION cmChunk$ (kind AS STRING, content AS STRING)
    cmChunk$ = cmBe32$(LEN(content)) + kind + content + cmBe32$(Hash_Crc32~&(kind + content))
END FUNCTION

FUNCTION cmBe32$ (v AS _UNSIGNED LONG)
    cmBe32$ = CHR$(v \ 16777216) + CHR$((v \ 65536) AND 255) + CHR$((v \ 256) AND 255) + CHR$(v AND 255)
END FUNCTION
