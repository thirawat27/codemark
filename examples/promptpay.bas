' A PromptPay QR code to pay a shop: the text of the code comes from the shop's
' PromptPay number and the amount (the siamtext package makes it with
' PromptPayPayload; here it is written out). Scan it with a Thai bank app.
'   qb run examples/promptpay.bas
'$IMPORT:'codemark'

' PromptPay 081-234-5678, 100.00 baht
payload$ = "00020101021229370016A000000677010111011300668123456785802TH53037645406100.006304BB8A"

SCREEN _NEWIMAGE(360, 440, 32)
_TITLE "PromptPay"
CLS , _RGB32(0, 61, 105)
COLOR _RGB32(255, 255, 255), _RGB32(0, 61, 105)
_PRINTSTRING (126, 16), "PromptPay"
QrDraw payload$, 40, 48, 8, 2, "M"
_PRINTSTRING (92, 372), "081-234-5678  100.00 THB"
_PRINTSTRING (104, 404), "Any key to close"
QrSavePng "promptpay.png", payload$
DO: _LIMIT 30: LOOP UNTIL INKEY$ <> ""
SYSTEM
