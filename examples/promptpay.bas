' A PromptPay QR code to pay a shop, with the number and the amount under it. Scan it with a
' Thai bank app. siamtext makes the text of the payment, codemark_thai puts it in a QR code.
'   qbit install codemark      (siamtext comes with it)
'   qb run examples/promptpay.bas
'$IMPORT:'codemark_thai'

shop$ = "081-234-5678": amount# = 100
pay$ = PromptPayGrid(shop$, amount#)
caption$ = shop$ + "  " + ThaiMoney(amount#) + " baht"

SCREEN _NEWIMAGE(400, 480, 32)
_TITLE "PromptPay"
CLS , _RGB32(0, 61, 105)
COLOR _RGB32(255, 255, 255), _RGB32(0, 61, 105)
_PRINTSTRING (164, 16), "PromptPay"
CodeColor _RGB32(0, 61, 105)
CodeDraw pay$, (400 - CodeWidth(pay$, 9, 0, caption$)) \ 2, 48, 9, 0, caption$
_PRINTSTRING (136, 452), "Any key to close"
CodeSave "promptpay.png", pay$, 9, 0, caption$
DO: _LIMIT 30: LOOP UNTIL INKEY$ <> ""
SYSTEM
