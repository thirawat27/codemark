' PNG and SVG files: the start of each and a check sum (of a PNG, the pixels in it).
'$IMPORT:'codemark'
$CONSOLE:ONLY
QrSavePng "cm_qr.png", "codemark", 2, 4
QrSaveSvg "cm_qr.svg", "codemark", 10, 2
BarSavePng "cm_bar.png", Ean8Bars("9638507"), 1, 20, 5
BarSaveSvg "cm_bar.svg", Ean8Bars("9638507"), 2, 40, 5
Show "cm_qr.png": Show "cm_qr.svg": Show "cm_bar.png": Show "cm_bar.svg"
QrSavePng "cm_none.png", STRING$(3000, "x"), 1, 4, "H"
PRINT _FILEEXISTS("cm_none.png"); " "; CodeError
' the same bytes without a file
PRINT "png:"; QrPng("codemark", 2, 4) = Bytes("cm_qr.png"); " svg:"; QrSvg("codemark", 10, 2) = Bytes("cm_qr.svg")
PRINT "default:"; LEN(QrPng("a")) > 100; QrPng("a") = QrPng("a", 8, 4, "M"); QrSvg("a") = QrSvg("a", 8, 4, "M")
PRINT "too long: ["; QrPng(STRING$(3000, "x"), 1, 4, "H"); QrSvg(STRING$(3000, "x"), 1, 4, "H"); "] "; CodeError
PRINT "no such level: ["; QrPng("a", 8, 4, "X"); "] "; CodeError
KILL "cm_qr.png": KILL "cm_qr.svg": KILL "cm_bar.png": KILL "cm_bar.svg"
SYSTEM

SUB Show (f$)
    DIM s AS STRING, i AS LONG, h AS STRING, sum AS LONG, p AS LONG
    OPEN f$ FOR BINARY AS #1
    s = SPACE$(LOF(1))
    GET #1, , s
    CLOSE #1
    FOR i = 1 TO 24
        h = h + RIGHT$("0" + HEX$(ASC(s, i)), 2)
    NEXT
    IF RIGHT$(f$, 4) = ".png" THEN
        ' how small the pixels are packed is up to the compressor
        p = INSTR(s, "IDAT")
        s = _INFLATE$(MID$(s, p + 4, ASC(s, p - 2) * 256 + ASC(s, p - 1)))
    END IF
    FOR i = 1 TO LEN(s)
        sum = (sum * 31 + ASC(s, i)) MOD 1000003
    NEXT
    PRINT f$; LEN(s); " "; h; sum
    IF RIGHT$(f$, 4) = ".svg" THEN PRINT s;
END SUB

FUNCTION Bytes$ (f$)
    DIM s AS STRING
    OPEN f$ FOR BINARY AS #1
    s = SPACE$(LOF(1))
    GET #1, , s
    CLOSE #1
    Bytes$ = s
END FUNCTION
