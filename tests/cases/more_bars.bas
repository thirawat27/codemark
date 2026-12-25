' The other barcodes: the bars, what CodeKind and CodeValue read in them, and mistakes.
' The bars were read with zxing-cpp.
'$IMPORT:'codemark_read'
$CONSOLE:ONLY
Show UpceBars("123456")
Show UpceBars("01234565")
PRINT UpceBars("012345000065") = UpceBars("0123456"); UpceBars("1123453") = UpceBars(UpceToUpca("1123453"))
FOR i = 0 TO 9: PRINT UpceToUpca("012345" + CHR$(48 + i)); " ";: NEXT: PRINT
Show Ean2Bars("42")
Show Ean5Bars("51299")
Show Ean13Bars("885012345678", "12")
Show Ean8Bars("9638507", "51299")
Show UpcaBars("03600029145", "07")
Show IsbnBars("0-306-40615-2")
Show IsbnBars("978-0-306-40615-7", "51299")
Show IssnBars("0317-8471", "03")
Show Code39Bars("CODE-39")
Show Code39Bars("CODE39", -1)
Show Code39Bars("aB1", 0, -1)
Show Code93Bars("CODE93")
Show Code93Bars("Code 93!")
Show CodabarBars("40156")
Show CodabarBars("b12-3:4c")
Show ItfBars("12345")
Show ItfBars("1234567", -1)
Show Itf14Bars("0001234567890")
Show Code128Bars("INV-2026-0042")
PRINT "same as before: "; Ean13Bars("885012345678") = Ean13Bars("885012345678", "")
PRINT "--- mistakes"
Show UpceBars("12345")
Show UpceBars("2123455")
Show UpceBars("01234564")
Show UpceBars("885012345678")
Show UpceBars("012345678905")
Show UpceToUpca("012345678905")
Show Ean2Bars("1")
Show Ean5Bars("1234x")
Show Ean13Bars("885012345678", "123")
Show IsbnBars("0-306-40615-3")
Show IsbnBars("8850123456787")
Show IssnBars("0317-8472")
Show IssnBars("0317-8471", "", "1")
Show Code39Bars("abc")
Show Code39Bars("ไทย", 0, -1)
Show Code93Bars("ไทย")
Show CodabarBars("A12X4A")
Show CodabarBars("A12")
Show ItfBars("12a")
Show Itf14Bars("00012345678906")
Show ItfBars(STRING$(2000, "1"))
Show ""
PRINT CodeKind("10110111"); "["; CodeError; "]"
PRINT CodeKind("hello"); "["; CodeError; "]"
SYSTEM

SUB Show (b$)
    IF b$ = "" THEN PRINT "none: "; CodeError: EXIT SUB
    IF LEFT$(b$, 1) <> "1" OR INSTR(b$, "2") > 0 THEN PRINT b$: EXIT SUB
    PRINT CodeKind(b$); " ["; CodeValue(b$); "]"; LEN(b$); " "; b$
END SUB
