' Labels for a shop shelf: an EAN-13 barcode, a UPC-A, a Code 128 with the item's own code,
' and a QR code with a link. They are drawn in a window and saved as PNG files; then a sheet
' of 24 labels is made and put in a PDF to print.
'   qbit install codemark pagecraft
'   qb run examples/labels.bas
'$IMPORT:'codemark_draw'
'$IMPORT:'pagecraft'

SCREEN _NEWIMAGE(640, 440, 32)
_TITLE "Labels"
CLS , _RGB32(240, 240, 240)
COLOR _RGB32(30, 30, 30), _RGB32(240, 240, 240)

ean$ = Ean13Bars("885012345678") ' the check digit is added
_PRINTSTRING (20, 16), "EAN-13 (Thailand: 885)"
CodeDraw ean$, 20, 36, 2, 60
upc$ = UpcaBars("03600029145")
_PRINTSTRING (20, 126), "UPC-A"
CodeDraw upc$, 20, 146, 2, 60
item$ = Code128Bars("SHELF-A12-0042")
_PRINTSTRING (20, 236), "Code 128"
CodeDraw item$, 20, 256, 2, 60
link$ = QrGrid("https://example.com/item/0042", "Q")
_PRINTSTRING (400, 16), "QR: the item's page"
CodeDraw link$, 400, 36, 5, 0, "Fish sauce 45 baht"

BarSavePng "ean13.png", ean$
BarSavePng "code128.png", item$, 2, 80
QrSavePng "item.png", "https://example.com/item/0042", 8, 4, "Q"

' the sheet: 3 columns and 8 rows on A4
CodeSheet 3, 8, "A4", 14
CodeSheetAdd ean$, "auto", 12
CodeSheetAdd item$, "auto", 6
CodeSheetAdd link$, "Fish sauce 45 baht", 6
CodeSheetSave "labels.png"

PdfNew
PdfPage
PdfImage "labels.png", 0, 0, 210, 297
PdfFont "Helvetica", 9
PdfText 14, 6, "Shelf labels, printed on " + DATE$
PdfSave "labels.pdf"

_PRINTSTRING (20, 390), "Saved ean13.png, code128.png, item.png, labels.png"
_PRINTSTRING (20, 410), "and labels.pdf. Any key to close."
DO: _LIMIT 30: LOOP UNTIL INKEY$ <> ""
SYSTEM
