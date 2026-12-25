' codemark and siamtext in one program, checked with qbtest: PromptPay codes, Thai captions,
' and the readers and styles of codemark.
'$IMPORT:'codemark_read'
'$IMPORT:'codemark_thai'
'$IMPORT:'qbtest'
$CONSOLE:ONLY
DIM img AS LONG, logo AS LONG, g AS STRING
TestTiming 0

TestGroup "PromptPay"
Test "the code holds the payment that siamtext makes"
g = PromptPayGrid("081-234-5678", 100)
ExpectText CodeError, ""
ExpectText CodeValue(g), PromptPayPayload("0812345678", 100)
ExpectText CodeValue(PromptPayGrid("๐๘๑ ๒๓๔ ๕๖๗๘")), PromptPayPayload("0812345678")
Test "a wrong number or amount makes no code"
ExpectText PromptPayGrid("081-234-567"), ""
ExpectText CodeError, "this is no PromptPay number"
ExpectEqual QrSize, 0
ExpectText PromptPayGrid("081-234-5678", 0.001), ""
ExpectText CodeError, "the amount cannot be paid with PromptPay"
ExpectText PromptPayGrid("081-234-5678", -5), ""
ExpectText CodeError, "the amount is below 0"
Test "the caption"
ExpectText PromptPayCaption("0812345678", 1250), "081-234-5678  1,250.00 บาท"
ExpectText PromptPayCaption("1111111111119"), "1-1111-11111-11-9"
ExpectText PromptPayCaption("nobody"), ""

TestGroup "Console"
Test "a Thai caption stands in the middle"
g = CodeConsoleText("101" + CHR$(10) + "010" + CHR$(10) + "101" + CHR$(10), "น้ำ", "ascii", 1)
ExpectEndsWith g, CHR$(10) + "    น้ำ" + CHR$(10)
ExpectText CodeConsoleText("no code", "x"), ""

TestGroup "Pictures"
Test "a picture is read back"
g = QrGrid("สวัสดี codemark", "H")
CodeSave "cm_read.png", g, 5
ExpectText CodeError, ""
ExpectText CodeRead("cm_read.png"), "สวัสดี codemark"
ExpectText CodeFound, "QR"
KILL "cm_read.png"
Test "a code with a style and a logo stays readable"
logo = _NEWIMAGE(60, 60, 32)
CodeLogoImage logo, 20
CodeShape "round", "circle"
CodeGradient _RGB32(120, 0, 160), _RGB32(0, 90, 200)
Expect CodeReadable(g, 8)
Test "a logo that hides too much is refused"
CodeLogoImage logo, 40
ExpectText CodeFile("png", g, 8), ""
ExpectContains CodeError, "the logo hides too much"
CodePlain
Test "barcodes are read from pictures"
img = CodeImage(Ean13Bars("885012345678", "12"), 2)
ExpectText CodeReadImage(img), "8850123456787 12"
_FREEIMAGE img
Test "what is no code"
ExpectText CodeRead("cm_none.png"), ""
ExpectText CodeError, "there is no file cm_none.png"
img = _NEWIMAGE(200, 200, 32)
ExpectText CodeReadImage(img), ""
_FREEIMAGE img
TestDone
