' Things that go wrong: they set CodeError, and the program goes on. Also colours that let the
' paper through.
'$IMPORT:'codemark_read'
$CONSOLE:ONLY
DIM q AS STRING, e AS STRING, img AS LONG, old AS LONG

q = QrGrid("Hello", "H"): e = Ean13Bars("885012345678")

PRINT "ink with alpha on a paper without:"
CodeColor _RGBA32(0, 0, 0, 128), _RGB32(255, 255, 255)
img = CodeImage(q, 4, 0, "", 4): old = _SOURCE: _SOURCE img
PRINT LEN(CodeFile("png", q, 4)) > 0; _RED32(POINT(17, 17)); _RED32(POINT(2, 2)); CodeError
_SOURCE old: _FREEIMAGE img
CodeGradient _RGBA32(200, 0, 0, 128), _RGBA32(0, 0, 200, 128)
PRINT LEN(CodeFile("bmp", q, 4)); CodeError
CodePlain

PRINT "files that cannot be written:"
QrSavePng "no-folder/a.png", "Hello": PRINT CodeError
QrSaveSvg "", "Hello": PRINT CodeError
BarSavePng "no-folder/a.png", e: PRINT CodeError
CodeSave "no-folder/a.bmp", q: PRINT CodeError
CodeSheet 2, 2: CodeSheetAdd q, "", 9: CodeDpi 60: CodeSheetSave "no-folder/a.png": PRINT CodeError
CodePlain

PRINT "pictures that are too large:"
PRINT LEN(QrPng("Hello", 100000)); CodeError
PRINT LEN(QrPng("Hello", 1, 2000000000)); CodeError
PRINT LEN(BarPng(e, 100000, 100000)); CodeError
PRINT LEN(CodeFile("png", q, 100000)); CodeError
PRINT LEN(QrText("Hello", "M", "ascii", 100000)); CodeError
PRINT LEFT$(BarSvg(e, 2000000000, 60, 0), 60); CodeError
PRINT LEN(BarPng(e)) > 0; "["; CodeError; "]"

PRINT "images that are none:"
PRINT CodeReadImage(-9999); CodeError
CodeLogoImage -9999: PRINT CodeError
img = _NEWIMAGE(80, 25, 0): PRINT CodeReadImage(img); CodeError
CodeLogoImage img: PRINT CodeError
img = _NEWIMAGE(200, 200, 32): PRINT CodeReadImage(img); CodeError
SYSTEM
