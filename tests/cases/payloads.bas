' The texts that a phone acts on: Wi-Fi, contacts, mail, SMS, calls, places, events and web
' addresses, with signs that need care, and mistakes.
'$IMPORT:'codemark_phone'
'$IMPORT:'codemark_read'
$CONSOLE:ONLY
Show QrWifi("Home", "secret123")
Show QrWifi("A;B\C:D,E" + CHR$(34), "p;w", "wep", -1)
Show QrWifi("บ้านเรา")
Show QrVcard("Somchai Jaidee", "+66 81 234 5678", "somchai@example.com", "QB, Ltd; TH", "Dev", "https://example.com", "1 Rama I Rd," + CHR$(10) + "Bangkok")
Show QrVcard("สมชาย ใจดี")
Show QrMeCard("Jaidee,Somchai", "0812345678", "s@example.com", "https://example.com", "1; Rama I", "two" + CHR$(10) + "lines")
Show QrMail("a.b+c@example.com")
Show QrMail("a@example.com", "Hello & goodbye", "Line 1" + CHR$(10) + "ไทย?")
Show QrMail("a@example.com", "", "only text")
Show QrSms("081-234 5678", "Hi: there")
Show QrSms("+66 (81) 234.5678")
Show QrPhone("+66 81-234-5678")
Show QrGeo(13.756331, 100.501765)
Show QrGeo(-0.5, -180)
Show QrGeo(0, 0.0000001)
Show QrEvent("Meeting; room 2", "2026-12-31 18:00", "2027-01-01 01:30", "Bangkok, TH", "Bring" + CHR$(10) + "tea")
Show QrEvent("สงกรานต์", "2027-04-13", "2027-04-15")
Show QrEvent("New year", "2026-12-31", "2026-12-31")
Show QrEvent("Leap", "2028-02-28", "2028-02-28")
Show QrUrl("example.com")
Show QrUrl("http://example.com/สินค้า ใหม่?q=ก&x=1%20#top")
PRINT "--- mistakes"
Show QrWifi("")
Show QrWifi("x", "y", "wpa9")
Show QrVcard("")
Show QrMeCard("")
Show QrMail("nobody")
Show QrMail("nobody@")
Show QrSms("call me")
Show QrPhone("")
Show QrPhone("+")
Show QrPhone("12+3")
Show QrGeo(91, 0)
Show QrGeo(0, -180.5)
Show QrEvent("", "2026-12-31")
Show QrEvent("x", "31/12/2026")
Show QrEvent("x", "2026-02-29")
Show QrEvent("x", "2026-12-31 24:00")
Show QrEvent("x", "2026-12-31", "2026-12-30")
Show QrEvent("x", "2026-12-31 10:00", "2026-12-31 09:00")
Show QrEvent("x", "2026-12-31 10:00", "2026-12-31")
Show QrUrl("")
Show QrUrl("https://ไทย.com/")
SYSTEM

SUB Show (t$)
    DIM i AS LONG, r AS STRING
    IF t$ = "" THEN PRINT "none: "; CodeError: EXIT SUB
    FOR i = 1 TO LEN(t$)
        SELECT CASE ASC(t$, i)
            CASE 13: r = r + "<CR>"
            CASE 10: r = r + "<LF>"
            CASE ELSE: r = r + MID$(t$, i, 1)
        END SELECT
    NEXT
    PRINT r
    IF CodeValue(QrGrid(t$)) <> t$ THEN PRINT "  the QR code of it is wrong: "; CodeError
END SUB
