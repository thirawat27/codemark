' QR codes and bars drawn on an image, and QR codes as text.
'$IMPORT:'codemark'
$CONSOLE:ONLY
img& = _NEWIMAGE(400, 300, 32)
_DEST img&
QrDraw "draw me", 5, 7, 3, 2
ok = -1
FOR y = 0 TO QrSize - 1
    FOR x = 0 TO QrSize - 1
        _SOURCE img&
        dark = (POINT(5 + (x + 2) * 3 + 1, 7 + (y + 2) * 3 + 1) = _RGB32(0, 0, 0))
        IF dark <> QrDark(x, y) THEN ok = 0
    NEXT
NEXT
r1$ = "QrDraw matches QrDark:" + STR$(ok) + " corner is paper:" + STR$(POINT(5, 7) = _RGB32(255, 255, 255))
b$ = Ean8Bars("9638507")
BarDraw b$, 0, 200, 2, 30, 4, _RGB32(0, 0, 255), _RGB32(255, 255, 0)
ok = -1
FOR i = 1 TO LEN(b$)
    c~& = POINT((i - 1 + 4) * 2, 210)
    IF (MID$(b$, i, 1) = "1") <> (c~& = _RGB32(0, 0, 255)) THEN ok = 0
NEXT
r2$ = "BarDraw matches the bars:" + STR$(ok) + " quiet zone:" + STR$(POINT(1, 210) = _RGB32(255, 255, 0))
_DEST _CONSOLE
PRINT r1$: PRINT r2$
PRINT QrText("Hi", "L", "ascii", 1);
PRINT QrText("Hi", "L", "blocks", 2);
PRINT QrText("Hi", "L", "invert", 1);
PRINT "["; QrText("x", "Z"); "] "; CodeError
SYSTEM
