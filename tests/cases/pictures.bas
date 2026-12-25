' Pictures of the Code statements: sizes, files as strings, styles, sheets and mistakes.
' Shown are the texts of small SVG and EPS files, the start of the others and check sums.
'$IMPORT:'codemark_read'
$CONSOLE:ONLY
DIM img AS LONG, g AS STRING, b AS STRING
g = QrGrid("codemark", "H")
b = Ean13Bars("885012345678", "12")
PRINT "sizes:"; CodeWidth(g); CodeHeight(g); CodeWidth(g, 3, 0, "auto", 2); CodeWidth(b); CodeHeight(b); CodeHeight(b, 3, 40); CodeHeight(b, 2, 40, "")
PRINT CodeFile("svg", Ean2Bars("42"), 2, 20);
PRINT CodeFile("eps", Ean2Bars("42"), 2, 20);
Show "svg", CodeFile("svg", g, 4, 0, "a < b & c")
Show "eps", CodeFile("eps", g, 4, 0, "(a)")
Show "bmp", CodeFile("bmp", g, 2)
Show "png", CodeFile("png", g, 2)
Show "png ean", CodeFile("png", b, 2)
Show "svg ean", CodeFile("svg", b, 2)
CodeDpi 300: Show "png 300 dpi", CodeFile("png", g, 2)
CodeColor _RGB32(200, 0, 0), _RGBA32(0, 0, 0, 0), _RGB32(0, 0, 200)
CodeShape "dots", "round"
Show "png dots", CodeFile("png", g, 4)
Show "svg dots", CodeFile("svg", g, 4)
CodeGradient _RGB32(200, 0, 0), _RGB32(0, 0, 200), "down"
Show "svg gradient", CodeFile("svg", g, 4)
CodePlain
PRINT "plain again:"; CodeFile("png", g, 2) = CodeFile("png", g, 2, 0, "auto", 4)
img = _NEWIMAGE(100, 100, 32)
_DEST img
CodeDraw g, 5, 5, 2
_DEST _CONSOLE
PRINT "drawn: "; CodeReadImage(img)
_FREEIMAGE img
BarSavePng "cm_b.png", b: BarSaveSvg "cm_b.svg", b
PRINT "bars as strings:"; BarPng(b) = Bytes("cm_b.png"); BarSvg(b) = Bytes("cm_b.svg"); " ["; BarPng(""); BarSvg(""); "]"
KILL "cm_b.png": KILL "cm_b.svg"
PRINT CodeConsole(Ean8Bars("9638507"), "blocks", 1);
PRINT "--- a sheet"
CodeSheet 2, 3, "100x80", 4, 2
CodeSheetAdd b
CodeSheetAdd g, "QR", 7
PRINT CodeSheetPages
CodeSheetSave "cm_sheet.svg"
PRINT _FILEEXISTS("cm_sheet.svg"); _FILEEXISTS("cm_sheet-2.svg"); _FILEEXISTS("cm_sheet-3.svg"); " "; CodeError
KILL "cm_sheet.svg": KILL "cm_sheet-2.svg"
PRINT "--- mistakes"
Bad "kind", CodeFile("gif", g)
Bad "no code", CodeFile("png", "hello")
Bad "nothing", CodeFile("png", "")
Bad "rows", CodeFile("png", "101" + CHR$(10) + "10" + CHR$(10))
Bad "too large", CodeFile("png", g, 100000)
Bad "too high", CodeFile("png", b, 2, 2000000000)
Bad "Thai in EPS", CodeFile("eps", g, 4, 0, "ไทย")
Bad "not UTF-8", CodeFile("png", g, 4, 0, CHR$(200))
CodeSave "cm_none.gif", g: Bad "file kind", ""
CodeSave "cm_none", g: Bad "no kind", ""
CodeShape "star": Bad "shape", ""
CodeShape "dots", "star": Bad "eyes", ""
CodeGradient 0, 0, "up": Bad "direction", ""
CodeLogo "cm_none.png": Bad "logo", ""
img = _NEWIMAGE(9, 9, 32): CodeLogoImage img, 90: Bad "logo size", "": _FREEIMAGE img
CodeFont "cm_none.ttf": Bad "font", ""
CodeDpi -1: Bad "dpi", ""
CodeSheet 0, 2: Bad "no columns", ""
CodeSheet 2, 2, "B9": Bad "paper", ""
CodeSheet 40, 40, "A6", 50: Bad "no room", ""
CodeSheetAdd g: Bad "no sheet", ""
CodeSheet 2, 2: CodeSheetAdd "x": Bad "sheet code", ""
CodeSheetSave "cm_none.png": Bad "empty sheet", ""
PRINT "width of nothing:"; CodeWidth(""); CodeHeight("x"); CodeImage("x")
SYSTEM

SUB Show (n$, s$)
    DIM i AS LONG, h AS LONG, t AS STRING, p AS LONG
    t = s$
    IF LEFT$(n$, 3) = "png" THEN ' how small the pixels are packed is up to the compressor
        p = INSTR(t, "IDAT")
        t = LEFT$(t, p - 5) + _INFLATE$(MID$(t, p + 4, CVL(MID$(t, p - 1, 1) + MID$(t, p - 2, 1) + MID$(t, p - 3, 1) + MID$(t, p - 4, 1))))
    END IF
    FOR i = 1 TO LEN(t): h = (h * 31 + ASC(t, i)) MOD 1000003: NEXT
    IF n$ = "png dots" THEN h = 0 ' soft edges may differ by one from one computer to another
    PRINT n$; LEN(t); h; CodeError
END SUB

SUB Bad (n$, s$)
    PRINT n$; ": ["; s$; "] "; CodeError
END SUB

FUNCTION Bytes$ (f$)
    DIM s AS STRING
    OPEN f$ FOR BINARY AS #1
    s = SPACE$(LOF(1))
    GET #1, , s
    CLOSE #1
    Bytes$ = s
END FUNCTION
