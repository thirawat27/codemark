'===============================================================================
' codemark_phone ('$IMPORT:'codemark_phone')
'===============================================================================
' What a phone does with a QR code: the text to put in it.
'
'   '$IMPORT:'codemark_phone'
'   QrSavePng "wifi.png", QrWifi("Shop", "secret123")
'   QrSavePng "ann.png", QrVcard("Ann Lee", "+66 81 234 5678", "ann@example.com")
'
' QrWifi QrVcard QrMeCard QrMail QrSms QrPhone QrGeo QrEvent QrUrl. Signs that need it are
' escaped; "" and CodeError when something is wrong. The module brings codemark.
'
' Names that start with cm are the module's own and may change.
'===============================================================================

'$IMPORT:'codemark'

' Joins a Wi-Fi network: security is "WPA" (WPA, WPA2 and WPA3), "WEP" or "nopass".
FUNCTION QrWifi$ (network AS STRING, OPTIONAL password AS STRING = "", OPTIONAL security AS STRING = "WPA", OPTIONAL hidden AS LONG = 0)
    DIM s AS STRING, r AS STRING
    QrWifi$ = "": cmgError = ""
    IF network = "" THEN cmgError = "the network has no name": EXIT FUNCTION
    s = UCASE$(security)
    IF password = "" OR s = "NOPASS" OR s = "" THEN s = "nopass"
    IF s <> "WPA" AND s <> "WEP" AND s <> "nopass" THEN cmgError = "the security is WPA, WEP or nopass": EXIT FUNCTION
    r = "WIFI:T:" + s + ";S:" + cmEscape$(network, "\;,:" + CHR$(34)) + ";"
    IF s <> "nopass" THEN r = r + "P:" + cmEscape$(password, "\;,:" + CHR$(34)) + ";"
    IF hidden THEN r = r + "H:true;"
    QrWifi$ = r + ";"
END FUNCTION

' Adds a contact, as a vCard 3.0. What is "" is left out.
FUNCTION QrVcard$ (who AS STRING, OPTIONAL phone AS STRING = "", OPTIONAL email AS STRING = "", OPTIONAL company AS STRING = "", OPTIONAL job AS STRING = "", OPTIONAL web AS STRING = "", OPTIONAL address AS STRING = "")
    DIM r AS STRING, nl AS STRING
    QrVcard$ = "": cmgError = ""
    IF who = "" THEN cmgError = "the contact has no name": EXIT FUNCTION
    nl = CHR$(13) + CHR$(10)
    r = "BEGIN:VCARD" + nl + "VERSION:3.0" + nl + "N:" + cmEscapeLine$(who) + ";;;;" + nl + "FN:" + cmEscapeLine$(who) + nl
    IF company <> "" THEN r = r + "ORG:" + cmEscapeLine$(company) + nl
    IF job <> "" THEN r = r + "TITLE:" + cmEscapeLine$(job) + nl
    IF phone <> "" THEN r = r + "TEL:" + cmEscapeLine$(phone) + nl
    IF email <> "" THEN r = r + "EMAIL:" + cmEscapeLine$(email) + nl
    IF web <> "" THEN r = r + "URL:" + cmOneLine$(web) + nl
    IF address <> "" THEN r = r + "ADR:;;" + cmEscapeLine$(address) + ";;;;" + nl
    QrVcard$ = r + "END:VCARD"
END FUNCTION

' Adds a contact, as a MeCard: shorter than a vCard, so the QR code is smaller.
FUNCTION QrMeCard$ (who AS STRING, OPTIONAL phone AS STRING = "", OPTIONAL email AS STRING = "", OPTIONAL web AS STRING = "", OPTIONAL address AS STRING = "", OPTIONAL note AS STRING = "")
    DIM r AS STRING
    QrMeCard$ = "": cmgError = ""
    IF who = "" THEN cmgError = "the contact has no name": EXIT FUNCTION
    r = "MECARD:N:" + cmEscape$(cmOneLine$(who), "\:;") + ";"
    IF address <> "" THEN r = r + "ADR:" + cmEscape$(cmOneLine$(address), "\:;") + ";"
    IF phone <> "" THEN r = r + "TEL:" + cmEscape$(cmOneLine$(phone), "\:;") + ";"
    IF email <> "" THEN r = r + "EMAIL:" + cmEscape$(cmOneLine$(email), "\:;") + ";"
    IF web <> "" THEN r = r + "URL:" + cmEscape$(cmOneLine$(web), "\:;") + ";"
    IF note <> "" THEN r = r + "NOTE:" + cmEscape$(cmOneLine$(note), "\:;") + ";"
    QrMeCard$ = r + ";"
END FUNCTION

' Writes an e-mail.
FUNCTION QrMail$ (address AS STRING, OPTIONAL subject AS STRING = "", OPTIONAL body AS STRING = "")
    DIM r AS STRING, s AS STRING
    QrMail$ = "": cmgError = ""
    IF INSTR(address, "@") < 2 OR INSTR(address, "@") = LEN(address) THEN cmgError = "the e-mail address is not right": EXIT FUNCTION
    r = "mailto:" + cmPercent$(address, "@,+")
    s = "?"
    IF subject <> "" THEN r = r + s + "subject=" + cmPercent$(subject, ""): s = "&"
    IF body <> "" THEN r = r + s + "body=" + cmPercent$(cmCrLf$(body), "")
    QrMail$ = r
END FUNCTION

' Writes an SMS to number.
FUNCTION QrSms$ (number AS STRING, OPTIONAL message AS STRING = "")
    DIM n AS STRING
    QrSms$ = ""
    n = cmPhone$(number): IF n = "" THEN EXIT FUNCTION
    IF message = "" THEN QrSms$ = "SMSTO:" + n ELSE QrSms$ = "SMSTO:" + n + ":" + message
END FUNCTION

' Calls number.
FUNCTION QrPhone$ (number AS STRING)
    DIM n AS STRING
    QrPhone$ = ""
    n = cmPhone$(number): IF n <> "" THEN QrPhone$ = "tel:" + n
END FUNCTION

' Shows a place on the map.
FUNCTION QrGeo$ (latitude AS DOUBLE, longitude AS DOUBLE)
    QrGeo$ = "": cmgError = ""
    IF NOT (latitude >= -90 AND latitude <= 90 AND longitude >= -180 AND longitude <= 180) THEN cmgError = "the latitude is -90 to 90, the longitude -180 to 180": EXIT FUNCTION
    QrGeo$ = "geo:" + cmDegrees$(latitude) + "," + cmDegrees$(longitude)
END FUNCTION

' Adds an event to the calendar. start and finish are "2026-12-31 18:00" (the time where
' the phone is) or "2026-12-31" for a whole day, finish the last day; finish may be "".
FUNCTION QrEvent$ (what AS STRING, start AS STRING, OPTIONAL finish AS STRING = "", OPTIONAL place AS STRING = "", OPTIONAL notes AS STRING = "")
    DIM r AS STRING, a AS STRING, b AS STRING, nl AS STRING
    QrEvent$ = "": cmgError = ""
    IF what = "" THEN cmgError = "the event has no name": EXIT FUNCTION
    a = cmWhen$(start, 0): IF a = "" THEN EXIT FUNCTION
    IF finish <> "" THEN
        b = cmWhen$(finish, -1): IF b = "" THEN EXIT FUNCTION
        IF LEN(a) <> LEN(b) THEN cmgError = "give both days a time, or none": EXIT FUNCTION
        IF b < a OR (LEFT$(a, 1) = ";" AND b = a) THEN cmgError = "the event ends before it starts": EXIT FUNCTION
    END IF
    nl = CHR$(13) + CHR$(10)
    r = "BEGIN:VEVENT" + nl + "SUMMARY:" + cmEscapeLine$(what) + nl + "DTSTART" + a + nl
    IF b <> "" THEN r = r + "DTEND" + b + nl
    IF place <> "" THEN r = r + "LOCATION:" + cmEscapeLine$(place) + nl
    IF notes <> "" THEN r = r + "DESCRIPTION:" + cmEscapeLine$(notes) + nl
    QrEvent$ = r + "END:VEVENT"
END FUNCTION

' Opens a web page: https:// is put before an address without it, and spaces, Thai and
' other letters in the path are written the way a web address has them.
FUNCTION QrUrl$ (url AS STRING)
    DIM u AS STRING, p AS LONG, q AS LONG, i AS LONG, host AS STRING
    QrUrl$ = "": cmgError = ""
    u = _TRIM$(url)
    IF INSTR(u, "://") = 0 THEN u = "https://" + u
    p = INSTR(u, "://") + 3
    q = LEN(u) + 1
    FOR i = p TO LEN(u)
        IF INSTR("/?#", MID$(u, i, 1)) THEN q = i: EXIT FOR
    NEXT
    host = MID$(u, p, q - p)
    IF host = "" THEN cmgError = "the web address has no host": EXIT FUNCTION
    FOR i = 1 TO LEN(host)
        IF ASC(host, i) <= 32 OR ASC(host, i) > 126 THEN cmgError = "write the host of the web address in ASCII (xn--...)": EXIT FUNCTION
    NEXT
    QrUrl$ = LEFT$(u, q - 1) + cmPercent$(MID$(u, q), "%/?#[]@!$&'()*+,;=:")
END FUNCTION

'-------------------------------------------------------------------------------
' The module's own
'-------------------------------------------------------------------------------

' text with a backslash before each of the characters in signs.
FUNCTION cmEscape$ (text AS STRING, signs AS STRING)
    DIM i AS LONG, r AS STRING, c AS STRING
    FOR i = 1 TO LEN(text)
        c = MID$(text, i, 1)
        IF INSTR(signs, c) THEN r = r + "\"
        r = r + c
    NEXT
    cmEscape$ = r
END FUNCTION

' text without line ends.
FUNCTION cmOneLine$ (text AS STRING)
    DIM i AS LONG, r AS STRING
    FOR i = 1 TO LEN(text)
        IF ASC(text, i) >= 32 THEN r = r + MID$(text, i, 1)
    NEXT
    cmOneLine$ = r
END FUNCTION

' text for a line of a vCard or a calendar: \ , ; get a backslash, a line end is \n.
FUNCTION cmEscapeLine$ (text AS STRING)
    DIM i AS LONG, r AS STRING, a AS LONG
    FOR i = 1 TO LEN(text)
        a = ASC(text, i)
        SELECT CASE a
            CASE 10: r = r + "\n"
            CASE 44, 59, 92: r = r + "\" + CHR$(a)
            CASE IS >= 32: r = r + CHR$(a)
        END SELECT
    NEXT
    cmEscapeLine$ = r
END FUNCTION

' text as in a web address: letters, digits, - . _ ~ and the characters in keep stay.
FUNCTION cmPercent$ (text AS STRING, keep AS STRING)
    DIM i AS LONG, r AS STRING, c AS STRING
    FOR i = 1 TO LEN(text)
        c = MID$(text, i, 1)
        IF INSTR("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~" + keep, c) THEN r = r + c ELSE r = r + "%" + RIGHT$("0" + HEX$(ASC(c)), 2)
    NEXT
    cmPercent$ = r
END FUNCTION

' text with every line end as CR LF.
FUNCTION cmCrLf$ (text AS STRING)
    DIM i AS LONG, r AS STRING, c AS STRING
    FOR i = 1 TO LEN(text)
        c = MID$(text, i, 1)
        IF c = CHR$(10) THEN r = r + CHR$(13) + CHR$(10) ELSE IF c <> CHR$(13) THEN r = r + c
    NEXT
    cmCrLf$ = r
END FUNCTION

' A phone number without spaces, brackets and hyphens; "" when it has other signs.
FUNCTION cmPhone$ (number AS STRING)
    DIM i AS LONG, r AS STRING, c AS STRING
    cmPhone$ = "": cmgError = ""
    FOR i = 1 TO LEN(number)
        c = MID$(number, i, 1)
        IF INSTR("0123456789*#", c) > 0 OR (c = "+" AND r = "") THEN
            r = r + c
        ELSEIF INSTR(" -().", c) = 0 THEN
            r = "": EXIT FOR
        END IF
    NEXT
    IF r = "" OR r = "+" THEN cmgError = "the phone number is not right": EXIT FUNCTION
    cmPhone$ = r
END FUNCTION

' Degrees with at most 6 digits after the point, without an exponent.
FUNCTION cmDegrees$ (v AS DOUBLE)
    DIM n AS LONG, s AS STRING, r AS STRING
    n = CLNG(ABS(v) * 1000000)
    s = RIGHT$("000000" + cmN$(n MOD 1000000), 6)
    DO WHILE RIGHT$(s, 1) = "0": s = LEFT$(s, LEN(s) - 1): LOOP
    r = cmN$(n \ 1000000)
    IF s <> "" THEN r = r + "." + s
    IF v < 0 AND n > 0 THEN r = "-" + r
    cmDegrees$ = r
END FUNCTION

' ":20261231T180000" from "2026-12-31 18:00", or ";VALUE=DATE:20261231" from a day; the end
' of whole days is written as the day after.
FUNCTION cmWhen$ (s AS STRING, isEnd AS LONG)
    DIM t AS STRING, y AS LONG, m AS LONG, d AS LONG
    cmWhen$ = ""
    cmgError = "a day is written 2026-12-31, with a time 2026-12-31 18:00"
    t = _TRIM$(s)
    IF LEN(t) <> 10 AND LEN(t) <> 16 THEN EXIT FUNCTION
    IF NOT cmAllDigits(LEFT$(t, 4) + MID$(t, 6, 2) + MID$(t, 9, 2)) OR MID$(t, 5, 1) <> "-" OR MID$(t, 8, 1) <> "-" THEN EXIT FUNCTION
    y = VAL(LEFT$(t, 4)): m = VAL(MID$(t, 6, 2)): d = VAL(MID$(t, 9, 2))
    IF m < 1 OR m > 12 OR d < 1 THEN EXIT FUNCTION
    IF d > cmMonthDays&(y, m) THEN EXIT FUNCTION
    IF LEN(t) = 16 THEN
        IF INSTR(" T", MID$(t, 11, 1)) = 0 OR MID$(t, 14, 1) <> ":" OR NOT cmAllDigits(MID$(t, 12, 2) + MID$(t, 15, 2)) THEN EXIT FUNCTION
        IF VAL(MID$(t, 12, 2)) > 23 OR VAL(MID$(t, 15, 2)) > 59 THEN EXIT FUNCTION
        cmWhen$ = ":" + LEFT$(t, 4) + MID$(t, 6, 2) + MID$(t, 9, 2) + "T" + MID$(t, 12, 2) + MID$(t, 15, 2) + "00"
    ELSE
        IF isEnd THEN
            d = d + 1
            IF d > cmMonthDays&(y, m) THEN d = 1: m = m + 1
            IF m > 12 THEN m = 1: y = y + 1
        END IF
        cmWhen$ = ";VALUE=DATE:" + RIGHT$("000" + cmN$(y), 4) + RIGHT$("0" + cmN$(m), 2) + RIGHT$("0" + cmN$(d), 2)
    END IF
    cmgError = ""
END FUNCTION
