'===============================================================================
' codemark_grids ('$IMPORT:'codemark_grids')
'===============================================================================
' Other codes with rows of modules, for the Code statements of codemark_draw:
'
'   '$IMPORT:'codemark_grids'
'   '$IMPORT:'codemark_draw'
'   CodeSave "part.png", DataMatrixGrid("A-0042")
'   CodeSave "pass.svg", Pdf417Grid("M1LEE/ANN 42")
'
' DataMatrixGrid Gs1DataMatrixGrid Pdf417Grid AztecGrid MicroQrGrid QrPartGrid. A code is a
' string of rows of 1 (dark) and 0, CHR$(10) after each. The module brings codemark_bars and
' codemark.
'
' Names that start with cm are the module's own and may change.
'===============================================================================

'$IMPORT:'codemark_bars'
'$IMPORT:'utf8'

' the places of the bits of a Data Matrix
REDIM SHARED cmgDm(0 TO 0, 0 TO 0) AS LONG

' The Data Matrix (ECC 200) of text, up to 3116 digits or 1555 bytes. shape is "square"
' (10 x 10 to 144 x 144), "rectangle" (8 x 18 to 16 x 48) or a size such as "16x48"
' (rows x columns). Text that is not ASCII is marked as UTF-8.
FUNCTION DataMatrixGrid$ (text AS STRING, OPTIONAL shape AS STRING = "square")
    cmgError = "": DataMatrixGrid$ = ""
    IF text = "" THEN cmgError = "there is no text": EXIT FUNCTION
    IF LEN(text) > 3200 THEN cmgError = "the text is too long for a Data Matrix": EXIT FUNCTION
    DataMatrixGrid$ = cmDataMatrix$(cmDmWords$(text), shape)
END FUNCTION

' The GS1 DataMatrix of text as in Gs1Data; shape as in DataMatrixGrid.
FUNCTION Gs1DataMatrixGrid$ (text AS STRING, OPTIONAL shape AS STRING = "square")
    DIM d AS STRING
    Gs1DataMatrixGrid$ = ""
    d = Gs1Data$(text)
    IF d = "" THEN EXIT FUNCTION
    Gs1DataMatrixGrid$ = cmDataMatrix$(CHR$(232) + cmDmAscii$(d, -1), shape)
END FUNCTION

' The PDF417 code of text, up to about 2700 digits, 1800 letters or 1100 bytes. columns is
' 1 to 30 (0: a shape about three times as wide as high), level the error correction 0 to 8
' (-1: what the standard advises). A row is three modules high.
FUNCTION Pdf417Grid$ (text AS STRING, OPTIONAL columns AS LONG = 0, OPTIONAL level AS LONG = -1)
    DIM cw(0 TO 3000) AS LONG, n AS LONG, lv AS LONG, ec AS LONG, c AS LONG, r AS LONG, i AS LONG, k AS LONG
    DIM best AS DOUBLE, d AS DOUBLE, cols AS LONG, rows AS LONG, t AS LONG, e(0 TO 511) AS LONG, g(0 TO 512) AS LONG, j AS LONG, root AS LONG
    DIM s AS STRING, ln AS STRING, li AS LONG, ri AS LONG
    cmgError = "": Pdf417Grid$ = ""
    IF text = "" THEN cmgError = "there is no text": EXIT FUNCTION
    IF columns < 0 OR columns > 30 THEN cmgError = "a PDF417 code has 1 to 30 columns": EXIT FUNCTION
    IF level < -1 OR level > 8 THEN cmgError = "the level of a PDF417 code is 0 to 8": EXIT FUNCTION
    IF LEN(text) > 2800 THEN cmgError = "the text is too long for a PDF417 code": EXIT FUNCTION
    n = 1
    cmPdfWords text, cw(), n
    lv = level
    IF lv < 0 THEN
        lv = 5
        IF n <= 320 THEN lv = 4
        IF n <= 160 THEN lv = 3
        IF n <= 40 THEN lv = 2
        DO WHILE lv > 0 AND n + 2 ^ (lv + 1) > 928: lv = lv - 1: LOOP
    END IF
    ec = 2 ^ (lv + 1)
    best = 1E+30
    FOR c = 1 TO 30
        r = (n + ec + c - 1) \ c: IF r < 3 THEN r = 3
        IF (columns = 0 OR columns = c) AND r <= 90 AND r * c <= 928 THEN
            d = ABS(LOG((17 * c + 69) / (r * 3) / 3))
            IF d < best THEN best = d: cols = c: rows = r
        END IF
    NEXT
    IF cols = 0 THEN cmgError = "the text is too long for this PDF417 code": EXIT FUNCTION
    t = rows * cols - ec
    FOR i = n TO t - 1: cw(i) = 900: NEXT
    cw(0) = t
    ' Reed-Solomon over the numbers modulo 929
    g(0) = 1: root = 1
    FOR i = 1 TO ec
        root = (root * 3) MOD 929
        FOR j = i TO 1 STEP -1
            g(j) = (g(j) + (929 - root) * g(j - 1)) MOD 929
        NEXT
    NEXT
    FOR i = 0 TO t - 1
        k = (cw(i) + e(0)) MOD 929
        FOR j = 0 TO ec - 2
            e(j) = (e(j + 1) + (929 - k) * g(j + 1)) MOD 929
        NEXT
        e(ec - 1) = ((929 - k) * g(ec)) MOD 929
    NEXT
    FOR i = 0 TO ec - 1: cw(t + i) = (929 - e(i)) MOD 929: NEXT
    FOR r = 0 TO rows - 1
        SELECT CASE r MOD 3
            CASE 0: li = (rows - 1) \ 3: ri = cols - 1
            CASE 1: li = lv * 3 + (rows - 1) MOD 3: ri = (rows - 1) \ 3
            CASE ELSE: li = cols - 1: ri = lv * 3 + (rows - 1) MOD 3
        END SELECT
        ln = "11111111010101000" + cmPdfBar$(r MOD 3, (r \ 3) * 30 + li)
        FOR c = 0 TO cols - 1: ln = ln + cmPdfBar$(r MOD 3, cw(r * cols + c)): NEXT
        ln = ln + cmPdfBar$(r MOD 3, (r \ 3) * 30 + ri) + "111111101000101001" + CHR$(10)
        s = s + ln + ln + ln
    NEXT
    Pdf417Grid$ = s
END FUNCTION

' The Aztec code of text, up to 3800 digits, 3000 letters or 1900 bytes. percent (5 to 90)
' is how much of the code is there to repair damage. It needs no light border.
FUNCTION AztecGrid$ (text AS STRING, OPTIONAL percent AS LONG = 23)
    DIM bits AS STRING, i AS LONG, lay AS LONG, compact AS LONG, total AS LONG, ws AS LONG, stuffed AS STRING, eccBits AS LONG, found AS LONG
    AztecGrid$ = "": cmgError = ""
    IF text = "" THEN cmgError = "there is no text": EXIT FUNCTION
    IF percent < 5 OR percent > 90 THEN cmgError = "the error correction of an Aztec code is 5 to 90 percent": EXIT FUNCTION
    IF LEN(text) > 3900 THEN cmgError = "the text is too long for an Aztec code": EXIT FUNCTION
    bits = cmAztecBits$(text)
    eccBits = LEN(bits) * percent \ 100 + 11
    FOR i = 0 TO 32
        compact = (i <= 3): lay = i: IF compact THEN lay = i + 1
        total = (112 + 16 * lay) * lay: IF compact THEN total = (88 + 16 * lay) * lay
        IF LEN(bits) + eccBits <= total THEN
            ws = 12
            IF lay <= 22 THEN ws = 10
            IF lay <= 8 THEN ws = 8
            IF lay <= 2 THEN ws = 6
            stuffed = cmAztecStuff$(bits, ws)
            IF LEN(stuffed) + eccBits <= total - total MOD ws AND NOT (compact AND LEN(stuffed) > ws * 64) THEN found = -1: EXIT FOR
        END IF
    NEXT
    IF NOT found THEN cmgError = "the text is too long for an Aztec code": EXIT FUNCTION
    AztecGrid$ = cmAztec$(stuffed, compact, lay, total, ws)
END FUNCTION

' The Micro QR code of a short text (up to 35 digits, 21 capitals or 15 bytes): a
' square of 11 to 17 modules with one finder pattern. level is "L", "M" or "Q"; "" takes
' the smallest code. version is 1 to 4 (M1 to M4), 0 for the smallest that fits.
FUNCTION MicroQrGrid$ (text AS STRING, OPTIONAL level AS STRING = "", OPTIONAL version AS LONG = 0)
    DIM v AS LONG, md AS LONG, lv AS LONG, want AS LONG, s AS LONG, need AS LONG, room AS LONG, found AS LONG
    MicroQrGrid$ = "": cmInit
    cmgError = ""
    IF version < 0 OR version > 4 THEN cmgError = "the version of a Micro QR code is 1 to 4": EXIT FUNCTION
    IF LEN(level) > 1 OR INSTR("LMQ", UCASE$(level)) = 0 THEN cmgError = "the level of a Micro QR code is L, M or Q": EXIT FUNCTION
    IF text = "" THEN cmgError = "there is no text": EXIT FUNCTION
    want = -1: IF level <> "" THEN want = INSTR("LMQ", UCASE$(level)) - 1
    md = cmMode(text)
    ' the 8 kinds: M1, M2 L and M, M3 L and M, M4 L, M and Q
    FOR s = 0 TO 7
        v = VAL(MID$("12233444", s + 1, 1)): lv = VAL(MID$("00101012", s + 1, 1))
        IF (version = 0 OR version = v) AND (want = -1 OR want = lv) AND NOT (v = 1 AND want >= 0) THEN
            room = VAL(MID$("020040032084068128112080", s * 3 + 1, 3))
            need = v - 1 + cmMicroCount&(md, v) + cmDataBits(md, LEN(text))
            IF md < v AND NOT (md = 2 AND v < 3) AND need <= room AND LEN(text) < 2 ^ cmMicroCount&(md, v) THEN found = -1: EXIT FOR
        END IF
    NEXT
    IF NOT found THEN cmgError = "the text does not fit in this Micro QR code": EXIT FUNCTION
    MicroQrGrid$ = cmMicro$(text, md, v, s, room)
END FUNCTION

' One of the QR codes that hold a long text together (structured append): part 1 to
' parts (2 to 16). A reader that knows them joins the parts, in any order.
FUNCTION QrPartGrid$ (text AS STRING, part AS LONG, parts AS LONG, OPTIONAL level AS STRING = "M", OPTIONAL version AS LONG = 0)
    DIM i AS LONG, par AS LONG, a AS LONG, b AS LONG, piece AS STRING
    QrPartGrid$ = "": cmgError = "": cmgReady = 0
    IF parts < 2 OR parts > 16 THEN cmgError = "a text is cut into 2 to 16 parts": EXIT FUNCTION
    IF part < 1 OR part > parts THEN cmgError = "the part is 1 to " + cmN$(parts): EXIT FUNCTION
    a = cmCutAt&(text, part - 1, parts): b = cmCutAt&(text, part, parts)
    IF b <= a THEN cmgError = "the text is too short for " + cmN$(parts) + " parts": EXIT FUNCTION
    piece = MID$(text, a + 1, b - a)
    FOR i = 1 TO LEN(text): par = par XOR ASC(text, i): NEXT
    IF cmQrBuild%("0011" + cmBin$(part - 1, 4) + cmBin$(parts - 1, 4) + cmBin$(par, 8), cmMode(piece), piece, level, version, -1) THEN QrPartGrid$ = cmSymbol$
END FUNCTION

'-------------------------------------------------------------------------------
' The module's own: Micro QR and QR codes in parts
'-------------------------------------------------------------------------------

' Bits of the character count in a Micro QR code of version v.
FUNCTION cmMicroCount& (md AS LONG, v AS LONG)
    IF md = 0 THEN cmMicroCount& = v + 2 ELSE cmMicroCount& = v + 1
END FUNCTION

' Makes a Micro QR code: kind is 0 to 7 in the order M1, M2-L, M2-M, M3-L ... M4-Q, room its
' data bits. The modules go in cmgQ, so the QR code made last is gone.
FUNCTION cmMicro$ (text AS STRING, md AS LONG, v AS LONG, kind AS LONG, room AS LONG)
    DIM bits AS STRING, i AS LONG, k AS LONG, n AS LONG, ec AS LONG, d(0 TO 20) AS LONG, e(0 TO 20) AS LONG
    DIM x AS LONG, y AS LONG, col AS LONG, vert AS LONG, up AS LONG, m AS LONG, best AS LONG, bestScore AS LONG, a AS LONG, b AS LONG, fm AS LONG
    IF v > 1 THEN bits = cmBin$(md, v - 1)
    bits = bits + cmBin$(LEN(text), cmMicroCount&(md, v)) + cmEncode$(md, text)
    bits = LEFT$(bits + STRING$(v * 2 + 1, "0"), room)
    IF LEN(bits) MOD 8 THEN bits = LEFT$(bits + STRING$(8 - LEN(bits) MOD 8, "0"), room)
    DO WHILE LEN(bits) + 8 <= room
        IF i MOD 2 = 0 THEN bits = bits + "11101100" ELSE bits = bits + "00010001"
        i = i + 1
    LOOP
    bits = bits + STRING$(room - LEN(bits), "0")
    ec = VAL(MID$("0205060608081014", kind * 2 + 1, 2))
    n = (room + 7) \ 8
    FOR i = 0 TO n - 1 ' the last data codeword of M1 and M3 has 4 bits: the high ones of a byte
        d(i) = VAL("&B" + LEFT$(MID$(bits, i * 8 + 1, 8) + "0000", 8))
    NEXT
    cmField 8, &H11D
    cmFieldCheck d(), 0, n, e(), ec, 0
    FOR k = 0 TO ec - 1: bits = bits + cmBin$(e(k), 8): NEXT

    cmgReady = 0: cmgSize = v * 2 + 9
    ERASE cmgQ, cmgFn
    FOR i = 0 TO cmgSize - 1: cmSet i, 0, (i MOD 2 = 0): cmSet 0, i, (i MOD 2 = 0): NEXT
    cmFinder 3, 3
    FOR i = 1 TO 8: cmSet 8, i, 0: cmSet i, 8, 0: NEXT
    i = 1: up = -1
    FOR col = cmgSize - 1 TO 2 STEP -2
        FOR vert = 0 TO cmgSize - 1
            IF up THEN y = cmgSize - 1 - vert ELSE y = vert
            FOR x = col TO col - 1 STEP -1
                IF cmgFn(y * cmgSize + x) = 0 THEN cmgQ(y * cmgSize + x) = ASC(bits, i) - 48: i = i + 1
            NEXT
        NEXT
        up = NOT up
    NEXT
    bestScore = -1
    FOR m = 0 TO 3 ' the mask that leaves the most dark modules on the two open sides
        k = VAL(MID$("1467", m + 1, 1)): a = 0: b = 0: n = cmgSize - 1
        FOR i = 1 TO n
            a = a + (cmgQ(i * cmgSize + n) XOR -cmMaskAt%(k, n, i))
            b = b + (cmgQ(n * cmgSize + i) XOR -cmMaskAt%(k, i, n))
        NEXT
        IF a <= b THEN a = a * 16 + b ELSE a = b * 16 + a
        IF a > bestScore THEN bestScore = a: best = m
    NEXT
    k = VAL(MID$("1467", best + 1, 1))
    FOR i = 0 TO cmgSize * cmgSize - 1
        IF cmgFn(i) = 0 THEN cmgQ(i) = cmgQ(i) XOR -cmMaskAt%(k, i MOD cmgSize, i \ cmgSize)
    NEXT
    fm = cmFormatBits&(kind * 4 + best) XOR &H4445
    FOR i = 0 TO 7: cmSet 8, i + 1, cmBit(fm, i): NEXT
    FOR i = 8 TO 14: cmSet 15 - i, 8, cmBit(fm, i): NEXT
    cmMicro$ = cmSymbol$
END FUNCTION

' Where part k of parts of a text ends: never inside a UTF-8 character.
FUNCTION cmCutAt& (text AS STRING, k AS LONG, parts AS LONG)
    DIM p AS LONG
    p = CLNG(INT(CDBL(LEN(text)) * k / parts))
    IF p >= LEN(text) THEN cmCutAt& = LEN(text): EXIT FUNCTION
    DO WHILE p > 0
        IF (ASC(text, p + 1) AND 192) <> 128 THEN EXIT DO
        p = p - 1
    LOOP
    cmCutAt& = p
END FUNCTION

'-------------------------------------------------------------------------------
' The module's own: Data Matrix, PDF417 and Aztec
'-------------------------------------------------------------------------------

' The codewords of text for a Data Matrix, the shortest of four ways: ASCII, C40 (capitals),
' Text (small letters) and Base 256 (bytes). Text that is not ASCII starts with ECI 26.
FUNCTION cmDmWords$ (text AS STRING)
    DIM r AS STRING, t AS STRING, i AS LONG, n AS LONG, at AS LONG, head AS STRING
    IF NOT cmIsAscii%(text) THEN
        IF Utf8_IsValid(text) THEN head = CHR$(241) + CHR$(27)
    END IF
    r = cmDmAscii$(text, 0)
    IF head = "" THEN
        IF cmIsAscii%(text) THEN
            t = cmDmC40$(text, 0): IF LEN(t) < LEN(r) THEN r = t
            t = cmDmC40$(text, -1): IF LEN(t) < LEN(r) THEN r = t
        END IF
    END IF
    n = LEN(text)
    IF n + 2 - (n > 249) < LEN(r) AND n <= 1555 THEN
        r = CHR$(231)
        t = text
        IF n <= 249 THEN t = CHR$(n) + t ELSE t = CHR$(n \ 250 + 249) + CHR$(n MOD 250) + t
        FOR i = 1 TO LEN(t)
            at = LEN(head) + 1 + i ' each byte is changed by its place
            r = r + CHR$((ASC(t, i) + (149 * at) MOD 255 + 1) MOD 256)
        NEXT
    END IF
    cmDmWords$ = head + r
END FUNCTION

' ASCII encodation: two digits in a codeword; gs1 makes CHR$(29) the FNC1.
FUNCTION cmDmAscii$ (text AS STRING, gs1 AS LONG)
    DIM i AS LONG, a AS LONG, r AS STRING
    i = 1
    DO WHILE i <= LEN(text)
        a = ASC(text, i)
        IF cmAllDigits(MID$(text, i, 2)) AND i < LEN(text) THEN
            r = r + CHR$(130 + VAL(MID$(text, i, 2))): i = i + 1
        ELSEIF gs1 AND a = 29 THEN
            r = r + CHR$(232)
        ELSEIF a > 127 THEN
            r = r + CHR$(235) + CHR$(a - 127)
        ELSE
            r = r + CHR$(a + 1)
        END IF
        i = i + 1
    LOOP
    cmDmAscii$ = r
END FUNCTION

' C40 encodation, or Text when small: three values in two codewords. What is left over at
' the end is ASCII.
FUNCTION cmDmC40$ (text AS STRING, small AS LONG)
    DIM i AS LONG, a AS LONG, v AS STRING, r AS STRING, last AS LONG, whole AS LONG, w AS LONG, signs AS STRING
    signs = "!" + CHR$(34) + "#$%&'()*+,-./:;<=>?@[\]^_"
    FOR i = 1 TO LEN(text)
        a = ASC(text, i)
        IF small THEN ' the letters change places
            IF a >= 65 AND a <= 90 THEN
                a = a + 32
            ELSEIF a >= 97 AND a <= 122 THEN
                a = a - 32
            END IF
        END IF
        SELECT CASE a
            CASE 32: v = v + CHR$(3)
            CASE 48 TO 57: v = v + CHR$(a - 44)
            CASE 65 TO 90: v = v + CHR$(a - 51)
            CASE 0 TO 31: v = v + CHR$(0) + CHR$(a)
            CASE 96 TO 127: v = v + CHR$(2) + CHR$(a - 96)
            CASE ELSE: v = v + CHR$(1) + CHR$(INSTR(signs, CHR$(a)) - 1)
        END SELECT
        IF LEN(v) MOD 3 = 0 THEN last = i: whole = LEN(v)
    NEXT
    IF small THEN r = CHR$(239) ELSE r = CHR$(230)
    FOR i = 1 TO whole STEP 3
        w = ASC(v, i) * 1600 + ASC(v, i + 1) * 40 + ASC(v, i + 2) + 1
        r = r + CHR$(w \ 256) + CHR$(w AND 255)
    NEXT
    cmDmC40$ = r + CHR$(254) + cmDmAscii$(MID$(text, last + 1), 0)
END FUNCTION

' The modules of a Data Matrix with these codewords.
FUNCTION cmDataMatrix$ (words AS STRING, shape AS STRING)
    DIM t AS STRING, i AS LONG, j AS LONG, k AS LONG, f(0 TO 6) AS LONG, p AS LONG, q AS LONG, found AS LONG, sh AS STRING, s AS STRING
    DIM rows AS LONG, cols AS LONG, dr AS LONG, dc AS LONG, n AS LONG, nb AS LONG, ec AS LONG, m AS LONG, x AS LONG, y AS LONG
    DIM cw(0 TO 2200) AS LONG, d(0 TO 200) AS LONG, e(0 TO 70) AS LONG
    cmDataMatrix$ = ""
    ' rows, columns, rows and columns of a region, data codewords, check codewords, blocks
    t = "10,10,8,8,3,5,1;12,12,10,10,5,7,1;14,14,12,12,8,10,1;16,16,14,14,12,12,1;18,18,16,16,18,14,1;20,20,18,18,22,18,1;22,22,20,20,30,20,1;"
    t = t + "24,24,22,22,36,24,1;26,26,24,24,44,28,1;32,32,14,14,62,36,1;36,36,16,16,86,42,1;40,40,18,18,114,48,1;44,44,20,20,144,56,1;"
    t = t + "48,48,22,22,174,68,1;52,52,24,24,204,84,2;64,64,14,14,280,112,2;72,72,16,16,368,144,4;80,80,18,18,456,192,4;88,88,20,20,576,224,4;"
    t = t + "96,96,22,22,696,272,4;104,104,24,24,816,336,6;120,120,18,18,1050,408,6;132,132,20,20,1304,496,8;144,144,22,22,1558,620,10;"
    t = t + "8,18,6,16,5,7,1;8,32,6,14,10,11,1;12,26,10,24,16,14,1;12,36,10,16,22,18,1;16,36,14,16,32,24,1;16,48,14,22,49,28,1;"
    sh = LCASE$(shape): IF sh = "" THEN sh = "square"
    p = 1
    DO WHILE p < LEN(t)
        FOR i = 0 TO 6
            f(i) = VAL(MID$(t, p, 6))
            q = INSTR(p, t, ","): k = INSTR(p, t, ";")
            IF q = 0 OR k < q THEN q = k
            p = q + 1
        NEXT
        j = (sh = cmN$(f(0)) + "x" + cmN$(f(1)))
        IF j OR (sh = "square" AND f(0) = f(1)) OR (sh = "rectangle" AND f(0) <> f(1)) THEN
            found = -1
            IF LEN(words) <= f(4) THEN found = 1: EXIT DO
        END IF
    LOOP
    IF found = 0 THEN cmgError = "the shape is square, rectangle or a size as 16x48": EXIT FUNCTION
    IF found < 0 THEN cmgError = "the text is too long for this Data Matrix": EXIT FUNCTION
    rows = f(0): cols = f(1): n = f(4): nb = f(6): ec = f(5) \ nb
    FOR i = 0 TO LEN(words) - 1: cw(i) = ASC(words, i + 1): NEXT
    FOR i = LEN(words) TO n - 1
        cw(i) = 129
        IF i > LEN(words) THEN cw(i) = 129 + (149 * (i + 1)) MOD 253 + 1: IF cw(i) > 254 THEN cw(i) = cw(i) - 254
    NEXT
    cmField 8, &H12D
    FOR j = 0 TO nb - 1
        k = 0
        FOR i = j TO n - 1 STEP nb: d(k) = cw(i): k = k + 1: NEXT
        cmFieldCheck d(), 0, k, e(), ec, 1
        FOR i = 0 TO ec - 1: cw(n + i * nb + j) = e(i): NEXT
    NEXT
    ' where each bit of the codewords goes, without the borders of the regions
    dr = (rows \ (f(2) + 2)) * f(2): dc = (cols \ (f(3) + 2)) * f(3)
    REDIM cmgDm(0 TO dr - 1, 0 TO dc - 1) AS LONG
    cmDmPlace dr, dc
    s = ""
    FOR y = 0 TO rows - 1
        FOR x = 0 TO cols - 1
            i = y MOD (f(2) + 2): j = x MOD (f(3) + 2)
            IF j = 0 OR i = f(2) + 1 THEN ' the solid L
                m = 1
            ELSEIF i = 0 THEN ' the dotted sides
                m = 1 - (j MOD 2)
            ELSEIF j = f(3) + 1 THEN
                m = i MOD 2
            ELSE
                k = cmgDm((y \ (f(2) + 2)) * f(2) + i - 1, (x \ (f(3) + 2)) * f(3) + j - 1)
                IF k < 10 THEN m = k - 1 ELSE m = (cw(k \ 10 - 1) \ 2 ^ (8 - k MOD 10)) AND 1
            END IF
            s = s + CHR$(48 + m)
        NEXT
        s = s + CHR$(10)
    NEXT
    cmDataMatrix$ = s
END FUNCTION

' Fills cmgDm: codeword (from 1) * 10 + bit (1 the highest, to 8), or 1 light and 2 dark
' for the corner that is left (ISO/IEC 16022 annex F).
SUB cmDmPlace (nr AS LONG, nc AS LONG)
    DIM r AS LONG, c AS LONG, ch AS LONG
    ch = 1: r = 4: c = 0
    DO
        IF r = nr AND c = 0 THEN
            cmDmBits nr, nc, ch, nr - 1, 0, nr - 1, 1, nr - 1, 2, 0, nc - 2, 0, nc - 1, 1, nc - 1, 2, nc - 1, 3, nc - 1
        END IF
        IF r = nr - 2 AND c = 0 AND nc MOD 4 <> 0 THEN
            cmDmBits nr, nc, ch, nr - 3, 0, nr - 2, 0, nr - 1, 0, 0, nc - 4, 0, nc - 3, 0, nc - 2, 0, nc - 1, 1, nc - 1
        END IF
        IF r = nr - 2 AND c = 0 AND nc MOD 8 = 4 THEN
            cmDmBits nr, nc, ch, nr - 3, 0, nr - 2, 0, nr - 1, 0, 0, nc - 2, 0, nc - 1, 1, nc - 1, 2, nc - 1, 3, nc - 1
        END IF
        IF r = nr + 4 AND c = 2 AND nc MOD 8 = 0 THEN
            cmDmBits nr, nc, ch, nr - 1, 0, nr - 1, nc - 1, 0, nc - 3, 0, nc - 2, 0, nc - 1, 1, nc - 3, 1, nc - 2, 1, nc - 1
        END IF
        DO
            IF r < nr AND c >= 0 THEN IF cmgDm(r, c) = 0 THEN cmDmBits nr, nc, ch, r - 2, c - 2, r - 2, c - 1, r - 1, c - 2, r - 1, c - 1, r - 1, c, r, c - 2, r, c - 1, r, c
            r = r - 2: c = c + 2
        LOOP WHILE r >= 0 AND c < nc
        r = r + 1: c = c + 3
        DO
            IF r >= 0 AND c < nc THEN IF cmgDm(r, c) = 0 THEN cmDmBits nr, nc, ch, r - 2, c - 2, r - 2, c - 1, r - 1, c - 2, r - 1, c - 1, r - 1, c, r, c - 2, r, c - 1, r, c
            r = r + 2: c = c - 2
        LOOP WHILE r < nr AND c >= 0
        r = r + 3: c = c + 1
    LOOP WHILE r < nr OR c < nc
    IF cmgDm(nr - 1, nc - 1) = 0 THEN
        cmgDm(nr - 1, nc - 1) = 2: cmgDm(nr - 2, nc - 2) = 2
        cmgDm(nr - 1, nc - 2) = 1: cmgDm(nr - 2, nc - 1) = 1
    END IF
END SUB

' The eight bits of a codeword at these rows and columns; past an edge they go on at the
' other side.
SUB cmDmBits (nr AS LONG, nc AS LONG, ch AS LONG, r1 AS LONG, c1 AS LONG, r2 AS LONG, c2 AS LONG, r3 AS LONG, c3 AS LONG, r4 AS LONG, c4 AS LONG, r5 AS LONG, c5 AS LONG, r6 AS LONG, c6 AS LONG, r7 AS LONG, c7 AS LONG, r8 AS LONG, c8 AS LONG)
    cmDmBit nr, nc, ch, r1, c1, 1
    cmDmBit nr, nc, ch, r2, c2, 2
    cmDmBit nr, nc, ch, r3, c3, 3
    cmDmBit nr, nc, ch, r4, c4, 4
    cmDmBit nr, nc, ch, r5, c5, 5
    cmDmBit nr, nc, ch, r6, c6, 6
    cmDmBit nr, nc, ch, r7, c7, 7
    cmDmBit nr, nc, ch, r8, c8, 8
    ch = ch + 1
END SUB

SUB cmDmBit (nr AS LONG, nc AS LONG, ch AS LONG, row0 AS LONG, col0 AS LONG, b AS LONG)
    DIM r AS LONG, c AS LONG
    r = row0: c = col0
    IF r < 0 THEN r = r + nr: c = c + 4 - (nr + 4) MOD 8
    IF c < 0 THEN c = c + nc: r = r + 4 - (nc + 4) MOD 8
    IF r >= nr THEN r = r - nr
    cmgDm(r, c) = ch * 10 + b
END SUB

' Adds the codewords of text to cw() from place n on: digits, letters or bytes, whichever
' suits each piece.
SUB cmPdfWords (text AS STRING, cw() AS LONG, n AS LONG)
    DIM i AS LONG, j AS LONG, k AS LONG, first AS LONG
    IF NOT cmIsAscii%(text) THEN IF Utf8_IsValid(text) THEN cw(n) = 927: cw(n + 1) = 26: n = n + 2
    first = -1: i = 1
    DO WHILE i <= LEN(text) AND n < 2000
        j = cmRunOf&(text, i, 0)
        IF j >= 13 OR (i = 1 AND j = LEN(text) AND j >= 8) THEN
            cw(n) = 902: n = n + 1: first = 0
            FOR k = i TO i + j - 1 STEP 44
                IF n < 2000 THEN cmPdfDigits MID$(text, k, cmSmaller&(44, i + j - k)), cw(), n
            NEXT
            i = i + j
        ELSE
            j = cmRunOf&(text, i, 1)
            IF j >= 5 OR (i = 1 AND j = LEN(text)) THEN
                IF NOT first THEN cw(n) = 900: n = n + 1
                first = 0
                cmPdfText MID$(text, i, j), cw(), n
                i = i + j
            ELSE
                ' bytes, until five letters or thirteen digits come
                k = i
                DO WHILE k <= LEN(text)
                    IF k > i THEN IF cmRunOf&(text, k, 1) >= 5 THEN EXIT DO
                    k = k + 1
                LOOP
                first = 0
                cmPdfBytes MID$(text, i, k - i), cw(), n
                i = k
            END IF
        END IF
    LOOP
END SUB

' How many digits (kind 0) stand at place p, or characters that PDF417 has as text (kind 1)
' before a run of 13 digits.
FUNCTION cmRunOf& (text AS STRING, p AS LONG, kind AS LONG)
    DIM i AS LONG, a AS LONG, d AS LONG
    i = p
    DO WHILE i <= LEN(text)
        a = ASC(text, i)
        IF a >= 48 AND a <= 57 THEN d = d + 1 ELSE d = 0
        IF kind = 0 AND d = 0 THEN EXIT DO
        IF kind = 1 THEN
            IF d = 13 THEN i = i - 12: EXIT DO
            IF (a < 32 AND a <> 9 AND a <> 10 AND a <> 13) OR a > 126 THEN EXIT DO
        END IF
        i = i + 1
    LOOP
    cmRunOf& = i - p
END FUNCTION

' Up to 44 digits, with a 1 before them, as a number of base 900.
SUB cmPdfDigits (digits AS STRING, cw() AS LONG, n AS LONG)
    DIM s AS STRING, q AS STRING, i AS LONG, r AS LONG, w(0 TO 20) AS LONG, k AS LONG
    s = "1" + digits
    DO WHILE s <> ""
        q = "": r = 0
        FOR i = 1 TO LEN(s)
            r = r * 10 + ASC(s, i) - 48
            IF q <> "" OR r >= 900 THEN q = q + CHR$(48 + r \ 900)
            r = r MOD 900
        NEXT
        w(k) = r: k = k + 1: s = q
    LOOP
    FOR i = k - 1 TO 0 STEP -1: cw(n) = w(i): n = n + 1: NEXT
END SUB

SUB cmPdfBytes (b AS STRING, cw() AS LONG, n AS LONG)
    DIM i AS LONG, k AS LONG, v AS _INTEGER64
    IF LEN(b) MOD 6 = 0 THEN cw(n) = 924 ELSE cw(n) = 901
    n = n + 1: i = 1
    DO WHILE i + 5 <= LEN(b) AND n < 2000 ' six bytes are five codewords
        v = 0
        FOR k = 0 TO 5: v = v * 256 + ASC(b, i + k): NEXT
        FOR k = 4 TO 0 STEP -1: cw(n + k) = v MOD 900: v = v \ 900: NEXT
        n = n + 5: i = i + 6
    LOOP
    DO WHILE i <= LEN(b) AND n < 2000: cw(n) = ASC(b, i): n = n + 1: i = i + 1: LOOP
END SUB

' Text compaction: four sets of 30 characters, two characters in a codeword.
SUB cmPdfText (t AS STRING, cw() AS LONG, n AS LONG)
    DIM i AS LONG, c AS STRING, v AS STRING, set1 AS LONG, k(0 TO 3) AS LONG, m AS STRING, p AS STRING, nextTo AS LONG, j AS LONG
    m = "0123456789&" + CHR$(13) + CHR$(9) + ",:#-.$/+%*=^"
    p = ";<>@[\]_`~!" + CHR$(13) + CHR$(9) + ",:" + CHR$(10) + "-.$/" + CHR$(34) + "|*()?{}'"
    FOR i = 1 TO LEN(t)
        c = MID$(t, i, 1)
        FOR j = 0 TO 3: k(j) = -1: NEXT
        IF c = " " THEN
            k(0) = 26: k(1) = 26: k(2) = 26
        ELSEIF c >= "A" AND c <= "Z" THEN
            k(0) = ASC(c) - 65
        ELSEIF c >= "a" AND c <= "z" THEN
            k(1) = ASC(c) - 97
        ELSE
            k(2) = INSTR(m, c) - 1: k(3) = INSTR(p, c) - 1
        END IF
        IF k(set1) < 0 THEN
            nextTo = -1
            IF i < LEN(t) THEN IF INSTR(p, MID$(t, i + 1, 1)) THEN nextTo = 3
            IF set1 = 1 AND k(0) >= 0 THEN
                v = v + CHR$(27) + CHR$(k(0)): _CONTINUE ' one capital
            ELSEIF k(1) >= 0 THEN
                v = v + CHR$(27): set1 = 1
            ELSEIF k(0) >= 0 THEN
                v = v + CHR$(28): set1 = 0
            ELSEIF k(2) >= 0 AND NOT (k(3) >= 0 AND nextTo < 0) THEN
                v = v + CHR$(28): set1 = 2
            ELSE
                v = v + CHR$(29) + CHR$(k(3)): _CONTINUE ' one sign
            END IF
        END IF
        v = v + CHR$(k(set1))
    NEXT
    IF LEN(v) MOD 2 THEN v = v + CHR$(29)
    FOR i = 1 TO LEN(v) STEP 2
        IF n < 2000 THEN cw(n) = ASC(v, i) * 30 + ASC(v, i + 1): n = n + 1
    NEXT
END SUB

' The bits of text for an Aztec code. It has five sets of characters (0 upper, 1 lower,
' 2 mixed, 3 punctuation, 4 digits); the shortest way to be in each is kept.
FUNCTION cmAztecBits$ (text AS STRING)
    DIM b(0 TO 4) AS STRING, w(0 TO 4) AS STRING, go(0 TO 4, 0 TO 4) AS STRING, i AS LONG, j AS LONG, s AS LONG, t AS LONG, c AS STRING, a AS LONG
    DIM m AS STRING, p AS STRING, code(0 TO 4) AS LONG, best AS STRING, try1 AS STRING, have AS LONG, bytes AS STRING, pre AS STRING, size1 AS LONG
    go(0, 1) = "11100": go(0, 2) = "11101": go(0, 3) = "1110111110": go(0, 4) = "11110"
    go(1, 0) = "111101110": go(1, 2) = "11101": go(1, 3) = "1110111110": go(1, 4) = "11110"
    go(2, 0) = "11101": go(2, 1) = "11100": go(2, 3) = "11110": go(2, 4) = "1110111110"
    go(3, 0) = "11111": go(3, 1) = "1111111100": go(3, 2) = "1111111101": go(3, 4) = "1111111110"
    go(4, 0) = "1110": go(4, 1) = "111011100": go(4, 2) = "111011101": go(4, 3) = "11101110111110"
    FOR i = 1 TO 13: m = m + CHR$(i): NEXT
    FOR i = 27 TO 31: m = m + CHR$(i): NEXT
    m = m + "@\^_`|~" + CHR$(127)
    p = "!" + CHR$(34) + "#$%&'()*+,-./:;<=>?[]{}"
    IF NOT cmIsAscii%(text) THEN IF Utf8_IsValid(text) THEN pre = "0000000000" + "010" + "0100" + "1000" ' ECI 26
    b(0) = pre
    FOR s = 1 TO 4: b(s) = pre + go(0, s): NEXT
    i = 1
    DO WHILE i <= LEN(text)
        c = MID$(text, i, 1): a = ASC(c)
        IF a > 127 OR a = 0 OR (a > 13 AND a < 27) THEN
            ' bytes, up to 2078 in one go; one or two other characters between do not end them
            j = i: have = i
            DO WHILE j <= LEN(text) AND j - i < 2070
                a = ASC(text, j)
                IF a > 127 OR a = 0 OR (a > 13 AND a < 27) THEN have = j ELSE IF j - have > 2 THEN EXIT DO
                j = j + 1
            LOOP
            bytes = ""
            size1 = have - i + 1
            FOR j = i TO have: bytes = bytes + cmBin$(ASC(text, j), 8): NEXT
            IF size1 < 32 THEN bytes = "11111" + cmBin$(size1, 5) + bytes ELSE bytes = "1111100000" + cmBin$(size1 - 31, 11) + bytes
            FOR t = 0 TO 2: w(t) = b(t) + bytes: NEXT
            w(3) = w(2) + go(2, 3): w(4) = w(0) + go(0, 4)
            i = have + 1
        ELSE
            FOR t = 0 TO 4: code(t) = -1: NEXT
            IF c = " " THEN
                code(0) = 1: code(1) = 1: code(2) = 1: code(4) = 1
            ELSEIF a >= 65 AND a <= 90 THEN
                code(0) = a - 63
            ELSEIF a >= 97 AND a <= 122 THEN
                code(1) = a - 95
            ELSEIF a >= 48 AND a <= 57 THEN
                code(4) = a - 46
            ELSE
                IF INSTR(m, c) THEN code(2) = INSTR(m, c) + 1
                IF INSTR(p, c) THEN code(3) = INSTR(p, c) + 5
                IF a = 13 THEN code(3) = 1
                IF c = "," THEN code(4) = 12
                IF c = "." THEN code(4) = 13
            END IF
            FOR t = 0 TO 4
                best = "": have = 0
                IF code(t) >= 0 THEN ' it is in this set
                    best = b(t) + cmBin$(code(t), 5 + (t = 4)): have = -1
                END IF
                IF t <> 3 AND code(3) >= 0 THEN ' a shift to one sign
                    try1 = b(t) + STRING$(5 + (t = 4), "0") + cmBin$(code(3), 5)
                    IF NOT have OR LEN(try1) < LEN(best) THEN best = try1: have = -1
                END IF
                IF (t = 1 OR t = 4) AND code(0) >= 0 THEN ' a shift to one capital
                    IF t = 1 THEN try1 = b(1) + "11100" ELSE try1 = b(4) + "1111"
                    try1 = try1 + cmBin$(code(0), 5)
                    IF NOT have OR LEN(try1) < LEN(best) THEN best = try1: have = -1
                END IF
                IF have THEN w(t) = best ELSE w(t) = ""
            NEXT
            i = i + 1
        END IF
        FOR t = 0 TO 4 ' the best way into each set from the others
            b(t) = w(t)
            FOR s = 0 TO 4
                IF s <> t AND w(s) <> "" THEN IF b(t) = "" OR LEN(w(s)) + LEN(go(s, t)) < LEN(b(t)) THEN b(t) = w(s) + go(s, t)
            NEXT
        NEXT
    LOOP
    best = b(0)
    FOR t = 1 TO 4
        IF LEN(b(t)) < LEN(best) THEN best = b(t)
    NEXT
    cmAztecBits$ = best
END FUNCTION

' The bits in words of ws bits, none of them all 0 or all 1.
FUNCTION cmAztecStuff$ (bits AS STRING, ws AS LONG)
    DIM i AS LONG, w AS STRING, r AS STRING
    i = 1
    DO WHILE i <= LEN(bits)
        w = MID$(bits, i, ws)
        w = w + STRING$(ws - LEN(w), "1")
        IF LEFT$(w, ws - 1) = STRING$(ws - 1, "1") THEN
            w = LEFT$(w, ws - 1) + "0": i = i - 1
        ELSEIF LEFT$(w, ws - 1) = STRING$(ws - 1, "0") THEN
            w = LEFT$(w, ws - 1) + "1": i = i - 1
        END IF
        r = r + w: i = i + ws
    LOOP
    cmAztecStuff$ = r
END FUNCTION

' bits with check words of ws bits after them, total bits in all.
FUNCTION cmAztecCheck$ (bits AS STRING, total AS LONG, ws AS LONG)
    DIM n AS LONG, ec AS LONG, i AS LONG, r AS STRING
    n = LEN(bits) \ ws: ec = total \ ws - n
    DIM d(0 TO n) AS LONG, e(0 TO ec) AS LONG
    SELECT CASE ws
        CASE 4: cmField 4, &H13
        CASE 6: cmField 6, &H43
        CASE 8: cmField 8, &H12D
        CASE 10: cmField 10, &H409
        CASE ELSE: cmField 12, &H1069
    END SELECT
    FOR i = 0 TO n - 1: d(i) = VAL("&B" + MID$(bits, i * ws + 1, ws)): NEXT
    cmFieldCheck d(), 0, n, e(), ec, 1
    r = STRING$(total MOD ws, "0") + bits
    FOR i = 0 TO ec - 1: r = r + cmBin$(e(i), ws): NEXT
    cmAztecCheck$ = r
END FUNCTION

' The modules of an Aztec code of lay layers.
FUNCTION cmAztec$ (stuffed AS STRING, compact AS LONG, lay AS LONG, total AS LONG, ws AS LONG)
    DIM bits AS STRING, md AS STRING, n AS LONG, i AS LONG, j AS LONG, k AS LONG, size1 AS LONG, half AS LONG, mid1 AS LONG, side AS LONG, o AS LONG, p AS LONG, s AS STRING, ring AS LONG
    bits = cmAztecCheck$(stuffed, total, ws)
    n = LEN(stuffed) \ ws
    IF compact THEN
        md = cmAztecCheck$(cmBin$(lay - 1, 2) + cmBin$(n - 1, 6), 28, 4)
        size1 = 11 + lay * 4: side = size1
    ELSE
        md = cmAztecCheck$(cmBin$(lay - 1, 5) + cmBin$(n - 1, 11), 40, 4)
        size1 = 14 + lay * 4: side = size1 + 1 + 2 * ((size1 \ 2 - 1) \ 15)
    END IF
    DIM at(0 TO size1) AS LONG
    half = size1 \ 2: mid1 = side \ 2
    IF compact THEN
        FOR i = 0 TO size1 - 1: at(i) = i: NEXT
    ELSE ' the lines of the reference grid are left free
        FOR i = 0 TO half - 1
            at(half - i - 1) = mid1 - i - i \ 15 - 1
            at(half + i) = mid1 + i + i \ 15 + 1
        NEXT
    END IF
    s = STRING$(side * (side + 1), 48)
    FOR i = 0 TO side - 1: ASC(s, i * (side + 1) + side + 1) = 10: NEXT
    o = 1
    FOR i = 0 TO lay - 1
        IF compact THEN n = (lay - i) * 4 + 9 ELSE n = (lay - i) * 4 + 12
        FOR j = 0 TO n - 1
            FOR k = 0 TO 1
                p = o + j * 2 + k
                IF MID$(bits, p, 1) = "1" THEN cmDark s, side, at(i * 2 + k), at(i * 2 + j)
                IF MID$(bits, p + n * 2, 1) = "1" THEN cmDark s, side, at(i * 2 + j), at(size1 - 1 - i * 2 - k)
                IF MID$(bits, p + n * 4, 1) = "1" THEN cmDark s, side, at(size1 - 1 - i * 2 - k), at(size1 - 1 - i * 2 - j)
                IF MID$(bits, p + n * 6, 1) = "1" THEN cmDark s, side, at(size1 - 1 - i * 2 - j), at(i * 2 + k)
            NEXT
        NEXT
        o = o + n * 8
    NEXT
    ' the mode message round the middle, and the rings
    IF compact THEN n = 7: ring = 5 ELSE n = 10: ring = 7
    FOR i = 0 TO n - 1
        IF compact THEN p = mid1 - 3 + i ELSE p = mid1 - 5 + i + i \ 5
        IF MID$(md, i + 1, 1) = "1" THEN cmDark s, side, p, mid1 - ring
        IF MID$(md, i + n + 1, 1) = "1" THEN cmDark s, side, mid1 + ring, p
        IF MID$(md, n * 3 - i, 1) = "1" THEN cmDark s, side, p, mid1 + ring
        IF MID$(md, n * 4 - i, 1) = "1" THEN cmDark s, side, mid1 - ring, p
    NEXT
    FOR i = 0 TO ring - 1 STEP 2
        FOR j = mid1 - i TO mid1 + i
            cmDark s, side, j, mid1 - i: cmDark s, side, j, mid1 + i
            cmDark s, side, mid1 - i, j: cmDark s, side, mid1 + i, j
        NEXT
    NEXT
    cmDark s, side, mid1 - ring, mid1 - ring: cmDark s, side, mid1 - ring + 1, mid1 - ring: cmDark s, side, mid1 - ring, mid1 - ring + 1
    cmDark s, side, mid1 + ring, mid1 - ring: cmDark s, side, mid1 + ring, mid1 - ring + 1: cmDark s, side, mid1 + ring, mid1 + ring - 1
    IF NOT compact THEN
        j = 0
        FOR i = 0 TO half - 2 STEP 15
            FOR k = (mid1 AND 1) TO side - 1 STEP 2
                cmDark s, side, mid1 - j, k: cmDark s, side, mid1 + j, k
                cmDark s, side, k, mid1 - j: cmDark s, side, k, mid1 + j
            NEXT
            j = j + 16
        NEXT
    END IF
    cmAztec$ = s
END FUNCTION

SUB cmDark (s AS STRING, side AS LONG, x AS LONG, y AS LONG)
    ASC(s, y * (side + 1) + x + 1) = 49
END SUB

' The 17 modules of a PDF417 codeword in one of the three clusters. The first module is dark and
' the last light; the 15 between are 5 bits in each of three characters, 0 (0) to O (31).
FUNCTION cmPdfBar$ (cluster AS LONG, word AS LONG)
    DIM p AS LONG, i AS LONG, r AS STRING
    STATIC t AS STRING
    IF t = "" THEN
        t = t + "JG0M;HNENJC@M9LNDOE30JAHE1@:10E0H:0@EG0JKHM=NEC@JILM<O;30EAH;1@;G0EKHJMN;C@EILJLO;AHEHN;KHEMN;ILELO;MNNGMJ;@M5LNBODC0J9H"
        t = t + "M4NDA@J8L910D@HJ8>90@D@<908DK@J=LM6O9C0DIHJ<N9A@DHLJ<?9@HDH>9K@DMLJ>O9IHDLN9HLDL?9MLDNO9LN9L?D;0J5HM2ND9@J4LM2?8A0D8HJ4>"
        t = t + "8@@D8<8@88@48K0D=HJ6N8I@D<LJ6?8HHD<>8H<8H68MHD>N8LLD>?8L>8NND5@J2LM1?890D4HJ2>88@D4<J27888D46884D438=@D6LJ3?8<HD6>8<<D67"
        t = t + "8<68<3D7?8>7850D2HJ1>84@D2<J17848D26844D2384286H86<86682@J0GD16D13821I;@LELN:OBC0I9HLDNBA@I8LLD?510B@H50@BK@I=LLFO5C0BIH"
        t = t + "I<N5A@BHL5@H5@<5K@BMLI>O5IHBLN5HL5H>5MLBNO5LN5NOK;0MEHNJNK9@MDLNJ?FA0K8HMD>F@@K8<MD7F@8K86B;0I5HLBNFK0B9@I4LLB?FI@K<LMF?"
        t = t + "=A04@@B8<I47=@@FH<=@84K0B=HI6N=K04I@B<LI6?=I@FLLK>?=HH4H<=H<4MHB>N=MH4LLB>?=LLFN?=L>4NN=NN4N?=N?K5@MBLNI?F90K4HMB>F8@K4<"
        t = t + "MB7F88K46F84F82B5@I2LLA?F=@B4HI2><I048@K6>I27<H@488B46<H8F<6B434824=@B6LI3?<M@4<HB6><LHF>>B67<L<4<64<34>LB7?<NL4>><N>4>7"
        t = t + "<N7<O?F50K2HMA>F4@K2<MA7F48K26F44K23F42F41450B2HI1><=044@B2<I17<<@F6<K37<<8444B23<<4F63<<246HB3><>H46<B37<><F77<>6463<>3"
        t = t + "<?><?7F2@K1<M@GF28K16F24K13F22F2142@B1<I0G<6@428B16<68F36B13<64422<6242143<<7<<76<73K0FK0CF11B0F414<34<32<31A;0HEHL:NA9@"
        t = t + "HDL2A0A8HHD>2@@A8<2@82@42K0A=HHFN2I@A<LHF?2HHA<>2H<2H62MHA>N2LLA>?2L>2NN2N?IE@LJLN=?C90IDHLJ>C8@ID<LJ7C88ID6C84ID3A5@HBL"
        t = t + "L9?C=@A4HHB>6I028@IF>HB76H@C<<A466H82846H42=@A6LHC?6M@2<HIG?6LHC>>A676L<2<66L62>LA7?6NL2>>6N>2>72??6O?KE0MJHNM>KD@MJ<NM7"
        t = t + "KD8MJ6KD4MJ3KD2C50IBHLI>G=0C4@MK>LI7G<@KF<MK7G<8C44IB3G<4KF3C41250A2HHA>6=024@A2<HA7>M06<@C6<IC7>L@G><KG7A23>L86<4C63>L4"
        t = t + "24126HA3>6>H26<A37>NH6><C77>N<G?72636>327>6?>277>O>6?7KB@MI<NLGKB8MI6KB4MI3KB2KB1C2@IA<LHGG6@C28MIGG68KC6IA3G64C22G62C21"
        t = t + "G6122@A1<H@G66@228A16>>@668C36A13>>8G76222>>466222166123<A1G67<236>?<676233>?667323G>?GKA8MHFKA4MHCKA2KA1C18I@FG38C14I@C"
        t = t + "G34KACG32C11G31218A0F638214A0C>78634C1C>74G3C211>72631>7163F>7F>7CMH;K@AI@;C0BC0A20D61D>3D20A61A@E@190@DH18@@D<H:7188@D6"
        t = t + "184@D31=@@FLH;?1<H@F>1<<@F71<61<31>L@G?1>>1>71??AE0HJHL=>AD@HJ<AD8HJ6AD4HJ3AD2150@BHH9>3=014@HK>H973<@AF<HK73<8144@B33<4"
        t = t + "AF314116H@C>3>H16<@C73><AG73>616317>3?>1773?7IJ@LM<N>GIJ8LM6IJ4LM3IJ2IJ1AB@HI<CF@AB8HI6CF8IK6HI3CF4AB2CF2AB1CF112@@A<36@"
        t = t + "128HIG7>@368AC6@A37>8CG61227>436212136113<@AG37<1367?<3761337?637313G37G7?GMM8NNFMM4NNCMM2MM1II8LLFKK8MMFLLCKK4MMCKK2II1"
        t = t + "KK1AA8HHFCC8AA4HHCGG8CC4IICGG4KKCAA1GG2CC1GG1118@@F338114@@C778334AAC??8774CCC111??4GGC331??211F33F11C77F33C??F77C??CMLD"
        t = t + "NN;MLBMLAIHDLL;KIDMLKKIBIHAKIAA@DHH;CADA@BGCDCABA@AGCBCAAGCA10D@@;31DA@K73D31B10A?7D73B31A?7B73A?7A31K?7KML9KHJKHIC@JGAJ"
        t = t + "GAI30J71J?3J?3I0E00D@@:<0D80D40D20FH0F<0F60F30G>0G7@J@@J8H=6@J4H=3@J2@J10B@@9<1F@@K<@961F8@K61F4@K31F20B11F10C<@9G1G<@KG"
        t = t + "1G60C31G30CG1GGHM8HM4HM2HM1@I8AK8HMFH<CAK4HMCAK2@I1AK10A81C80A4@8C3G81C40A23G41C20A13G21C10AF1CF0AC3GF1CC3GCLNDLNBLNAHLD"
        t = t + "IMDLNKIMBHLAIMA@HDH<;AIDHLKCKDAIB@HACKBAIACKA0@D@8;1AD@HK3CD1AB0@A7GD3CB1AA7GB3CA0@K1AK3CK7GKNO:NO9LN:MNJLN9MNIHL:ILJHL9"
        t = t + "KMJILIKMI@H:AHJ@H9CIJAHIGKJNE@O:LM90NDHO:>M8@ND<O:7M88ND6M84ND3M82M=@NFLO;?JI0M<HNF>JH@M<<NF7JH8M<6JH4M<3JH2JM@M>LNG?EI0"
        t = t + "JLHM>>EH@JL<M>7EH8JL6EH4JL3EH2EM@JNLM??;I0ELHJN>;H@EL<JN7;H8EL6;H4EL3;M@ENLJO?;LHEN>;L<EN7;L6;NLEO?;N>;N7M50NBHO9>M4@NB<"
        t = t + "O97M48NB6M44NB3M42M41J=0M6HNC>J<@M6<NC7J<8M66J<4M63J<2J<1DM0J>HM7>DL@J><M77DL8J>6DL4J>3DL2DL19M0DNHJ?>9L@DN<J?79L8DN69L4"
        t = t + "DN39L29NHDO>9N<DO79N69N39O>9O7M2@NA<O8GM28NA6M24NA3M22M21J6@M3<NAGJ68M36J64M33J62J61D>@J7<M3GD>8J76D>4J73D>2D>18N@D?<J7G"
        t = t + "8N8D?68N4D?38N28N18O<D?G8O68O38OGM18N@FM14N@CM12M11J38M1FJ34M1CJ32J31D78J3FD74J3CD72D718?8D7F8?4D7C8?28?18?F8?CM0DN@;M0B"
        t = t + "M0AJ1DM0KJ1BJ1AD3DJ1KD3BD3A87DD3K87B87AM0:M09J0JJ0ID1JD1ILE0N:HO5>LD@N:<O57LD8N:6LD4N:3LD2LD1I=0LFHN;>I<@LF<N;7I<8LF6I<4"
        t = t + "LF3I<2I<1BM0I>HLG>BL@I><LG7BL8I>6BL4I>3BL2BL15M0BNHI?>5L@BN<I?75L8BN65L4BN35L25NHBO>5N<BO75N65N35O>5O7NJ@O=<=?HNJ8O=6=7L"
        t = t + "NJ4O=3=3NNJ2NJ1LB@N9<O4GMF@LB8O=GMF8NK6N93MF4LB2MF2LB1MF1I6@LC<N9GK>@I68LC6K>8MG6LC3K>4I62K>2I61K>1B>@I7<LCGFN@B>8I76FN8"
        t = t + "K?6I73FN4B>2FN2B>1FN14N@B?<I7G=N@4N8B?6=N8FO6B?3=N44N2=N24N14O<B?G=O<4O6=O64O3=O34OGNI8O<F<GLNI4O<C<CNNI2<AONI1LA8N8FMC8"
        t = t + "LA4N8CMC4NICMC2LA1MC1I38LAFK78I34LACK74MCCK72I31K71B78I3FF?8B74I3CF?4K7CF?2B71F?14?8B7F<O84?4B7C<O4F?C<O24?1<O14?F<OF4?C"
        t = t + "<OCNHDO<;<;NNHB<9ONHAL@DN8;MADNHKMABL@AMAAI1DL@KK3DI1BK3BI1AK3AB3DI1KF7DK3KF7BB3AF7A47DB3K<?D47B<?B47A<?A47K<?KNH:<5ONH9"
        t = t + "L@:M@JL@9M@II0JK1JI0IK1IB1JF3JB1IF3I43J<7J43I<7INH5L@5M@=I0=K0MB0MF1ML:@N5<O2GL:8N56L:4N53L:2L:1HF@L;<N5GHF8L;6HF4L;3HF2"
        t = t + "HF1A>@HG<L;GA>8HG6A>4HG3A>2A>12N@A?<HGG2N8A?62N4A?32N22N12O<A?G2O62O32OGN=8O6F6GLN=4O6C6CNN=26AON=1L98N4FLK8L94N4CLK4N=C"
        t = t + "LK2L91LK1HC8L9FIG8HC4L9CIG4LKCIG2HC1IG1A78HCFC?8A74HCCC?4IGCC?2A71C?12?8A7F6O82?4A7C6O4C?C6O22?16O12?F6OF2?C6OCO>D>GHG;N"
        t = t + "O>B>CLG9OO>A>AN>@ON<DO6;6;NNMDO>K>KN69ONMBN<A>IONMAL8DN4;LIDL8BMKDNMKL8AMKBLIAMKAHADL8KICDHABKGDICBHAAKGBICAKGAA3DHAKC7D"
        t = t + "A3BG?DC7BA3AG?BC7AG?A27DA3K6?D27B>OD6?B27A>OB6?A>OA27K6?KO>:>;LG5OO>9>9N>8ON<:65ONLJN<9>=ONLIL8:LHJL89MIJLHIMIIH@JIAJH@I"
        t = t + "KCJIAIKCIA1JC3JA1IG7JC3IG7I23J67J23I>?J67I>?IO>5>5N>4ON<5NL=L85LH=MHMH@=I@MKAMA0MC1MG3M21M63M>7M>2OL58N2FL54N2CL52L51H;8"
        t = t + "L5FH;4L5CH;2H;1@G8H;F@G4H;C@G2@G11?8@GF1?4@GC1?21?11?F1?CN6DO3;3;NN6B39ON6AL4DN2;L=DL4BL=BL4AL=AH9DL4KHKDH9BHKBH9AHKA@CD"
        t = t + "H9KAGD@CBAGB@CAAGA17D@CK3?D17B3?B17A3?A17K3?KO7:7;LCEOO7979N78ON6:35ON>JN697=ON>IL4:L<JL49LMJL<ILMIH8JHIJH8IIKJHIIIKI@AJ"
        t = t + "ACJ@AICGJACICGI13J37J13I7?J37I7?I?;HGEN?9LGDO?8N?8?O7575NO?=?=N74O?<ON65N>=NNML45L<=LLMMMMH8=HHMIIMKKM@@MAAMCCMGGM11M33M"
        t = t + "77M?5LGBO?4N?4?72O?6O?2N?2??1?L2DL2BL2AH5DL2KH5BH5A@;DH5K@;B@;A0GD@;K0GB0GA0GKN3:1EON39L2:L6JL29L6IH4JH=JH4IH=I@9J@KJ@9I"
        t = t + "@KI0CJ1GJ0CI1GIO3E3EN3DON35N7=L25L6=L>MH4=H<MHMM@8M@IMAKM0AM1CM3GM7ELCJO7DN7D?3BO7FO?EHGJN?DLGJ??D>?D77BN?FN7B??F??BLGI?"
        t = t + "?B>?B77A??C??A>?A7?@GH2JH2I@5J@5I0;J0;IL3=H2=H6M@4M@=M09M0KM1JO3JN3J?7JLCM?7J>7J73I?7K??JHGM>?J<GM7?J6?J37I>?K>7I7?K7?I<"
        t = t + "GLG?I6?I37HG?IG?HF?HC1M?3M>3M77M<CNG7M67M33LG7MG7LF7LCE?@JGL:?0E7HJCN:7@E3LJAO:3HE1N:1LO;8;?@EGLO;4;7HECNO;2;3LEAOO;1;1N"
        t = t + "NG8O;F;GLNG4O;C;CNNG2;AONG1M?8NGFM?4NGCM?2M?1JO8M?FJO4M?CJO2JO1EO8JOFEO4JOCEO29?0DGHJ;N97@DCLJ9O93HDAN91LD@O90NO9D9GHDKN"
        t = t + "O9B9CLDIOO9A9AN9@ONCDO9K9KNNCB9IONCAM7DNCKM7BM7AJ?DM7KJ?BJ?ADODJ?KDOBDOA8G@D;LJ5O8CHD9N8ALD8O8@N8@?O8J8KLD=OO8I8IN8HONAJ"
        t = t + "8MONAIM3JM3IJ7JJ7ID?JD?I8;HD5N89LD4O88N88?O8=8=N8<ON@MM1MJ3M85LD2O84N84?86O82N82?5?0BGHI;N57@BCLI9O53HBAN51LB@O50NO5D5GH"
        t = t + "BKNO5B5CLBIOO5A5AN5@ON;DO5K5KNN;B5ION;ALGDN;KLGBLGAI?DLGKI?BI?ABODI?KBOBBOAFG@K;LMEO=70FCHK9N=3@FALK8O=1HF@N=0LF@?=0>4G@"
        t = t + "B;LI5O=G@4CHB9N=CHFINB8O=AL4@N=@N4@?=@?O4J4KLB=OO=JO4I=KL4INO=I=IN4HO=HON9J4MONKJN9I=MONKILCJMGJLCIMGII7JK?JI7IK?IB?JB?I"
        t = t + "<G0F;HK5N<C@F9LK4O<AHF8N<@LF8?<@><@74;HB5N<KH49LB4O<ILF<O<HN48?<H?O4=4=NO<M<MN4<O<LON8MNIMLAMMCMI3MK7MB7M<;@F5LK2O<9HF4N"
        t = t + "<8LF4?<8><8745LB2O<=L44N<<N44?<<?46O<>O<5HF2N<4LF2?<4><4742N<6N42?<6?<2LF1?<2><2741?<3?<1><172G@A;LHEO2CHA9N2ALA8O2@N2@?"
        t = t + "O2J2KLA=OO2I2IN2HON5J2MON5IL;JL;IHGJHGIA?JA?I6G0C;HIEN6C@C9LIDO6AHC8N6@LC8?6@>6@72;HA5N6KH29LA4O6ILC<O6HN28?6H?O2=2=NO6M"
        t = t + "6MN2<O6LON4MN=ML9MLKMHCMIGMA7MG;@KELMJO>C0G9HKDN>A@G8LKD?>@HG8>>@<G87>@66;@C5LIBO>K@69HC4N>IHG<NC4?>HL68>>H>687>H725LA2O"
        t = t + "6=L24N>ML6<N24?>LN6<?>L?26O6>O>NO>;0G5HKBN>9@G4LKB?>8HG4>>8<G47>86>8365HC2N>=H64LC2?><LG6?><>647><722N66N22?>>N66?>>?>5@"
        t = t + "G2LKA?>4HG2>>4<G27>46>4362LC1?>6L62>>6>627>6721?63?>7?>2HG1>>2<G17>26>2361>>3>617>37>1<G0G>16>1360G>1G>0F>0C1;H@EN19L@DO"
        t = t + "18N18?1=N1<ON2ML5MH;M@GM3;@AELHJO39HADN38LAD?38>38715L@BO3=L14N3<N14?3<?16O3>O7;0CEHIJN79@CDLIJ?78HCD>78<CD778678335HABN"
        t = t + "7=H34LAB?7<L34>7<>3477<712N36N12?7>N36?7>?GE@KJLMM??90GDHKJ>?8@GD<KJ7?88GD6?84GD3?8275@CBLII??=@74HCB>?<HGF>CB7?<<746?<6"
        t = t + "743?<332LAA?76L32>?>L76>327?>>767?>711?33?77?????50GBHKI>?4@GB<KI7?48GB6?44GB3?42?4172HCA>?6H72<CA7?6<GC7?66723?6331>73>"
        t = t + "317?7>737?77?2@GA<KHG?28GA6?24GA3?22?2171<C@G?3<716?36713?3330G71G?3G?18G@F?14G@C?12?1170F?1F70C?1C?0DG@;?0B?0A70;?0K0EL"
        t = t + "@:O0DN0D?0FO1EH@JN1DL@J?1D>1D70BN1FN0B?1F?3E@AJLHM?3DHAJ>3D<AJ73D63D31BL@I?3FL1B>3F>1B73F70A?1C?3G?7E0CJHIM>7D@CJ<IM77D8"
        t = t + "CJ67D4CJ37D27D13BHAI>7FH3B<AI77F<CK77F63B37F31A>3C>1A77G>3C77G7GJ@KM<MNGGJ8KM6GJ4KM3GJ2GJ17B@CI<ILG?F@7B8CI6?F8GK6CI3?F4"
        t = t + "7B2?F27B1?F13A<AHG7C<3A6?G<7C63A3?G67C3?G31@G3AG7CG?GGGI8KLFGI4KLCGI2GI17A8CHF?C87A4CHC?C4GIC?C27A1?C13@F7AF3@C?CF7AC?CC"
        t = t + "GHDKL;GHBGHA7@DCH;?AD7@B?AB7@A?AA3@;7@K?AKGH:GH97@:?@J7@9?@I0:N0:?0JL@=?0J>0J709?0K?1JH@M>1J<@M71J61J30I>1K>0I71K73J@AM<"
        t = t + "HNG3J8AM63J4AM33J23J11I<@LG3K<AMG3K61I33K30HG1IG3KGCM8INFCM4INCCM2CM13I8ALF7K8CMFALC7K43I27K23I17K11HF3IF1HC7KF3IC7KCKND"
        t = t + "MO;KNBKNACLDIN;GMDCLBGMBCLAGMA3HDAL;7ID3HB?KD7IB3HA?KB7IA?KA1H;3HK7IK?KKKN:KN9CL:GLJCL9GLI3H:7HJ3H9?IJ7HI?IIKN5CL5GL=3H5"
        t = t + "7H=?HM0=>0=70M<@>G0M60M30<G0MG1M8@NF1M4@NC1M21M10LF1MF0LC1MCANDHO;ANBANA1LD@N;3MDANK3MB1LA3MA0L;1LK3MKIO:IO9AN:CNJAN9CNI"
        t = t + "1L:3LJ1L97MJ3LI7MIIO5AN5CN=1L53L=7LM0>F0>C0ND@?;0NB0NA0>;0NK@O:@O90N:1NJ0N91NIHOE"
    END IF
    p = (cluster * 929 + word) * 3
    FOR i = 1 TO 3: r = r + cmBin$(ASC(t, p + i) - 48, 5): NEXT
    cmPdfBar$ = "1" + r + "0"
END FUNCTION
