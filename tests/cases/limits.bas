' Texts that are too long, what is left after a code that failed, the
' program's own variables, and the pixels of a PNG read back.
'$IMPORT:'codemark'
$CONSOLE:ONLY
PRINT "Code 128:";
FOR i = 1 TO 5
    READ n
    PRINT n; LEN(Code128Bars(STRING$(n, "7"))); CodeError;
NEXT
PRINT
DATA 100,560,600,700,5000
IF QrMake("hello", "Q") THEN PRINT "made"; QrSize; QrVersion
PRINT QrMake(STRING$(8000, "1"), "L"); QrSize; QrVersion; QrMask; " "; CodeError

s& = 0: m& = -3
QrSavePng "cm_a.png", "codemark", s&
BarSavePng "cm_b.png", "1011", m&, 3, 2
PRINT "scale"; s&; "moduleWidth"; m&
QrSavePng "cm_c.png", "codemark", 3, 1
img& = _LOADIMAGE("cm_c.png", 32)
IF QrMake("codemark") THEN
    _SOURCE img&
    FOR y = -1 TO QrSize
        FOR x = -1 TO QrSize
            FOR k = 0 TO 2
                dark = (_RED32(POINT((x + 1) * 3 + k, (y + 1) * 3 + k)) < 128)
                IF dark <> QrDark(x, y) THEN bad = bad + 1
            NEXT
        NEXT
    NEXT
    PRINT "picture"; _WIDTH(img&); _HEIGHT(img&); "wrong pixels"; bad
END IF
img& = _LOADIMAGE("cm_b.png", 32): _SOURCE img&
PRINT "bars"; _WIDTH(img&); _HEIGHT(img&); " ";
FOR x = 0 TO _WIDTH(img&) - 1: PRINT CHR$(48 - (_RED32(POINT(x, 1)) < 128));: NEXT
PRINT
KILL "cm_a.png": KILL "cm_b.png": KILL "cm_c.png"
SYSTEM
