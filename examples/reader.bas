' Reads the QR code or barcode in a picture: a screenshot, a scan, a saved code.
'   qb run examples/reader.bas picture.png
' Without a picture it makes one, a contact in a QR code, and reads that.
'$IMPORT:'codemark_phone'
'$IMPORT:'codemark_read'
$CONSOLE:ONLY

file$ = _TRIM$(COMMAND$)
IF file$ = "" THEN
    file$ = "contact.png"
    CodeSave file$, QrGrid(QrVcard("Ann Lee", "+66 81 234 5678", "ann@example.com")), 6, 0, "Ann Lee"
END IF

text$ = CodeRead(file$)
IF text$ = "" THEN PRINT "Nothing read: "; CodeError: SYSTEM 1
PRINT CodeFound; " in "; file$; ":"
PRINT text$
SYSTEM
