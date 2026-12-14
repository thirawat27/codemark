' Labels for a shop shelf: an EAN-13 barcode, a UPC-A, a Code 128 with the
' item's own code, and a QR code with a link. They are drawn in a window and
' saved as PNG files.
'   qb run examples/labels.bas
'$IMPORT:'codemark'

SCREEN _NEWIMAGE(640, 420, 32)
_TITLE "Labels"
CLS , _RGB32(240, 240, 240)
COLOR _RGB32(30, 30, 30), _RGB32(240, 240, 240)

ean$ = Ean13Bars("885012345678") ' the check digit is added
_PRINTSTRING (20, 16), "EAN-13 8850123456787 (Thailand: 885)"
BarDraw ean$, 20, 36, 2, 70
upc$ = UpcaBars("03600029145")
_PRINTSTRING (20, 126), "UPC-A 036000291452"
BarDraw upc$, 20, 146, 2, 70
item$ = Code128Bars("SHELF-A12-0042")
_PRINTSTRING (20, 236), "Code 128 SHELF-A12-0042"
BarDraw item$, 20, 256, 2, 70
_PRINTSTRING (400, 16), "QR: the item's page"
QrDraw "https://example.com/item/0042", 400, 36, 5, 4, "Q"

BarSavePng "ean13.png", ean$
BarSavePng "code128.png", item$, 2, 80
QrSavePng "item.png", "https://example.com/item/0042", 8, 4, "Q"
_PRINTSTRING (20, 380), "Saved ean13.png, code128.png and item.png. Any key to close."
DO: _LIMIT 30: LOOP UNTIL INKEY$ <> ""
SYSTEM
