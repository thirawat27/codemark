'===============================================================================
' codemark_read ('$IMPORT:'codemark_read')
'===============================================================================
' Reads QR codes and barcodes in pictures:
'
'   '$IMPORT:'codemark_read'
'   PRINT CodeRead("photo.png"); " "; CodeFound      the text, and what it was
'   IF NOT CodeReadable(code$, 4) THEN PRINT "too fancy: "; CodeError
'
' CodeRead CodeReadImage CodeFound CodeValue CodeReadable. The module brings codemark_draw,
' codemark_bars and codemark.
'
' Names that start with cm are the module's own and may change.
'===============================================================================

'$IMPORT:'codemark_draw'

' the kind found last; the picture that is searched, a byte a pixel, 1 = dark
DIM SHARED cmgFound AS STRING
REDIM SHARED cmgPic(0 TO 0) AS _UNSIGNED _BYTE
DIM SHARED cmgPicW AS LONG, cmgPicH AS LONG

' Reads the QR code or barcode in a picture file: a clean picture, such as a saved code, a
' screenshot or a scan. A QR code may be turned to any side, a barcode by quarter turns.
' "" and CodeError when there is none; CodeFound says what it was.
FUNCTION CodeRead$ (file AS STRING)
    DIM img AS LONG
    CodeRead$ = "": cmgError = "": cmgFound = ""
    IF NOT _FILEEXISTS(file) THEN cmgError = "there is no file " + file: EXIT FUNCTION
    img = _LOADIMAGE(file, 32)
    IF img >= -1 THEN cmgError = "the file is not a picture that can be read": EXIT FUNCTION
    CodeRead$ = CodeReadImage$(img)
    _FREEIMAGE img
END FUNCTION

' The same for an image (a handle of _NEWIMAGE or _LOADIMAGE).
FUNCTION CodeReadImage$ (image AS LONG)
    CodeReadImage$ = "": cmgError = "": cmgFound = ""
    IF NOT cmTakePicture%(image) THEN EXIT FUNCTION
    IF cmFindQr% THEN
        cmgFound = "QR": cmgError = "": CodeReadImage$ = cmgValue
    ELSEIF cmFindBars% THEN
        cmgFound = cmgKind: cmgError = ""
        IF cmgAddOn <> "" THEN CodeReadImage$ = cmgValue + " " + cmgAddOn ELSE CodeReadImage$ = cmgValue
    ELSE
        cmgError = "there is no QR code or barcode that can be read in the picture"
    END IF
    REDIM cmgPic(0 TO 0) AS _UNSIGNED _BYTE
END FUNCTION

' What CodeRead or CodeReadImage found last: a name as CodeKind gives; "" for nothing.
FUNCTION CodeFound$
    CodeFound$ = cmgFound
END FUNCTION

' The text in a QR code or in the bars of a barcode. An add-on follows after a space. "" and
' CodeError when it cannot be read; Micro QR, Data Matrix, PDF417 and Aztec are not read.
FUNCTION CodeValue$ (code AS STRING)
    CodeValue$ = "": cmgError = ""
    IF NOT cmShape%(code) THEN EXIT FUNCTION
    IF cmgRows > 1 THEN
        IF cmGridKind$(code) <> "QR" THEN cmgError = "only QR codes and barcodes can be read": EXIT FUNCTION
        cmTakeRows code
        IF cmReadQr%(cmgRows) THEN CodeValue$ = cmgValue
    ELSEIF cmReadBars%(cmBarsOnly$(code)) THEN
        CodeValue$ = cmgValue
        IF cmgAddOn <> "" THEN CodeValue$ = cmgValue + " " + cmgAddOn
    ELSE
        cmgError = "this is not a code that can be read here"
    END IF
END FUNCTION

' -1 when code, drawn with the colours, shape and logo that are set now, can be read back.
' For QR codes and barcodes.
FUNCTION CodeReadable% (code AS STRING, OPTIONAL scale AS LONG = 0, OPTIONAL height AS LONG = 0, OPTIONAL caption AS STRING = "auto", OPTIONAL border AS LONG = -1)
    DIM img AS LONG, want AS STRING, got AS STRING, found AS STRING
    CodeReadable% = 0
    want = CodeValue$(code): IF want = "" THEN EXIT FUNCTION
    img = CodeImage&(code, scale, height, caption, border): IF img = 0 THEN EXIT FUNCTION
    found = cmgFound
    got = CodeReadImage$(img)
    cmgFound = found
    _FREEIMAGE img
    IF got = want THEN CodeReadable% = -1 ELSE cmgError = "the code cannot be read with these colours, shapes or sizes"
END FUNCTION

'-------------------------------------------------------------------------------
' The module's own
'-------------------------------------------------------------------------------

' Reads the QR code in cmgRd, n modules a side, and repairs it: the text is in cmgValue.
FUNCTION cmReadQr% (n AS LONG)
    DIM v AS LONG, f AS LONG, lv AS LONG, m AS LONG, al(0 TO 7) AS LONG, na AS LONG, x AS LONG, y AS LONG, col AS LONG, vert AS LONG, j AS LONG, i AS LONG, k AS LONG, up AS LONG
    DIM total AS LONG, nb AS LONG, ec AS LONG, nShort AS LONG, shortLen AS LONG, b AS LONG, c AS LONG, w(0 TO 3705) AS LONG, d(0 TO 160) AS LONG, bits AS STRING
    cmInit
    cmReadQr% = 0: cmgError = "the QR code cannot be read"
    v = (n - 17) \ 4
    f = cmReadFormat&(n): IF f < 0 THEN EXIT FUNCTION
    lv = f \ 8: m = f AND 7
    cmCenters v, al(), na
    total = cmRawModules(v) \ 8
    col = n - 1
    DO WHILE col >= 1
        IF col = 6 THEN col = 5
        up = ((col + 1) AND 2) = 0
        FOR vert = 0 TO n - 1
            IF up THEN y = n - 1 - vert ELSE y = vert
            FOR j = 0 TO 1
                x = col - j
                IF i < total * 8 THEN
                    IF NOT cmIsFixed%(x, y, v, al(), na, -1) THEN
                        w(i \ 8) = w(i \ 8) * 2
                        IF (cmgRd(y, x) <> 0) <> cmMaskAt%(m, x, y) THEN w(i \ 8) = w(i \ 8) + 1
                        i = i + 1
                    END IF
                END IF
            NEXT
        NEXT
        col = col - 2
    LOOP
    nb = cmgBlockTable(lv, v): ec = cmgEcTable(lv, v)
    nShort = nb - total MOD nb: shortLen = total \ nb - ec ' data codewords of a short block
    FOR b = 0 TO nb - 1
        c = 0
        FOR k = 0 TO shortLen - 1: d(c) = w(k * nb + b): c = c + 1: NEXT
        IF b >= nShort THEN d(c) = w(shortLen * nb + b - nShort): c = c + 1
        FOR k = 0 TO ec - 1: d(c) = w(total - (ec - k) * nb + b): c = c + 1: NEXT
        IF NOT cmRepair%(d(), c, ec) THEN EXIT FUNCTION
        FOR k = 0 TO c - ec - 1: bits = bits + cmBin$(d(k), 8): NEXT
    NEXT
    IF NOT cmReadBits%(bits, v) THEN EXIT FUNCTION
    cmgError = "": cmgKind = "QR": cmgAddOn = ""
    cmReadQr% = -1
END FUNCTION

' Repairs the n codewords of a block that has ec check words (Berlekamp and Massey, Chien,
' Forney); 0 when there is too much damage.
FUNCTION cmRepair% (d() AS LONG, n AS LONG, ec AS LONG)
    DIM s(0 TO 31) AS LONG, i AS LONG, j AS LONG, bad AS LONG, c(0 TO 32) AS LONG, b(0 TO 32) AS LONG, t(0 TO 32) AS LONG, l AS LONG, m AS LONG, bb AS LONG, dl AS LONG, f AS LONG
    DIM o(0 TO 32) AS LONG, found AS LONG, xi AS LONG, v AS LONG, q AS LONG
    cmRepair% = -1
    cmField 8, &H11D
    FOR i = 0 TO ec - 1
        v = 0
        FOR j = 0 TO n - 1: v = cmMul&(v, cmgFx(i)) XOR d(j): NEXT
        s(i) = v: IF v THEN bad = -1
    NEXT
    IF NOT bad THEN EXIT FUNCTION
    cmRepair% = 0
    c(0) = 1: b(0) = 1: m = 1: bb = 1
    FOR i = 0 TO ec - 1
        dl = s(i)
        FOR j = 1 TO l: dl = dl XOR cmMul&(c(j), s(i - j)): NEXT
        IF dl = 0 THEN
            m = m + 1
        ELSE
            f = cmMul&(dl, cmgFx(255 - cmgFl(bb)))
            FOR j = 0 TO 32: t(j) = c(j): NEXT
            FOR j = 0 TO 32 - m: c(j + m) = c(j + m) XOR cmMul&(f, b(j)): NEXT
            IF 2 * l <= i THEN
                l = i + 1 - l: bb = dl: m = 1
                FOR j = 0 TO 32: b(j) = t(j): NEXT
            ELSE
                m = m + 1
            END IF
        END IF
    NEXT
    IF l * 2 > ec THEN EXIT FUNCTION
    FOR i = 0 TO ec - 1 ' the error evaluator
        FOR j = 0 TO i: IF j <= l THEN o(i) = o(i) XOR cmMul&(c(j), s(i - j))
        NEXT
    NEXT
    FOR i = 0 TO n - 1 ' place i counts from the end
        xi = (255 - i) MOD 255 ' the log of 1 / X
        v = 0
        FOR j = 0 TO l: v = v XOR cmMul&(c(j), cmgFx((xi * j) MOD 255)): NEXT
        IF v = 0 THEN
            found = found + 1
            v = 0: q = 0
            FOR j = 0 TO ec - 1: v = v XOR cmMul&(o(j), cmgFx((xi * j) MOD 255)): NEXT
            FOR j = 1 TO l STEP 2: q = q XOR cmMul&(c(j), cmgFx((xi * (j - 1)) MOD 255)): NEXT
            IF q = 0 THEN EXIT FUNCTION
            v = cmMul&(v, cmgFx(255 - cmgFl(q)))
            d(n - 1 - i) = d(n - 1 - i) XOR cmMul&(v, cmgFx(i))
        END IF
    NEXT
    IF found = l THEN cmRepair% = -1
END FUNCTION

' The product of two numbers of the field.
FUNCTION cmMul& (a AS LONG, b AS LONG)
    IF a = 0 OR b = 0 THEN cmMul& = 0 ELSE cmMul& = cmgFx(cmgFl(a) + cmgFl(b))
END FUNCTION

' The text in the data bits of a QR code of version v.
FUNCTION cmReadBits% (bits AS STRING, v AS LONG)
    DIM p AS LONG, m AS LONG, n AS LONG, r AS STRING, i AS LONG, k AS LONG, cs AS STRING, w AS LONG, gs1 AS LONG
    cmReadBits% = 0
    cs = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:"
    p = 1
    DO WHILE p + 3 <= LEN(bits)
        m = cmTake&(bits, p, 4)
        SELECT CASE m
            CASE 0: EXIT DO
            CASE 1
                n = cmTake&(bits, p, cmCountBits(0, v))
                DO WHILE n > 0
                    k = cmSmaller&(n, 3)
                    w = cmTake&(bits, p, k * 3 + 1)
                    IF w < 0 OR w >= 10 ^ k THEN EXIT FUNCTION
                    r = r + RIGHT$("00" + cmN$(w), k): n = n - k
                LOOP
            CASE 2
                n = cmTake&(bits, p, cmCountBits(1, v))
                DO WHILE n > 0
                    IF n > 1 THEN
                        w = cmTake&(bits, p, 11): IF w < 0 OR w >= 2025 THEN EXIT FUNCTION
                        r = r + MID$(cs, w \ 45 + 1, 1) + MID$(cs, w MOD 45 + 1, 1): n = n - 2
                    ELSE
                        w = cmTake&(bits, p, 6): IF w < 0 OR w >= 45 THEN EXIT FUNCTION
                        r = r + MID$(cs, w + 1, 1): n = 0
                    END IF
                LOOP
            CASE 4
                n = cmTake&(bits, p, cmCountBits(2, v))
                FOR i = 1 TO n
                    w = cmTake&(bits, p, 8): IF w < 0 THEN EXIT FUNCTION
                    r = r + CHR$(w)
                NEXT
            CASE 3: IF cmTake&(bits, p, 16) < 0 THEN EXIT FUNCTION ' one of some parts
            CASE 5: gs1 = -1
            CASE 7
                w = cmTake&(bits, p, 8)
                IF w >= 192 THEN w = cmTake&(bits, p, 16) ELSE IF w >= 128 THEN w = cmTake&(bits, p, 8)
                IF w < 0 THEN EXIT FUNCTION
            CASE ELSE
                cmgError = "the QR code has kanji or another mode that is not read": EXIT FUNCTION
        END SELECT
        IF n < 0 THEN EXIT FUNCTION
    LOOP
    cmgValue = r
    cmReadBits% = -1
END FUNCTION

' The number in the next n bits; -1 when there are not so many.
FUNCTION cmTake& (bits AS STRING, p AS LONG, n AS LONG)
    IF p + n - 1 > LEN(bits) THEN cmTake& = -1: p = LEN(bits) + 1: EXIT FUNCTION
    cmTake& = VAL("&B" + MID$(bits, p, n)): p = p + n
END FUNCTION

' Copies an image to cmgPic as dark (1) and light (0) pixels.
FUNCTION cmTakePicture% (image AS LONG)
    DIM m AS _MEM, c AS _UNSIGNED LONG, last AS _UNSIGNED LONG, i AS LONG, w AS LONG, h AS LONG, copy1 AS LONG, v AS LONG, low AS LONG, high AS LONG
    cmTakePicture% = 0
    IF cmNoPicture%(image) THEN EXIT FUNCTION
    w = _WIDTH(image): h = _HEIGHT(image)
    IF w < 20 OR h < 1 OR CDBL(w) * h > 50000000 THEN cmgError = "the picture is too small or too large": EXIT FUNCTION
    copy1 = image
    IF _PIXELSIZE(image) <> 4 THEN copy1 = _NEWIMAGE(w, h, 32): _PUTIMAGE , image, copy1
    REDIM cmgPic(0 TO w * h - 1) AS _UNSIGNED _BYTE
    cmgPicW = w: cmgPicH = h: low = 255
    m = _MEMIMAGE(copy1)
    FOR i = 0 TO w * h - 1
        c = _MEMGET(m, m.OFFSET + i * 4, _UNSIGNED LONG)
        IF c <> last OR i = 0 THEN
            last = c
            v = ((c AND 255) * 29 + ((c \ 256) AND 255) * 150 + ((c \ 65536) AND 255) * 77) \ 256
            v = 255 - (255 - v) * (c \ 16777216) \ 255 ' on white
            IF v < low THEN low = v
            IF v > high THEN high = v
        END IF
        cmgPic(i) = v
    NEXT
    _MEMFREE m
    IF copy1 <> image THEN _FREEIMAGE copy1
    IF high - low < 40 THEN
        cmgError = "there is no QR code or barcode that can be read in the picture"
        REDIM cmgPic(0 TO 0) AS _UNSIGNED _BYTE
        EXIT FUNCTION
    END IF
    v = (low + high) \ 2
    FOR i = 0 TO w * h - 1
        IF cmgPic(i) <= v THEN cmgPic(i) = 1 ELSE cmgPic(i) = 0
    NEXT
    cmTakePicture% = -1
END FUNCTION

FUNCTION cmPixel% (x AS LONG, y AS LONG)
    IF x < 0 OR y < 0 OR x >= cmgPicW OR y >= cmgPicH THEN cmPixel% = 0 ELSE cmPixel% = cmgPic(y * cmgPicW + x)
END FUNCTION

' From x, y both ways along dx, dy: the length of the middle of a finder pattern there with
' its rings (1 1 3 1 1), 0 when it is none; off is how far the middle is from x, y.
FUNCTION cmFinderAt# (x AS LONG, y AS LONG, dx AS LONG, dy AS LONG, off AS DOUBLE)
    DIM r(0 TO 5) AS LONG, side AS LONG, k AS LONG, i AS LONG, px AS LONG, py AS LONG, total AS LONG, u AS DOUBLE, want AS LONG
    cmFinderAt# = 0
    FOR side = 0 TO 1
        px = x: py = y
        IF side THEN px = x + dx: py = y + dy
        FOR k = 0 TO 2
            want = 1 - k MOD 2: i = 0
            DO WHILE px >= 0 AND py >= 0 AND px < cmgPicW AND py < cmgPicH
                IF cmgPic(py * cmgPicW + px) <> want THEN EXIT DO
                i = i + 1
                IF side THEN px = px + dx: py = py + dy ELSE px = px - dx: py = py - dy
            LOOP
            r(side * 3 + k) = i: total = total + i
            IF i = 0 AND NOT (k = 0 AND side = 1) THEN EXIT FUNCTION
        NEXT
    NEXT
    u = total / 7
    IF ABS(r(0) + r(3) - 3 * u) > 1.5 * u THEN EXIT FUNCTION
    FOR i = 1 TO 5
        IF i <> 3 THEN IF ABS(r(i) - u) > .7 * u THEN EXIT FUNCTION
    NEXT
    off = ((r(3) + r(4) + r(5)) - (r(0) + r(1) + r(2))) / 2 + 1
    cmFinderAt# = total
END FUNCTION

' Looks for a QR code in cmgPic by its three finder patterns and reads it.
FUNCTION cmFindQr%
    DIM fx(0 TO 60) AS DOUBLE, fy(0 TO 60) AS DOUBLE, fs(0 TO 60) AS DOUBLE, hits(0 TO 60) AS LONG, n AS LONG
    DIM x AS LONG, y AS LONG, i AS LONG, j AS LONG, k AS LONG, t AS LONG, l1 AS DOUBLE, l2 AS DOUBLE, o1 AS DOUBLE, o2 AS DOUBLE, cx AS DOUBLE, cy AS DOUBLE
    DIM r(0 TO 5) AS LONG, last AS LONG, now1 AS LONG, at AS LONG, from1 AS LONG, a AS DOUBLE, b AS DOUBLE, c AS DOUBLE, v AS LONG, score AS LONG, side AS LONG, turns AS LONG, tries AS LONG
    DIM ux AS DOUBLE, uy AS DOUBLE, wx AS DOUBLE, wy AS DOUBLE, u AS DOUBLE, est AS DOUBLE, p AS LONG, q AS LONG, done(0 TO 40) AS LONG, bestV AS LONG, best AS DOUBLE
    cmFindQr% = 0
    FOR y = 0 TO cmgPicH - 1
        last = 0: at = y * cmgPicW: from1 = 0
        FOR i = 0 TO 5: r(i) = 0: NEXT
        FOR x = 0 TO cmgPicW
            IF x = cmgPicW THEN now1 = 1 - last ELSE now1 = cmgPic(at): at = at + 1
            IF now1 <> last THEN
                r(5) = x - from1: from1 = x
                IF last = 1 THEN ' dark, light, dark, light, dark behind us?
                    t = r(1) + r(2) + r(3) + r(4) + r(5)
                    IF r(1) > 0 AND t >= 7 THEN
                        u = t / 7
                        IF ABS(r(3) - 3 * u) <= 1.5 * u AND ABS(r(1) - u) <= .7 * u AND ABS(r(2) - u) <= .7 * u AND ABS(r(4) - u) <= .7 * u AND ABS(r(5) - u) <= .7 * u THEN
                            p = x - r(5) - r(4) - (r(3) + 1) \ 2
                            l1 = cmFinderAt#(p, y, 0, 1, o1)
                            IF l1 > 0 THEN
                                cy = y + o1
                                l2 = cmFinderAt#(p, INT(cy), 1, 0, o2)
                                IF l2 > 0 AND l2 < l1 * 1.6 AND l1 < l2 * 1.6 THEN
                                    cx = p + o2
                                    FOR i = 0 TO n - 1
                                        IF ABS(fx(i) - cx) < l2 / 4 AND ABS(fy(i) - cy) < l1 / 4 THEN EXIT FOR
                                    NEXT
                                    IF i < n THEN
                                        fx(i) = (fx(i) * hits(i) + cx) / (hits(i) + 1): fy(i) = (fy(i) * hits(i) + cy) / (hits(i) + 1): hits(i) = hits(i) + 1
                                    ELSEIF n < 60 THEN
                                        fx(n) = cx: fy(n) = cy: fs(n) = (l1 + l2) / 14: hits(n) = 1: n = n + 1
                                    END IF
                                END IF
                            END IF
                        END IF
                    END IF
                END IF
                FOR i = 0 TO 4: r(i) = r(i + 1): NEXT
                last = now1
            END IF
        NEXT
    NEXT
    ' three that make a right angle with two equal sides
    FOR i = 0 TO n - 1
        FOR j = 0 TO n - 1
            FOR k = 0 TO n - 1
                IF i = j OR i = k OR j = k THEN _CONTINUE
                IF fs(j) > fs(i) * 1.5 OR fs(i) > fs(j) * 1.5 OR fs(k) > fs(i) * 1.5 OR fs(i) > fs(k) * 1.5 THEN _CONTINUE
                ux = fx(j) - fx(i): uy = fy(j) - fy(i): wx = fx(k) - fx(i): wy = fy(k) - fy(i)
                a = SQR(ux * ux + uy * uy): b = SQR(wx * wx + wy * wy)
                IF ux * wy - uy * wx <= 0 OR ABS(a - b) > .08 * a OR ABS(ux * wx + uy * wy) > .08 * a * b THEN _CONTINUE
                tries = tries + 1: IF tries > 200 THEN EXIT FUNCTION
                ' a turned code is measured longer by the turn
                c = ABS(ux): IF ABS(uy) > c THEN c = ABS(uy)
                est = a / (fs(i) * c / a) + 7
                FOR v = 1 TO 40: done(v) = 0: NEXT
                FOR turns = 1 TO 3 ' the three sizes that fit the dotted lines best
                    best = 0: bestV = 0
                    FOR v = 1 TO 40
                        side = v * 4 + 17
                        IF done(v) = 0 AND ABS(side - est) < 5 + est * .15 THEN
                            score = 0
                            FOR p = 8 TO side - 9
                                c = (p - 3) / (side - 7): u = 3 / (side - 7)
                                q = 1 - p MOD 2
                                IF cmPixel%(INT(fx(i) + ux * c + wx * u), INT(fy(i) + uy * c + wy * u)) = q THEN score = score + 1
                                IF cmPixel%(INT(fx(i) + wx * c + ux * u), INT(fy(i) + wy * c + uy * u)) = q THEN score = score + 1
                            NEXT
                            u = score / (side - 16) / 2 - ABS(side - est) / side / 10
                            IF u > best THEN best = u: bestV = v
                        END IF
                    NEXT
                    IF bestV = 0 OR best < .7 THEN EXIT FOR
                    done(bestV) = -1: side = bestV * 4 + 17
                    cmReadSize side
                    FOR y = 0 TO side - 1
                        FOR x = 0 TO side - 1
                            c = (x - 3) / (side - 7): u = (y - 3) / (side - 7)
                            cmgRd(y, x) = cmPixel%(INT(fx(i) + ux * c + wx * u), INT(fy(i) + uy * c + wy * u))
                        NEXT
                    NEXT
                    IF cmReadQr%(side) THEN cmFindQr% = -1: EXIT FUNCTION
                NEXT
            NEXT
        NEXT
    NEXT
END FUNCTION

' Looks for a barcode along 15 rows and 15 columns of cmgPic, both ways.
FUNCTION cmFindBars%
    DIM turn AS LONG, k AS LONG, n AS LONG, m AS LONG, i AS LONG, s AS STRING, p AS LONG, b AS LONG
    cmFindBars% = 0
    FOR turn = 0 TO 1
        IF turn = 0 THEN n = cmgPicW: m = cmgPicH ELSE n = cmgPicH: m = cmgPicW
        FOR k = 0 TO 14
            ' from the middle outwards
            p = m \ 2 + ((k + 1) \ 2) * (m \ 16) * (1 - 2 * (k MOD 2)): IF p < 0 OR p >= m THEN _CONTINUE
            s = SPACE$(n)
            FOR i = 0 TO n - 1
                IF turn = 0 THEN b = cmgPic(p * cmgPicW + i) ELSE b = cmgPic(i * cmgPicW + p)
                ASC(s, i + 1) = 48 + b
            NEXT
            IF cmReadLine%(s) THEN cmFindBars% = -1: EXIT FUNCTION
            IF cmReadLine%(cmBackwards$(s)) THEN cmFindBars% = -1: EXIT FUNCTION
        NEXT
    NEXT
END FUNCTION

FUNCTION cmBackwards$ (s AS STRING)
    DIM i AS LONG, r AS STRING
    r = SPACE$(LEN(s))
    FOR i = 1 TO LEN(s): ASC(r, i) = ASC(s, LEN(s) + 1 - i): NEXT
    cmBackwards$ = r
END FUNCTION

' Reads a line of pixels: the bars between two light places, with every width as a number
' of modules. The number of bars says how many modules a code of each kind would have.
FUNCTION cmReadLine% (s AS STRING)
    DIM w(0 TO 4000) AS LONG, n AS LONG, i AS LONG, j AS LONG, a AS LONG, thin AS LONG, last AS LONG, c AS LONG
    cmReadLine% = 0
    i = INSTR(s, "1"): IF i = 0 THEN EXIT FUNCTION
    last = 49
    FOR i = i TO LEN(s) ' the widths: bar, space, bar ...
        c = ASC(s, i)
        IF c <> last THEN n = n + 1: last = c: IF n > 4000 THEN EXIT FUNCTION
        w(n) = w(n) + 1
    NEXT
    IF n MOD 2 = 0 THEN n = n + 1 ' it ended in a bar
    ' w(0) to w(n - 1) are bars and spaces, the last a bar
    a = 0
    DO WHILE a < n - 6
        thin = w(a)
        FOR j = a TO n - 1
            IF w(j) < thin THEN thin = w(j)
            IF (j - a) MOD 2 = 1 THEN IF w(j) > thin * 7 THEN EXIT FOR ' a light place
        NEXT
        IF j > n THEN j = n
        IF j - a > 6 THEN
            IF j < n - 6 THEN IF cmReadWidths%(w(), a, j, n) THEN cmReadLine% = -1: EXIT FUNCTION
            IF cmReadWidths%(w(), a, j, 0) THEN cmReadLine% = -1: EXIT FUNCTION
        END IF
        a = j + 1
    LOOP
END FUNCTION

' Tries the widths a to z - 1 as each kind of barcode; with n, the add-on after them too.
FUNCTION cmReadWidths% (w() AS LONG, a AS LONG, z AS LONG, n AS LONG)
    DIM total AS LONG, i AS LONG, k AS LONG, c AS LONG, m AS LONG, u AS DOUBLE, r AS STRING, e AS LONG, x AS LONG, thin AS DOUBLE, wide AS DOUBLE
    cmReadWidths% = 0
    c = z - a
    FOR i = a TO z - 1: total = total + w(i): NEXT
    FOR k = 0 TO 5
        m = 0
        SELECT CASE k
            CASE 0: IF c = 59 THEN m = 95
            CASE 1: IF c = 43 THEN m = 67
            CASE 2: IF c = 33 THEN m = 51
            CASE 3: IF c MOD 6 = 1 AND c >= 25 THEN m = (c \ 6) * 11 + 2
            CASE 4: IF c MOD 6 = 1 AND c >= 31 THEN m = (c \ 6) * 9 + 1
            CASE 5: m = -1 ' thin and wide: Code 39, ITF, Codabar
        END SELECT
        IF n > 0 AND k > 2 THEN EXIT FUNCTION
        IF m = 0 THEN _CONTINUE
        r = ""
        IF m > 0 THEN
            u = total / m
            FOR i = a TO z - 1
                x = CINT(w(i) / u): IF x < 1 THEN x = 1
                IF x > 6 THEN EXIT FOR
                r = r + STRING$(x, 49 + ((i - a) MOD 2 = 1))
            NEXT
            IF i < z THEN _CONTINUE
            IF n > 0 THEN
                e = z + 1 ' the add-on: 13 or 31 widths after the gap
                IF CINT(w(z) / u) > 14 THEN EXIT FUNCTION
                r = r + STRING$(9, "0")
                IF n - e >= 31 THEN i = 31 ELSE i = 13
                IF n - e < i THEN EXIT FUNCTION
                IF n - e > i THEN IF w(e + i) < u * 4 THEN EXIT FUNCTION
                FOR x = e TO e + i - 1
                    IF CINT(w(x) / u) > 6 OR CINT(w(x) / u) < 1 THEN EXIT FUNCTION
                    r = r + STRING$(CINT(w(x) / u), 49 + ((x - e) MOD 2 = 1))
                NEXT
            END IF
        ELSE
            thin = w(a): wide = w(a)
            FOR i = a TO z - 1
                IF w(i) < thin THEN thin = w(i)
                IF w(i) > wide THEN wide = w(i)
            NEXT
            IF wide < thin * 1.7 THEN EXIT FUNCTION
            FOR i = a TO z - 1
                IF w(i) * 2 > thin + wide THEN x = 3 ELSE x = 1
                r = r + STRING$(x, 49 + ((i - a) MOD 2 = 1))
            NEXT
        END IF
        IF cmReadBars%(r) THEN cmReadWidths% = -1: EXIT FUNCTION
    NEXT
END FUNCTION
