' EAN-13, EAN-8, UPC-A and Code 128 bars, check digits and mistakes.
'$IMPORT:'codemark'
$CONSOLE:ONLY
PRINT EanCheckDigit("400638133393"); EanCheckDigit("9638507"); EanCheckDigit("03600029145"); EanCheckDigit("12a")
PRINT EanValid("4006381333931"); EanValid("4006381333932"); EanValid("96385074"); EanValid("036000291452"); EanValid("abc")
PRINT Ean13Bars("400638133393")
PRINT Ean13Bars("4006381333931")
PRINT "[" + Ean13Bars("4006381333930") + "] " + CodeError
PRINT "[" + Ean13Bars("12345") + "] " + CodeError
PRINT Ean8Bars("9638507")
PRINT UpcaBars("03600029145")
FOR i = 1 TO 9
    READ t$
    b$ = Code128Bars(t$)
    PRINT t$; LEN(b$); " "; b$
NEXT
DATA "INV-2026-0042","1234567890","12345","Hello World","A1234B","AB12345678CD","0","~ ok","x1234567y"
PRINT "[" + Code128Bars("ไทย") + "] " + CodeError
PRINT "[" + Code128Bars("") + "] " + CodeError
SYSTEM
