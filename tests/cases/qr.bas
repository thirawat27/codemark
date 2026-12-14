' QR matrices: digits, capitals, bytes (Thai UTF-8), version information
' (version 7 and up), the four levels, and texts that do not fit.
'$IMPORT:'codemark'
$CONSOLE:ONLY
Dump "HELLO WORLD", "Q"
Dump "01234567", "M"
Dump "สวัสดี", "L"
Dump STRING$(130, "a"), "M"
Dump "https://example.com", "H"
FOR i = 1 TO 4
    READ lv$
    ok = QrMake("The same text at every level", lv$)
    PRINT lv$; QrVersion; QrMask; QrSize
NEXT
DATA L,M,Q,H
PRINT QrMake(STRING$(7089, "1"), "L"); QrVersion; QrSize
PRINT QrMake(STRING$(7090, "1"), "L"); " "; CodeError
PRINT QrMake(STRING$(2953, "x"), "L"); QrVersion
PRINT QrMake(STRING$(2954, "x"), "L"); " "; CodeError
PRINT QrMake("x", "Z"); " "; CodeError
PRINT QrDark(-1, 0); QrDark(0, 999)
SYSTEM

SUB Dump (t$, lv$)
    IF NOT QrMake(t$, lv$) THEN PRINT "no: "; CodeError: EXIT SUB
    PRINT "version"; QrVersion; " mask"; QrMask; " size"; QrSize; " level "; lv$
    FOR y = 0 TO QrSize - 1
        r$ = ""
        FOR x = 0 TO QrSize - 1
            IF QrDark(x, y) THEN r$ = r$ + "#" ELSE r$ = r$ + "."
        NEXT
        PRINT r$
    NEXT
END SUB
