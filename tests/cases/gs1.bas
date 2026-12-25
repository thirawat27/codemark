' GS1 data with application identifiers in GS1-128, QR and DataMatrix, and the checks.
'$IMPORT:'codemark_grids'
'$IMPORT:'codemark_read'
$CONSOLE:ONLY
Item "(01)09506000134352(17)261225(10)AB-12"
Item "(01)09506000134352(10)AB-12(21)987654"
Item "(00)106141412345678908"
Item "(01)09506000134352(3103)001250(3922)4599(422)764"
Item "(414)9506000134352(254)A/1(10)x\(1)"
Item "(8008)26122518(91)Free_text"
b$ = Gs1Bars("(01)09506000134352(17)261225(10)AB-12")
PRINT CodeKind(b$); LEN(b$); " "; b$
b$ = Gs1Bars("(10)A(99)1234567")
PRINT CodeKind(b$); LEN(b$); " "; b$
g$ = Gs1DataMatrixGrid("(01)09506000134352(10)AB-12(21)9")
PRINT CodeKind(g$); INSTR(g$, CHR$(10)) - 1; Sum(g$)
g$ = Gs1DataMatrixGrid("(01)09506000134352", "rectangle")
PRINT CodeKind(g$); INSTR(g$, CHR$(10)) - 1; Sum(g$)
g$ = Gs1QrGrid("(01)09506000134352(10)AB-12(21)9", "Q")
PRINT CodeKind(g$); QrVersion; Sum(g$); " "; CodeValue(g$) = Gs1Data("(01)09506000134352(10)AB-12(21)9")
PRINT "--- mistakes"
RESTORE wrong
DO
    READ t$: IF t$ = "END" THEN EXIT DO
    PRINT t$; ": ["; Gs1Bars(t$); Gs1QrGrid(t$); Gs1DataMatrixGrid(t$); "] "; CodeError
LOOP
wrong:
DATA "0109506000134352","(01","(05)123","(1)1","(01)09506000134353","(01)0950600013435","(01)095060001343521","(01)0950600013435X"
DATA "(17)261325","(17)260229","(7006)261200","(10)ไทย","(10)","(10)123456789012345678901","(3109)000001","(abc)1","(01)09506000134352x","END"
PRINT "leap year: "; Gs1Data("(17)280229"); " no day: "; Gs1Data("(17)261200")
PRINT "["; Gs1Bars("(10)12345678901234567890(21)12345678901234567890(22)123456"); "] "; CodeError
SYSTEM

SUB Item (t$)
    DIM d AS STRING, i AS LONG
    d = Gs1Data(t$)
    FOR i = 1 TO LEN(d)
        IF ASC(d, i) = 29 THEN ASC(d, i) = 124 ' |
    NEXT
    PRINT t$; " = "; d; " "; CodeError
END SUB

FUNCTION Sum& (g$)
    DIM i AS LONG, h AS LONG
    FOR i = 1 TO LEN(g$): h = (h * 31 + ASC(g$, i)) MOD 1000003: NEXT
    Sum& = h
END FUNCTION
