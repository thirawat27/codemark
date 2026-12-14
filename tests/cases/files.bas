' PNG and SVG files: their size, the start of each, and a check sum.
'$IMPORT:'codemark'
$CONSOLE:ONLY
QrSavePng "cm_qr.png", "codemark", 2, 4
QrSaveSvg "cm_qr.svg", "codemark", 10, 2
BarSavePng "cm_bar.png", Ean8Bars("9638507"), 1, 20, 5
BarSaveSvg "cm_bar.svg", Ean8Bars("9638507"), 2, 40, 5
Show "cm_qr.png": Show "cm_qr.svg": Show "cm_bar.png": Show "cm_bar.svg"
QrSavePng "cm_none.png", STRING$(3000, "x"), 1, 4, "H"
PRINT _FILEEXISTS("cm_none.png"); " "; CodeError
KILL "cm_qr.png": KILL "cm_qr.svg": KILL "cm_bar.png": KILL "cm_bar.svg"
SYSTEM

SUB Show (f$)
    DIM s AS STRING, i AS LONG, h AS STRING, sum AS LONG
    OPEN f$ FOR BINARY AS #1
    s = SPACE$(LOF(1))
    GET #1, , s
    CLOSE #1
    FOR i = 1 TO 24
        h = h + RIGHT$("0" + HEX$(ASC(s, i)), 2)
    NEXT
    FOR i = 1 TO LEN(s)
        sum = (sum * 31 + ASC(s, i)) MOD 1000003
    NEXT
    PRINT f$; LEN(s); " "; h; sum
    IF RIGHT$(f$, 4) = ".svg" THEN PRINT s;
END SUB
