' Codes with rows: QR with a version, a mask, an ECI and in parts, Micro QR, Data Matrix,
' PDF417 and Aztec, and texts and sizes that do not fit. The rows were read back with
' zxing-cpp, the parts of the QR code with OpenCV.
'$IMPORT:'codemark_grids'
$CONSOLE:ONLY
Dump "QR 1 mask 5", QrGrid("FORCED", "L", 1, 5)
PRINT QrVersion; QrMask; QrSize
PRINT QrMake("FORCED", "L", 7); QrVersion; " same without: "; QrMake("FORCED", "L") = QrMake("FORCED", "L", 0, -1, -1); QrVersion
PRINT QrGrid("FORCED", "L") = QrGrid("FORCED", "L", 1, QrMask)
Sum "QR ECI 26", QrGrid("สวัสดี", "M", 0, -1, 26)
FOR i = 1 TO 3: Sum "part" + STR$(i), QrPartGrid("สวัสดี ชาวโลก, a long text", i, 3): NEXT
Dump "M1", MicroQrGrid("12345")
Dump "M2-L", MicroQrGrid("AB12", "L")
Dump "M3-L", MicroQrGrid("ไทย", "L", 3)
Bad "M3-M", MicroQrGrid("ไทย", "M", 3)
Sum "M4-Q", MicroQrGrid("Micro", "Q")
Dump "Data Matrix", DataMatrixGrid("A-0042")
Dump "Data Matrix 8x18", DataMatrixGrid("12345", "rectangle")
Sum "Data Matrix ไทย", DataMatrixGrid("ไทย")
Sum "Data Matrix C40", DataMatrixGrid("THE QUICK BROWN FOX JUMPS")
Sum "Data Matrix Text", DataMatrixGrid("the quick brown fox jumps")
Sum "Data Matrix 144", DataMatrixGrid(STRING$(3000, "7"))
Dump "PDF417", Pdf417Grid("Hi", 1, 0)
Sum "PDF417 mixed", Pdf417Grid("Text, 12345678901234567890 ไทย")
Sum "PDF417 9 columns", Pdf417Grid(STRING$(300, "x"), 9, 5)
Dump "Aztec", AztecGrid("Aztec")
Sum "Aztec ไทย", AztecGrid("ไทย Aztec 2026, (ok)")
Sum "Aztec full", AztecGrid(STRING$(900, "a"), 40)
PRINT "--- what cannot be"
Bad "version", QrGrid("a", "M", 41)
Bad "too small", QrGrid(STRING$(100, "a"), "M", 2)
Bad "mask", QrGrid("a", "M", 0, 8)
Bad "eci", QrGrid("a", "M", 0, -1, 1000000)
Bad "level", QrGrid("a", "X")
PRINT QrSize; QrVersion
Bad "parts", QrPartGrid("abc", 1, 17)
Bad "part", QrPartGrid("abc", 4, 3)
Bad "short", QrPartGrid("ab", 1, 3)
Bad "micro level", MicroQrGrid("1", "H")
Bad "micro long", MicroQrGrid("this is too long")
Bad "micro version", MicroQrGrid("1", "", 5)
Bad "micro none", MicroQrGrid("")
Bad "matrix none", DataMatrixGrid("")
Bad "matrix shape", DataMatrixGrid("a", "11x11")
Bad "matrix long", DataMatrixGrid(STRING$(80, "x"), "rectangle")
Bad "matrix huge", DataMatrixGrid(STRING$(100000, "1"))
Bad "pdf none", Pdf417Grid("")
Bad "pdf columns", Pdf417Grid("a", 31)
Bad "pdf level", Pdf417Grid("a", 0, 9)
Bad "pdf long", Pdf417Grid(STRING$(2500, "x"))
Bad "aztec none", AztecGrid("")
Bad "aztec percent", AztecGrid("a", 91)
Bad "aztec long", AztecGrid(STRING$(3800, "x"))
SYSTEM

SUB Dump (n$, g$)
    DIM i AS LONG
    PRINT n$; " "; CodeKind(g$); " "; CodeError
    FOR i = 1 TO LEN(g$)
        IF ASC(g$, i) = 49 THEN ASC(g$, i) = 35 ELSE IF ASC(g$, i) = 48 THEN ASC(g$, i) = 46
    NEXT
    PRINT g$;
END SUB

SUB Sum (n$, g$)
    DIM i AS LONG, h AS LONG, w AS LONG
    FOR i = 1 TO LEN(g$): h = (h * 31 + ASC(g$, i)) MOD 1000003: NEXT
    w = INSTR(g$, CHR$(10)) - 1
    PRINT n$; ": "; CodeKind(g$); w; "x"; LEN(g$) / (w + 1); h; CodeError
END SUB

SUB Bad (n$, g$)
    PRINT n$; ": ["; g$; "] "; CodeError
END SUB
