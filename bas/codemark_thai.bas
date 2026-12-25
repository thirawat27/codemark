'===============================================================================
' codemark_thai ('$IMPORT:'codemark_thai')
'===============================================================================
' PromptPay QR codes and Thai captions, on top of codemark and the siamtext package:
'
'   '$IMPORT:'codemark_thai'
'   CodeSave "pay.png", PromptPayGrid("081-234-5678", 100), 8, 0, PromptPayCaption("081-234-5678", 100)
'   PRINT CodeConsoleText(PromptPayGrid("081-234-5678"), "สแกนเพื่อจ่ายเงิน")
'
' siamtext makes the text of the payment, writes the number and the amount and measures
' Thai text; codemark makes and draws the code. Both can be used directly too: this module
' imports them.
'
' Names that start with cm are the module's own and may change.
'===============================================================================

'$IMPORT:'codemark_draw'
'$IMPORT:'siamtext'

' The PromptPay QR code that pays target (a mobile number, a Thai ID or tax number, an
' e-wallet ID) as rows of 1 and 0, for CodeDraw, CodeSave and the other Code statements.
' With an amount of 0 the one who pays types it. "" and CodeError when target or the amount
' is not right.
FUNCTION PromptPayGrid$ (target AS STRING, OPTIONAL amount AS DOUBLE = 0, OPTIONAL level AS STRING = "M")
    DIM t AS STRING
    PromptPayGrid$ = "": cmgError = "": cmgReady = 0
    IF amount < 0 THEN cmgError = "the amount is below 0": EXIT FUNCTION
    t = PromptPayPayload(target, amount)
    IF t = "" THEN
        IF PromptPayPayload(target) = "" THEN cmgError = "this is no PromptPay number" ELSE cmgError = "the amount cannot be paid with PromptPay"
        EXIT FUNCTION
    END IF
    PromptPayGrid$ = QrGrid(t, level)
END FUNCTION

' The line to print under the code: "081-234-5678  1,250.00 บาท", without an amount only
' the number. "" when target is no PromptPay number.
FUNCTION PromptPayCaption$ (target AS STRING, OPTIONAL amount AS DOUBLE = 0)
    DIM r AS STRING
    PromptPayCaption$ = "": cmgError = ""
    IF PromptPayPayload(target) = "" THEN cmgError = "this is no PromptPay number": EXIT FUNCTION
    r = ArabicDigits(target)
    IF ThaiPhoneValid(r) THEN
        r = ThaiPhoneFormat(r)
    ELSEIF ThaiIdValid(r) THEN
        r = ThaiIdFormat(r)
    END IF
    IF amount > 0 THEN r = r + "  " + ThaiMoney(amount) + " บาท"
    PromptPayCaption$ = r
END FUNCTION

' Any code as lines of text for a console, as CodeConsole, with a caption in the middle
' under it. Thai vowels and tone marks take no column, so Thai captions stand in the middle
' too. A caption can have more lines, with CHR$(10) between.
FUNCTION CodeConsoleText$ (code AS STRING, caption AS STRING, OPTIONAL style AS STRING = "blocks", OPTIONAL border AS LONG = -1)
    DIM r AS STRING, w AS LONG, p AS LONG, q AS LONG, t AS STRING, one AS STRING
    CodeConsoleText$ = ""
    r = CodeConsole(code, style, border)
    IF r = "" THEN EXIT FUNCTION
    w = ThaiWidth(LEFT$(r, INSTR(r, CHR$(10)) - 1))
    t = caption + CHR$(10): p = 1
    DO WHILE caption <> "" AND p <= LEN(t)
        q = INSTR(p, t, CHR$(10))
        one = MID$(t, p, q - p)
        IF one <> "" THEN one = ThaiPadLeft(one, (w + ThaiWidth(one)) \ 2)
        r = r + one + CHR$(10)
        p = q + 1
    LOOP
    CodeConsoleText$ = r
END FUNCTION
