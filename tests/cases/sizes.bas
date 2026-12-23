' Sizes out of range are the same everywhere: a scale, module width or height below 1 counts
' as 1, a border below 0 as 0. The variables of the program keep their values.
'$IMPORT:'codemark'
$CONSOLE:ONLY
DIM SHARED a AS LONG, b AS LONG, z AS LONG, m AS LONG, bars AS STRING
z = 0: m = -3: bars = "1011"
a = _NEWIMAGE(200, 200, 32): b = _NEWIMAGE(200, 200, 32)

QrSavePng "cm_a.png", "size", z, m: QrSavePng "cm_b.png", "size", 1, 0: Saved "QrSavePng", ".png"
QrSavePng "cm_a.png", "size", m, 2: QrSavePng "cm_b.png", "size", 1, 2: Saved "QrSavePng", ".png"
QrSaveSvg "cm_a.svg", "size", z, m: QrSaveSvg "cm_b.svg", "size", 1, 0: Saved "QrSaveSvg", ".svg"
QrSaveSvg "cm_a.svg", "size", m, 2: QrSaveSvg "cm_b.svg", "size", 1, 2: Saved "QrSaveSvg", ".svg"
_DEST a: QrDraw "size", 60, 60, z, m: _DEST b: QrDraw "size", 60, 60, 1, 0: Drawn "QrDraw"
_DEST a: QrDraw "size", 60, 60, m, 2: _DEST b: QrDraw "size", 60, 60, 1, 2: Drawn "QrDraw"
PRINT "QrText "; QrText("size", "M", "ascii", m) = QrText("size", "M", "ascii", 0);
PRINT QrText("size", "M", "blocks", m) = QrText("size", "M", "blocks", 0); LEN(QrText("size", "M", "ascii", m))

BarSavePng "cm_a.png", bars, z, z, m: BarSavePng "cm_b.png", bars, 1, 1, 0: Saved "BarSavePng", ".png"
BarSavePng "cm_a.png", bars, 2, m, 3: BarSavePng "cm_b.png", bars, 2, 1, 3: Saved "BarSavePng", ".png"
BarSaveSvg "cm_a.svg", bars, z, z, m: BarSaveSvg "cm_b.svg", bars, 1, 1, 0: Saved "BarSaveSvg", ".svg"
BarSaveSvg "cm_a.svg", bars, m, 20, 3: BarSaveSvg "cm_b.svg", bars, 1, 20, 3: Saved "BarSaveSvg", ".svg"
_DEST a: BarDraw bars, 60, 60, z, z, m: _DEST b: BarDraw bars, 60, 60, 1, 1, 0: Drawn "BarDraw"
_DEST a: BarDraw bars, 60, 60, m, 20, 3: _DEST b: BarDraw bars, 60, 60, 1, 20, 3: Drawn "BarDraw"
PRINT "variables"; z; m
SYSTEM

' two files: the same? and the size in the first
SUB Saved (what AS STRING, ext AS STRING)
    DIM s AS STRING, t AS STRING, p AS LONG
    s = Load$("cm_a" + ext): t = Load$("cm_b" + ext)
    PRINT what; " same"; s = t; " ";
    IF ext = ".png" THEN
        PRINT ASC(s, 20); "x"; ASC(s, 24)
    ELSE
        p = INSTR(s, "width"): PRINT MID$(s, p, INSTR(s, " shape") - p)
    END IF
END SUB

' the two images: the same? and how much of the first is drawn on
SUB Drawn (what AS STRING)
    DIM x AS LONG, y AS LONG, c AS _UNSIGNED LONG, n AS LONG, bad AS LONG
    FOR y = 0 TO 199
        FOR x = 0 TO 199
            _SOURCE a: c = POINT(x, y)
            _SOURCE b: IF c <> POINT(x, y) THEN bad = bad + 1
            IF c THEN n = n + 1
        NEXT
    NEXT
    _DEST a: CLS , 0: _DEST b: CLS , 0
    _DEST _CONSOLE
    PRINT what; " same"; bad = 0; " pixels"; n
END SUB

' what is in a file, which is deleted
FUNCTION Load$ (f AS STRING)
    DIM s AS STRING
    OPEN f FOR BINARY AS #1
    s = SPACE$(LOF(1)): GET #1, , s
    CLOSE #1: KILL f
    Load$ = s
END FUNCTION
