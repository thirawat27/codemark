'===============================================================================
' codemark_bars ('$IMPORT:'codemark_bars')
'===============================================================================
' More barcodes, as strings of 1 (a bar) and 0 (a space) like those of codemark:
'
'   '$IMPORT:'codemark_bars'
'   BarSavePng "book.png", IsbnBars("978-0-306-40615-7", "51299")
'   BarSavePng "part.png", Code39Bars("PART-42")
'   BarSavePng "box.png", Gs1Bars("(01)09506000134352(10)AB-12")
'
' UpceBars UpceToUpca IsbnBars IssnBars Code39Bars Code93Bars CodabarBars ItfBars Itf14Bars;
' for GS1 Gs1Data Gs1Bars Gs1QrGrid; and CodeKind, which says what a code is. The module
' brings codemark.
'
' Names that start with cm are the module's own and may change.
'===============================================================================

'$IMPORT:'codemark'

' the code looked at last: its rows, and for bars their kind, text and add-on
DIM SHARED cmgCols AS LONG, cmgRows AS LONG, cmgKind AS STRING, cmgValue AS STRING, cmgAddOn AS STRING

' the bars of the digit pairs of ITF
DIM SHARED cmgItf(0 TO 99) AS STRING

' The bars of a UPC-E code: 51 modules. Give 6 digits (number system 0), 7 (the number
' system 0 or 1 first), 8 (the check digit last, it is checked), or a UPC-A of 11 or 12
' digits that has the zeros to be shortened.
FUNCTION UpceBars$ (digits AS STRING, OPTIONAL addon AS STRING = "")
    DIM d AS STRING, r AS STRING, i AS LONG, par AS STRING, s AS STRING
    UpceBars$ = ""
    d = cmUpce$(digits): IF d = "" THEN EXIT FUNCTION
    par = MID$("GGGLLLGGLGLLGGLLGLGGLLLGGLGGLLGLLGGLGLLLGGGLGLGLGLGLLGGLLGLG", VAL(RIGHT$(d, 1)) * 6 + 1, 6)
    r = "101"
    FOR i = 1 TO 6
        s = MID$(par, i, 1)
        IF LEFT$(d, 1) = "1" THEN IF s = "G" THEN s = "L" ELSE s = "G"
        r = r + cmEanDigit$(MID$(d, i + 1, 1), s)
    NEXT
    UpceBars$ = cmWithAddOn$(r + "010101", addon)
END FUNCTION

' The 12 digits of the UPC-A that a UPC-E (6, 7 or 8 digits) stands for.
FUNCTION UpceToUpca$ (digits AS STRING)
    DIM d AS STRING
    UpceToUpca$ = ""
    IF LEN(digits) > 8 THEN cmgError = "give 6, 7 or 8 digits": EXIT FUNCTION
    d = cmUpce$(digits)
    IF d <> "" THEN UpceToUpca$ = cmUpceLong$(LEFT$(d, 7)) + RIGHT$(d, 1)
END FUNCTION

' The EAN-13 bars of a book: an ISBN of 13 digits (978 or 979) or the older 10, with or
' without hyphens. The check digit is checked. addon is 5 digits (or 2), or "".
FUNCTION IsbnBars$ (isbn AS STRING, OPTIONAL addon AS STRING = "")
    DIM d AS STRING, i AS LONG, sum AS LONG
    IsbnBars$ = "": cmgError = ""
    d = cmNoHyphens$(isbn)
    IF LEN(d) = 10 AND cmAllDigits(LEFT$(d, 9)) THEN
        FOR i = 1 TO 9: sum = sum + VAL(MID$(d, i, 1)) * (11 - i): NEXT
        i = (11 - sum MOD 11) MOD 11
        IF RIGHT$(d, 1) <> MID$("0123456789X", i + 1, 1) THEN cmgError = "the check digit should be " + MID$("0123456789X", i + 1, 1): EXIT FUNCTION
        IsbnBars$ = Ean13Bars$("978" + LEFT$(d, 9), addon)
    ELSEIF LEN(d) = 13 AND (LEFT$(d, 3) = "978" OR LEFT$(d, 3) = "979") THEN
        IsbnBars$ = Ean13Bars$(d, addon)
    ELSE
        cmgError = "an ISBN has 10 digits, or 13 that start with 978 or 979"
    END IF
END FUNCTION

' The EAN-13 bars of a magazine: its ISSN (8 characters, the last may be X), an add-on of 2
' or 5 digits for the issue, and the two digits of the variant.
FUNCTION IssnBars$ (issn AS STRING, OPTIONAL addon AS STRING = "", OPTIONAL variant AS STRING = "00")
    DIM d AS STRING, i AS LONG, sum AS LONG
    IssnBars$ = "": cmgError = ""
    d = cmNoHyphens$(issn)
    IF LEN(d) <> 8 OR NOT cmAllDigits(LEFT$(d, 7)) THEN cmgError = "an ISSN has 8 digits; the last may be X": EXIT FUNCTION
    FOR i = 1 TO 7: sum = sum + VAL(MID$(d, i, 1)) * (9 - i): NEXT
    i = (11 - sum MOD 11) MOD 11
    IF RIGHT$(d, 1) <> MID$("0123456789X", i + 1, 1) THEN cmgError = "the check digit should be " + MID$("0123456789X", i + 1, 1): EXIT FUNCTION
    IF LEN(variant) <> 2 OR NOT cmAllDigits(variant) THEN cmgError = "the variant is 2 digits": EXIT FUNCTION
    IssnBars$ = Ean13Bars$("977" + LEFT$(d, 7) + variant, addon)
END FUNCTION

' The bars of a Code 39 code: capitals, digits, space and - . $ / + %. check adds the check
' character (modulo 43). With fullAscii every character 0 to 127 can be used, small letters
' too, each of those as two symbols; the reader has to be set to it.
FUNCTION Code39Bars$ (text AS STRING, OPTIONAL check AS LONG = 0, OPTIONAL fullAscii AS LONG = 0)
    DIM t AS STRING, i AS LONG, sum AS LONG, r AS STRING, k AS LONG
    Code39Bars$ = "": cmgError = ""
    IF text = "" THEN cmgError = "there is no text": EXIT FUNCTION
    IF LEN(text) > 1000 THEN cmgError = "the text is too long": EXIT FUNCTION
    IF fullAscii THEN t = cmFullAscii$(text, 39) ELSE t = text
    IF t = "" THEN cmgError = "Code 39 takes the characters 0 to 127 only": EXIT FUNCTION
    FOR i = 1 TO LEN(t)
        k = INSTR(cmSigns$, MID$(t, i, 1))
        IF k = 0 THEN cmgError = "Code 39 takes capitals, digits, space and - . $ / + %": EXIT FUNCTION
        sum = sum + k - 1
        r = r + cmBar39$(k - 1) + "0"
    NEXT
    IF check THEN r = r + cmBar39$(sum MOD 43) + "0"
    Code39Bars$ = cmBar39$(43) + "0" + r + cmBar39$(43)
END FUNCTION

' The bars of a Code 93 code: every character 0 to 127, with its two check characters.
FUNCTION Code93Bars$ (text AS STRING)
    DIM t AS STRING, i AS LONG, k AS LONG, r AS STRING, n AS LONG, turn AS LONG, sum AS LONG, w AS LONG
    DIM v(0 TO 2100) AS LONG
    Code93Bars$ = "": cmgError = ""
    IF text = "" THEN cmgError = "there is no text": EXIT FUNCTION
    IF LEN(text) > 1000 THEN cmgError = "the text is too long": EXIT FUNCTION
    t = cmFullAscii$(text, 93)
    IF t = "" THEN cmgError = "Code 93 takes the characters 0 to 127 only": EXIT FUNCTION
    FOR i = 1 TO LEN(t)
        k = ASC(t, i)
        IF k < 4 THEN v(n) = 43 + k ELSE v(n) = INSTR(cmSigns$, MID$(t, i, 1)) - 1
        n = n + 1
    NEXT
    FOR turn = 0 TO 1 ' the check characters C and K
        sum = 0
        FOR i = 0 TO n - 1
            w = (n - 1 - i) MOD (20 - turn * 5) + 1
            sum = sum + v(i) * w
        NEXT
        v(n) = sum MOD 47: n = n + 1
    NEXT
    r = cmBar93$(47)
    FOR i = 0 TO n - 1: r = r + cmBar93$(v(i)): NEXT
    Code93Bars$ = r + cmBar93$(47) + "1"
END FUNCTION

' The bars of a Codabar code (libraries, blood banks): digits and - $ : / . + between two
' of the letters A to D. When text has no letters, start and finish are put around it.
FUNCTION CodabarBars$ (text AS STRING, OPTIONAL start AS STRING = "A", OPTIONAL finish AS STRING = "A")
    DIM t AS STRING, i AS LONG, k AS LONG, r AS STRING
    CodabarBars$ = "": cmgError = ""
    IF text = "" THEN cmgError = "there is no text": EXIT FUNCTION
    IF LEN(text) > 1000 THEN cmgError = "the text is too long": EXIT FUNCTION
    t = UCASE$(text)
    IF INSTR("ABCD", LEFT$(t, 1)) = 0 AND INSTR("ABCD", RIGHT$(t, 1)) = 0 THEN t = UCASE$(LEFT$(start, 1)) + t + UCASE$(LEFT$(finish, 1))
    IF LEN(t) < 3 THEN cmgError = "there is no text": EXIT FUNCTION
    FOR i = 1 TO LEN(t)
        k = INSTR("0123456789-$:/.+ABCD", MID$(t, i, 1))
        IF k = 0 OR ((i = 1 OR i = LEN(t)) <> (k > 16)) THEN cmgError = "Codabar takes digits and - $ : / . + between two of the letters A to D": EXIT FUNCTION
        IF i > 1 THEN r = r + "0"
        r = r + cmBarCodabar$(k - 1)
    NEXT
    CodabarBars$ = r
END FUNCTION

' The bars of an ITF code (Interleaved 2 of 5): digits in pairs, a 0 is put before an odd
' number of them. check adds a check digit as that of EAN.
FUNCTION ItfBars$ (digits AS STRING, OPTIONAL check AS LONG = 0)
    DIM d AS STRING, i AS LONG, k AS LONG, r AS STRING, a AS STRING, b AS STRING, w AS STRING
    ItfBars$ = "": cmgError = ""
    IF NOT cmAllDigits(digits) THEN cmgError = "ITF takes digits only": EXIT FUNCTION
    IF LEN(digits) > 1000 THEN cmgError = "the text is too long": EXIT FUNCTION
    d = digits
    IF check THEN d = d + cmN$(EanCheckDigit(d))
    IF LEN(d) MOD 2 THEN d = "0" + d
    w = "NNWWNWNNNWNWNNWWWNNNNNWNWWNWNNNWWNNNNNWWWNNWNNWNWN"
    r = "1010"
    FOR i = 1 TO LEN(d) STEP 2
        a = MID$(w, VAL(MID$(d, i, 1)) * 5 + 1, 5): b = MID$(w, VAL(MID$(d, i + 1, 1)) * 5 + 1, 5)
        FOR k = 1 TO 5
            IF MID$(a, k, 1) = "W" THEN r = r + "111" ELSE r = r + "1"
            IF MID$(b, k, 1) = "W" THEN r = r + "000" ELSE r = r + "0"
        NEXT
    NEXT
    ItfBars$ = r + "11101"
END FUNCTION

' The bars of an ITF-14 code, for the boxes that goods are sent in: 13 digits (the check
' digit is added) or 14 (it is checked).
FUNCTION Itf14Bars$ (digits AS STRING)
    DIM d AS STRING
    Itf14Bars$ = ""
    d = cmEanDigits$(digits, 14): IF d = "" THEN EXIT FUNCTION
    Itf14Bars$ = ItfBars$(d)
END FUNCTION

'-------------------------------------------------------------------------------
' GS1 data with application identifiers
'-------------------------------------------------------------------------------

' The data of a GS1 code from text with its application identifiers in brackets, as it is
' printed: "(01)09506000134352(17)261225(10)AB-12". The identifiers, the lengths, the
' characters, the check digits and the dates are checked; CHR$(29) is put where a value of
' any length ends. "" and CodeError when something is wrong. A bracket in a value is \(.
FUNCTION Gs1Data$ (text AS STRING)
    DIM p AS LONG, q AS LONG, ai AS STRING, v AS STRING, r AS STRING, spec AS STRING, c AS STRING
    Gs1Data$ = "": cmgError = ""
    p = 1
    IF LEFT$(text, 1) <> "(" THEN cmgError = "GS1 data starts with an application identifier in brackets, as (01)": EXIT FUNCTION
    DO WHILE p <= LEN(text)
        q = INSTR(p, text, ")")
        IF q = 0 THEN cmgError = "a bracket is not closed": EXIT FUNCTION
        ai = MID$(text, p + 1, q - p - 1)
        spec = cmGs1Spec$(ai)
        IF spec = "" THEN cmgError = "(" + LEFT$(ai, 20) + ") is not a GS1 application identifier": EXIT FUNCTION
        p = q + 1: v = ""
        DO WHILE p <= LEN(text)
            c = MID$(text, p, 1)
            IF c = "(" THEN EXIT DO
            IF c = "\" AND (MID$(text, p + 1, 1) = "(" OR MID$(text, p + 1, 1) = "\") THEN p = p + 1: c = MID$(text, p, 1)
            v = v + c: p = p + 1
        LOOP
        IF NOT cmGs1Check%(ai, spec, v) THEN EXIT FUNCTION
        r = r + ai + v
        IF LEFT$(spec, 1) <> "*" AND p <= LEN(text) THEN r = r + CHR$(29)
    LOOP
    Gs1Data$ = r
END FUNCTION

' The bars of a GS1-128 code; text as in Gs1Data, up to 48 characters of data.
FUNCTION Gs1Bars$ (text AS STRING)
    DIM d AS STRING
    Gs1Bars$ = ""
    d = Gs1Data$(text)
    IF d = "" THEN EXIT FUNCTION
    IF LEN(d) > 48 THEN cmgError = "a GS1-128 code holds up to 48 characters": EXIT FUNCTION
    Gs1Bars$ = cmCode128$(d, -1)
END FUNCTION

' The GS1 QR code of text as in Gs1Data.
FUNCTION Gs1QrGrid$ (text AS STRING, OPTIONAL level AS STRING = "M", OPTIONAL version AS LONG = 0)
    DIM d AS STRING, md AS LONG
    Gs1QrGrid$ = ""
    d = Gs1Data$(text)
    IF d = "" THEN cmgReady = 0: EXIT FUNCTION
    md = cmMode(d): IF md = 1 AND INSTR(d, "%") > 0 THEN md = 2
    IF cmQrBuild%("0101", md, d, level, version, -1) THEN Gs1QrGrid$ = cmSymbol$
END FUNCTION

'-------------------------------------------------------------------------------
' Which code it is
'-------------------------------------------------------------------------------

' Which code this is: "EAN-13", "EAN-8", "UPC-A", "UPC-E", "EAN-2", "EAN-5", "Code 128",
' "GS1-128", "Code 39", "Code 93", "Codabar", "ITF", "QR", "Micro QR", "Data Matrix",
' "PDF417" or "Aztec"; "" when it is none of these.
FUNCTION CodeKind$ (code AS STRING)
    CodeKind$ = "": cmgError = ""
    IF NOT cmShape%(code) THEN EXIT FUNCTION
    IF cmgRows > 1 THEN
        CodeKind$ = cmGridKind$(code)
    ELSEIF cmReadBars%(cmBarsOnly$(code)) THEN
        CodeKind$ = cmgKind
    ELSE
        cmgError = "this is not a code that can be read here"
    END IF
END FUNCTION

'-------------------------------------------------------------------------------
' The module's own: barcodes
'-------------------------------------------------------------------------------

' The number system and the 6 digits of a UPC-E with its check digit.
FUNCTION cmUpce$ (digits AS STRING)
    DIM d AS STRING, m AS STRING, p AS STRING, long1 AS STRING, c AS LONG
    cmUpce$ = "": cmgError = ""
    d = digits
    IF NOT cmAllDigits(d) THEN d = ""
    IF LEN(d) = 6 THEN d = "0" + d
    IF LEN(d) = 11 OR LEN(d) = 12 THEN ' a UPC-A with its zeros
        long1 = cmEanDigits$(d, 12): IF long1 = "" THEN EXIT FUNCTION
        m = MID$(long1, 2, 5): p = MID$(long1, 7, 5)
        IF MID$(m, 3) = "000" OR MID$(m, 3) = "100" OR MID$(m, 3) = "200" THEN
            IF LEFT$(p, 2) = "00" THEN d = LEFT$(m, 2) + RIGHT$(p, 3) + MID$(m, 3, 1) ELSE d = ""
        ELSEIF RIGHT$(m, 2) = "00" AND LEFT$(p, 3) = "000" THEN
            d = LEFT$(m, 3) + RIGHT$(p, 2) + "3"
        ELSEIF RIGHT$(m, 1) = "0" AND LEFT$(p, 4) = "0000" THEN
            d = LEFT$(m, 4) + RIGHT$(p, 1) + "4"
        ELSEIF p >= "00005" AND p <= "00009" THEN
            d = m + RIGHT$(p, 1)
        ELSE
            d = ""
        END IF
        IF d = "" OR LEFT$(long1, 1) > "1" THEN cmgError = "this UPC-A has no short form": EXIT FUNCTION
        cmUpce$ = LEFT$(long1, 1) + d + RIGHT$(long1, 1): EXIT FUNCTION
    END IF
    IF LEN(d) <> 7 AND LEN(d) <> 8 THEN cmgError = "give 6, 7 or 8 digits": EXIT FUNCTION
    IF LEFT$(d, 1) > "1" THEN cmgError = "the number system of a UPC-E is 0 or 1": EXIT FUNCTION
    c = EanCheckDigit(cmUpceLong$(LEFT$(d, 7)))
    IF LEN(d) = 8 AND VAL(RIGHT$(d, 1)) <> c THEN cmgError = "the check digit should be " + cmN$(c): EXIT FUNCTION
    cmUpce$ = LEFT$(d, 7) + cmN$(c)
END FUNCTION

' The 11 digits that a number system and 6 digits stand for.
FUNCTION cmUpceLong$ (d AS STRING)
    DIM a AS STRING, k AS STRING
    a = MID$(d, 2, 6): k = RIGHT$(a, 1)
    SELECT CASE k
        CASE "0", "1", "2": a = LEFT$(a, 2) + k + "0000" + MID$(a, 3, 3)
        CASE "3": a = LEFT$(a, 3) + "00000" + MID$(a, 4, 2)
        CASE "4": a = LEFT$(a, 4) + "00000" + MID$(a, 5, 1)
        CASE ELSE: a = LEFT$(a, 5) + "0000" + k
    END SELECT
    cmUpceLong$ = LEFT$(d, 1) + a
END FUNCTION

FUNCTION cmNoHyphens$ (s AS STRING)
    DIM i AS LONG, r AS STRING, c AS STRING
    FOR i = 1 TO LEN(s)
        c = MID$(s, i, 1)
        IF c <> "-" AND c <> " " THEN r = r + UCASE$(c)
    NEXT
    cmNoHyphens$ = r
END FUNCTION

' The characters of Code 39 and Code 93 in the order of their values.
FUNCTION cmSigns$
    cmSigns$ = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ-. $/+%"
END FUNCTION

' text with the characters that Code 39 or 93 does not have as pairs: a shift and a letter.
' In Code 93 the shifts $ % / + are the characters 0 to 3.
FUNCTION cmFullAscii$ (text AS STRING, kind AS LONG)
    DIM i AS LONG, a AS LONG, r AS STRING, s AS STRING, c AS STRING
    cmFullAscii$ = ""
    FOR i = 1 TO LEN(text)
        a = ASC(text, i): s = "": c = CHR$(a)
        SELECT CASE a
            CASE 0: s = "%": c = "U"
            CASE 1 TO 26: s = "$": c = CHR$(a + 64)
            CASE 27 TO 31: s = "%": c = CHR$(a + 38)
            CASE 33 TO 44: s = "/": c = CHR$(a + 32)
            CASE 47: s = "/": c = "O"
            CASE 58: s = "/": c = "Z"
            CASE 59 TO 63: s = "%": c = CHR$(a + 11)
            CASE 64: s = "%": c = "V"
            CASE 91 TO 95: s = "%": c = CHR$(a - 16)
            CASE 96: s = "%": c = "W"
            CASE 97 TO 122: s = "+": c = CHR$(a - 32)
            CASE 123 TO 127: s = "%": c = CHR$(a - 43)
            CASE IS > 127: EXIT FUNCTION
        END SELECT
        IF kind = 93 THEN
            IF INSTR("$%/+", CHR$(a)) THEN s = "": c = CHR$(a) ' Code 93 has these as they are
            IF s <> "" THEN s = CHR$(INSTR("$%/+", s) - 1)
        END IF
        r = r + s + c
    NEXT
    cmFullAscii$ = r
END FUNCTION

' The 15 modules of a character of Code 39 (value 0 to 42, 43 the start and stop *).
FUNCTION cmBar39$ (value AS LONG)
    DIM w AS LONG
    w = VAL("&H" + MID$("03412106116003113007002512406410904914801911805800D10C04C01C1030431420131120520071060460161810C11C00911900D00851840C40A80A208A02A094", value * 3 + 1, 3))
    cmBar39$ = cmWide$(w, 9)
END FUNCTION

' The modules of a character of Codabar.
FUNCTION cmBarCodabar$ (value AS LONG)
    cmBarCodabar$ = cmWide$(VAL("&H" + MID$("030609601242212430480C18455154151A290B0E", value * 2 + 1, 2)), 7)
END FUNCTION

' Bars and spaces in turn, from the highest of n bits: 1 is wide (3 modules).
FUNCTION cmWide$ (w AS LONG, n AS LONG)
    DIM i AS LONG, r AS STRING
    FOR i = n - 1 TO 0 STEP -1
        r = r + STRING$(1 - 2 * cmBit(w, i), 49 + ((n - 1 - i) MOD 2 = 1))
    NEXT
    cmWide$ = r
END FUNCTION

' The 9 modules of a character of Code 93 (value 0 to 46, 47 the start and stop).
FUNCTION cmBar93$ (value AS LONG)
    DIM t AS STRING
    t = "11414814414212812412215011210A1A81A41A219419218A16816416213411A15814C14612C1161B41B21AC1A619619A16C16613613A12E1D41D21CA16E1761AE1261DA1D613215E"
    cmBar93$ = cmBin$(VAL("&H" + MID$(t, value * 3 + 1, 3)), 9)
END FUNCTION

'-------------------------------------------------------------------------------
' The module's own: GS1 application identifiers
'-------------------------------------------------------------------------------

' What an identifier takes, from the GS1 Syntax Dictionary: "" when there is none. "*": its
' length is fixed and no separator follows. Then parts such as N14 (digits), X20- (1 to 20
' characters), with c a check digit, d a date (day 00 allowed), e a full date, o optional.
FUNCTION cmGs1Spec$ (ai AS STRING)
    DIM t AS STRING, p AS LONG, q AS LONG
    cmGs1Spec$ = ""
    IF LEN(ai) < 2 OR LEN(ai) > 4 OR NOT cmAllDigits(ai) THEN EXIT FUNCTION
    IF LEN(ai) = 4 THEN
        IF ai >= "3100" AND ai <= "3699" THEN ' measures: the last digit is the decimals
            IF VAL(MID$(ai, 3, 1)) <= VAL(MID$("697979", VAL(MID$(ai, 2, 1)), 1)) AND RIGHT$(ai, 1) <= "5" THEN cmGs1Spec$ = "*N6"
            EXIT FUNCTION
        END IF
        SELECT CASE VAL(ai)
            CASE 3900 TO 3909, 3920 TO 3929: cmGs1Spec$ = "N15-": EXIT FUNCTION
            CASE 3910 TO 3919, 3930 TO 3939: cmGs1Spec$ = "N3 N15-": EXIT FUNCTION
            CASE 3940 TO 3943: cmGs1Spec$ = "N4": EXIT FUNCTION
            CASE 3950 TO 3955: cmGs1Spec$ = "N6": EXIT FUNCTION
            CASE 7030 TO 7039: cmGs1Spec$ = "N3 X27-": EXIT FUNCTION
            CASE 7230 TO 7239: cmGs1Spec$ = "X2 X28-": EXIT FUNCTION
        END SELECT
    END IF
    IF LEN(ai) = 2 AND ai >= "91" THEN cmGs1Spec$ = "X90-": EXIT FUNCTION
    t = "|00*N18c|01*N14c|02*N14c|03*N14c|10X20-|11*N6d|12*N6d|13*N6d|15*N6d|16*N6d|17*N6d|20*N2|21X20-|22X20-|235X28-|240X30-|241X30-"
    t = t + "|242N6-|243X20-|250X30-|251X30-|253N13c X17-o|254X20-|255N13c N12-o|30N8-|37N8-|400X30-|401X30-|402N17c|403X30-"
    t = t + "|410*N13c|411*N13c|412*N13c|413*N13c|414*N13c|415*N13c|416*N13c|417*N13c|420X20-|421N3 X9-|422N3|423N3 N3o N3o N3o N3o"
    t = t + "|424N3|425N3 N3o N3o N3o N3o|426N3|427X3-|4300X35-|4301X35-|4302X70-|4303X70-|4304X70-|4305X70-|4306X70-|4307X2|4308X30-"
    t = t + "|4309N20|4310X35-|4311X35-|4312X70-|4313X70-|4314X70-|4315X70-|4316X70-|4317X2|4318X20-|4319X30-|4320X35-|4321N1|4322N1|4323N1"
    t = t + "|4324N6d N4|4325N6d N4|4326N6e|4330N6 X1o|4331N6 X1o|4332N6 X1o|4333N6 X1o|7001N13|7002X30-|7003N6e N4|7004N4-|7005X12-|7006N6e"
    t = t + "|7007N6e N6eo|7008X3-|7009X10-|7010X2-|7011N6e N4o|7020X20-|7021X20-|7022X20-|7023X30-|7040N1 X3|7041X4-"
    t = t + "|710X20-|711X20-|712X20-|713X20-|714X20-|715X20-|716X20-|717X20-|7240X20-|7241N2|7242X25-|7250N8|7251N12|7252N1|7253X40-|7254X40-"
    t = t + "|7255X10-|7256X90-|7257X70-|7258X3|7259X40-|8001N14|8002X20-|8003N14c X16-o|8004X30-|8005N6|8006N14c N4|8007X34-|8008N8 N2o N2o"
    t = t + "|8009X50-|8010Y30-|8011N12-|8012X20-|8013X25-|8014X25-|8017N18c|8018N18c|8019N10-|8020X25-|8026N14c N4|8030Z90-|8040N15|8041N15"
    t = t + "|8042N32|8043N18 N2-o|8110X70-|8111N4|8112X70-|8200X70-|90X30-|"
    p = INSTR(t, "|" + ai)
    DO WHILE p > 0 ' |80 is not the 8001 that starts with it
        IF INSTR("*NXYZ", MID$(t, p + 1 + LEN(ai), 1)) THEN EXIT DO
        p = INSTR(p + 1, t, "|" + ai)
    LOOP
    IF p = 0 THEN EXIT FUNCTION
    p = p + 1 + LEN(ai): q = INSTR(p, t, "|")
    cmGs1Spec$ = MID$(t, p, q - p)
END FUNCTION

' Checks value v of identifier ai against its parts.
FUNCTION cmGs1Check% (ai AS STRING, spec AS STRING, v AS STRING)
    DIM p AS LONG, q AS LONG, s AS STRING, n AS LONG, at AS LONG, part AS STRING, i AS LONG, signs AS STRING, flags AS STRING, d AS LONG, m AS LONG
    cmGs1Check% = 0
    p = 1: at = 1
    IF LEFT$(spec, 1) = "*" THEN p = 2
    DO WHILE p <= LEN(spec)
        q = INSTR(p, spec + " ", " ")
        s = MID$(spec, p, q - p): p = q + 1
        n = VAL(MID$(s, 2)): flags = MID$(s, 2 + LEN(cmN$(n)))
        part = MID$(v, at, n): at = at + LEN(part)
        IF part = "" AND INSTR(flags, "o") > 0 THEN _CONTINUE
        IF part = "" OR (LEN(part) < n AND INSTR(flags, "-") = 0) THEN cmgError = "(" + ai + ") is too short": EXIT FUNCTION
        signs = "0123456789"
        IF LEFT$(s, 1) <> "N" THEN signs = signs + "ABCDEFGHIJKLMNOPQRSTUVWXYZ-"
        IF LEFT$(s, 1) = "Y" THEN signs = signs + "#/"
        IF LEFT$(s, 1) = "Z" OR LEFT$(s, 1) = "X" THEN signs = signs + "abcdefghijklmnopqrstuvwxyz_="
        IF LEFT$(s, 1) = "X" THEN signs = signs + CHR$(34) + "!%&'()*+,./:;<>?"
        FOR i = 1 TO LEN(part)
            IF INSTR(signs, MID$(part, i, 1)) = 0 THEN
                IF LEFT$(s, 1) = "N" THEN cmgError = "(" + ai + ") takes digits only" ELSE cmgError = "(" + ai + ") has a character that GS1 does not allow"
                EXIT FUNCTION
            END IF
        NEXT
        IF INSTR(flags, "c") THEN
            i = EanCheckDigit(LEFT$(part, LEN(part) - 1))
            IF i <> VAL(RIGHT$(part, 1)) THEN cmgError = "(" + ai + "): the check digit should be " + cmN$(i): EXIT FUNCTION
        END IF
        IF INSTR(flags, "d") > 0 OR INSTR(flags, "e") > 0 THEN
            m = VAL(MID$(part, 3, 2)): d = VAL(MID$(part, 5, 2))
            IF m < 1 OR m > 12 THEN m = 1: d = 99
            IF d > cmMonthDays&(2000 + VAL(LEFT$(part, 2)), m) OR (d = 0 AND INSTR(flags, "e") > 0) THEN cmgError = "(" + ai + ") is a date: year, month, day, as 261231": EXIT FUNCTION
        END IF
    LOOP
    IF at <= LEN(v) THEN cmgError = "(" + ai + ") is too long": EXIT FUNCTION
    cmGs1Check% = -1
END FUNCTION

'-------------------------------------------------------------------------------
' The module's own: what a code is and what its bars say
'-------------------------------------------------------------------------------

' Looks at the rows of a code: sets cmgCols and cmgRows; 0 and CodeError when it has other
' characters than 1 and 0 or rows of different lengths. "" keeps the error there is.
FUNCTION cmShape% (code AS STRING)
    DIM i AS LONG, w AS LONG, a AS LONG
    cmShape% = 0: cmgCols = 0: cmgRows = 0
    IF code = "" THEN
        IF cmgError = "" THEN cmgError = "there is no code"
        EXIT FUNCTION
    END IF
    w = INSTR(code, CHR$(10)) - 1
    IF w < 0 THEN w = LEN(code)
    IF w > 0 THEN
        FOR i = 1 TO LEN(code)
            a = ASC(code, i)
            IF i MOD (w + 1) = 0 THEN
                IF a <> 10 THEN EXIT FOR
            ELSEIF a <> 48 AND a <> 49 THEN
                EXIT FOR
            END IF
        NEXT
    END IF
    IF w = 0 OR i <= LEN(code) OR (LEN(code) MOD (w + 1) <> 0 AND (LEN(code) + 1) MOD (w + 1) <> 0) THEN cmgError = "this is not a code: rows of 1 and 0 are": EXIT FUNCTION
    cmgCols = w: cmgRows = (LEN(code) + 1) \ (w + 1)
    cmShape% = -1
END FUNCTION

FUNCTION cmBarsOnly$ (code AS STRING)
    IF RIGHT$(code, 1) = CHR$(10) THEN cmBarsOnly$ = LEFT$(code, LEN(code) - 1) ELSE cmBarsOnly$ = code
END FUNCTION

' The kind of a code with rows, after cmShape.
FUNCTION cmGridKind$ (code AS STRING)
    DIM w AS LONG, m AS LONG, finder AS LONG, i AS LONG
    w = cmgCols
    IF LEFT$(code, 17) = "11111111010101000" THEN cmGridKind$ = "PDF417": EXIT FUNCTION
    finder = w >= 11 AND cmgRows >= 11
    IF finder THEN finder = LEFT$(code, 8) = "11111110" AND MID$(code, w + 2, 8) = "10000010" AND MID$(code, (w + 1) * 3 + 1, 8) = "10111010"
    IF finder AND w = cmgRows THEN
        IF w <= 17 AND w MOD 2 = 1 THEN cmGridKind$ = "Micro QR": EXIT FUNCTION
        IF w >= 21 AND w <= 177 AND w MOD 4 = 1 THEN cmGridKind$ = "QR": EXIT FUNCTION
    END IF
    IF w MOD 2 = 0 AND cmgRows MOD 2 = 0 THEN
        IF LEFT$(code, 4) = "1010" AND MID$(code, (cmgRows - 1) * (w + 1) + 1, w) = STRING$(w, "1") THEN cmGridKind$ = "Data Matrix"
    ELSEIF w = cmgRows AND w >= 15 AND w MOD 2 = 1 THEN
        m = w \ 2: finder = -1
        FOR i = 0 TO 4 ' rings round the middle
            IF ASC(code, m * (w + 1) + m + 1 + i) - 48 <> 1 - i MOD 2 THEN finder = 0
        NEXT
        IF finder THEN cmGridKind$ = "Aztec"
    END IF
END FUNCTION

' Reads bars: the kind, the text and the add-on in cmgKind, cmgValue and cmgAddOn.
FUNCTION cmReadBars% (bars AS STRING)
    DIM n AS LONG, main AS LONG, rest AS STRING, i AS LONG
    cmReadBars% = 0: cmgKind = "": cmgValue = "": cmgAddOn = ""
    n = LEN(bars)
    IF n < 20 THEN EXIT FUNCTION
    cmInit
    ' an EAN or UPC, alone or with an add-on after 5 to 14 spaces
    FOR i = 0 TO 2
        main = VAL(MID$("956751", i * 2 + 1, 2))
        IF n = main OR (n >= main + 25 AND n <= main + 61) THEN
            IF cmReadEan%(LEFT$(bars, main)) THEN
                IF n = main THEN cmReadBars% = -1: EXIT FUNCTION
                rest = MID$(bars, main + 1)
                IF INSTR(rest, "1") >= 6 THEN
                    cmgAddOn = cmReadAddOn$(MID$(rest, INSTR(rest, "1")))
                    IF cmgAddOn <> "" THEN cmReadBars% = -1: EXIT FUNCTION
                END IF
            END IF
        END IF
    NEXT
    cmgValue = cmReadAddOn$(bars)
    IF cmgValue <> "" THEN cmgKind = "EAN-" + cmN$(LEN(cmgValue)): cmReadBars% = -1: EXIT FUNCTION
    IF cmRead128%(bars) THEN cmReadBars% = -1: EXIT FUNCTION
    IF cmRead39%(bars) THEN cmReadBars% = -1: EXIT FUNCTION
    IF cmRead93%(bars) THEN cmReadBars% = -1: EXIT FUNCTION
    IF cmReadItf%(bars) THEN cmReadBars% = -1: EXIT FUNCTION
    IF cmReadCodabar%(bars) THEN cmReadBars% = -1: EXIT FUNCTION
    cmgKind = "": cmgValue = ""
END FUNCTION

' The digit that 7 modules are, and its set (L, G or R) in set1; -1 for none.
FUNCTION cmEanDigitOf& (m AS STRING, set1 AS STRING)
    DIM i AS LONG, k AS LONG
    FOR k = 1 TO 3
        set1 = MID$("LGR", k, 1)
        FOR i = 0 TO 9
            IF cmEanDigit$(CHR$(48 + i), set1) = m THEN cmEanDigitOf& = i: EXIT FUNCTION
        NEXT
    NEXT
    cmEanDigitOf& = -1
END FUNCTION

FUNCTION cmReadEan% (b AS STRING)
    DIM i AS LONG, k AS LONG, n AS LONG, v AS STRING, sets AS STRING, s AS STRING, t AS STRING
    cmReadEan% = 0
    n = 6: IF LEN(b) = 67 THEN n = 4
    FOR i = 1 TO n
        k = cmEanDigitOf&(MID$(b, i * 7 - 3, 7), s): IF k < 0 THEN EXIT FUNCTION
        v = v + CHR$(48 + k): sets = sets + s
    NEXT
    IF LEN(b) = 51 THEN
        FOR i = 0 TO 19 ' number system and check digit are in the sets
            t = cmUpce$(CHR$(48 + i \ 10) + v)
            IF RIGHT$(t, 1) = CHR$(48 + i MOD 10) THEN IF UpceBars$(t) = b THEN cmgKind = "UPC-E": cmgValue = t: cmReadEan% = -1: EXIT FUNCTION
        NEXT
        EXIT FUNCTION
    END IF
    FOR i = 1 TO n
        k = cmEanDigitOf&(MID$(b, n * 7 + i * 7 + 2, 7), s): IF k < 0 THEN EXIT FUNCTION
        v = v + CHR$(48 + k)
    NEXT
    IF n = 4 THEN
        IF Ean8Bars$(v) = b THEN cmgKind = "EAN-8": cmgValue = v: cmReadEan% = -1
        EXIT FUNCTION
    END IF
    FOR i = 0 TO 9
        IF cmEanDigits$(CHR$(48 + i) + v, 13) <> "" THEN
            IF Ean13Bars$(CHR$(48 + i) + v) = b THEN
                cmgKind = "EAN-13": cmgValue = CHR$(48 + i) + v
                IF i = 0 THEN cmgKind = "UPC-A": cmgValue = v
                cmReadEan% = -1: EXIT FUNCTION
            END IF
        END IF
    NEXT
END FUNCTION

FUNCTION cmReadAddOn$ (b AS STRING)
    DIM v AS STRING, i AS LONG, k AS LONG, s AS STRING
    cmReadAddOn$ = ""
    IF LEN(b) <> 20 AND LEN(b) <> 47 THEN EXIT FUNCTION
    FOR i = 0 TO (LEN(b) - 4) \ 9
        k = cmEanDigitOf&(MID$(b, 5 + i * 9, 7), s): IF k < 0 THEN EXIT FUNCTION
        v = v + CHR$(48 + k)
    NEXT
    IF LEN(v) = 2 THEN s = Ean2Bars$(v) ELSE s = Ean5Bars$(v)
    IF s = b THEN cmReadAddOn$ = v
END FUNCTION

FUNCTION cmRead128% (b AS STRING)
    DIM n AS LONG, i AS LONG, k AS LONG, v AS LONG, sum AS LONG, set1 AS LONG, r AS STRING, gs1 AS LONG, shift1 AS LONG, now1 AS LONG
    cmRead128% = 0
    n = (LEN(b) - 13) \ 11
    IF n < 3 OR LEN(b) <> n * 11 + 13 OR RIGHT$(b, 13) <> cmgC128(106) THEN EXIT FUNCTION
    FOR i = 0 TO n - 1
        v = -1
        FOR k = 0 TO 105
            IF cmgC128(k) = MID$(b, i * 11 + 1, 11) THEN v = k: EXIT FOR
        NEXT
        IF v < 0 OR (i = 0) <> (v > 102) THEN EXIT FUNCTION
        IF i = n - 1 THEN EXIT FOR
        IF i = 0 THEN
            sum = v: set1 = v - 103 ' 0 A, 1 B, 2 C
        ELSE
            sum = sum + i * v
            now1 = set1: IF shift1 THEN now1 = 1 - set1: shift1 = 0
            IF v = 102 THEN
                IF i = 1 THEN gs1 = -1 ELSE r = r + CHR$(29)
            ELSEIF now1 = 2 THEN
                IF v < 100 THEN r = r + RIGHT$("0" + cmN$(v), 2) ELSE set1 = 101 - v
            ELSEIF v < 96 THEN
                IF now1 = 0 AND v > 63 THEN r = r + CHR$(v - 64) ELSE r = r + CHR$(v + 32)
            ELSEIF v = 98 THEN
                shift1 = -1
            ELSEIF v = 99 THEN
                set1 = 2
            ELSEIF v = 100 AND set1 = 0 THEN
                set1 = 1
            ELSEIF v = 101 AND set1 = 1 THEN
                set1 = 0
            END IF
        END IF
    NEXT
    IF sum MOD 103 <> v OR r = "" THEN EXIT FUNCTION
    cmgKind = "Code 128": IF gs1 THEN cmgKind = "GS1-128"
    cmgValue = r
    cmRead128% = -1
END FUNCTION

FUNCTION cmRead39% (b AS STRING)
    DIM i AS LONG, k AS LONG, r AS STRING, m AS STRING
    cmRead39% = 0
    IF LEN(b) MOD 16 <> 15 OR LEN(b) < 47 THEN EXIT FUNCTION
    m = cmBar39$(43)
    IF LEFT$(b, 15) <> m OR RIGHT$(b, 15) <> m THEN EXIT FUNCTION
    FOR i = 17 TO LEN(b) - 16 STEP 16
        FOR k = 0 TO 42
            IF cmBar39$(k) = MID$(b, i, 15) THEN EXIT FOR
        NEXT
        IF k > 42 THEN EXIT FUNCTION
        r = r + MID$(cmSigns$, k + 1, 1)
    NEXT
    cmgKind = "Code 39": cmgValue = r: cmRead39% = -1
END FUNCTION

FUNCTION cmRead93% (b AS STRING)
    DIM i AS LONG, k AS LONG, r AS STRING, s AS LONG, n AS LONG, p AS LONG
    cmRead93% = 0
    IF LEN(b) MOD 9 <> 1 OR LEN(b) < 46 THEN EXIT FUNCTION
    IF LEFT$(b, 9) <> cmBar93$(47) OR RIGHT$(b, 10) <> cmBar93$(47) + "1" THEN EXIT FUNCTION
    n = LEN(b) \ 9 - 4: s = -1
    FOR i = 1 TO n
        FOR k = 0 TO 46
            IF cmBar93$(k) = MID$(b, i * 9 + 1, 9) THEN EXIT FOR
        NEXT
        IF k > 46 THEN EXIT FUNCTION
        IF k > 42 THEN
            s = k - 43
        ELSEIF s >= 0 THEN
            p = k + 55 ' the letter after a shift
            SELECT CASE s
                CASE 0: r = r + CHR$(p - 64)
                CASE 2: IF p = 90 THEN r = r + ":" ELSE r = r + CHR$(p - 32)
                CASE 3: r = r + CHR$(p + 32)
                CASE ELSE: r = r + CHR$(cmPercentSign&(p))
            END SELECT
            s = -1
        ELSE
            r = r + MID$(cmSigns$, k + 1, 1)
        END IF
    NEXT
    IF r = "" THEN EXIT FUNCTION
    IF Code93Bars$(r) <> b THEN EXIT FUNCTION ' the check characters too
    cmgKind = "Code 93": cmgValue = r: cmRead93% = -1
END FUNCTION

' The character that % and letter p stand for.
FUNCTION cmPercentSign& (p AS LONG)
    SELECT CASE p
        CASE 65 TO 69: cmPercentSign& = p - 38
        CASE 70 TO 74: cmPercentSign& = p - 11
        CASE 75 TO 79: cmPercentSign& = p + 16
        CASE 80 TO 84: cmPercentSign& = p + 43
        CASE 86: cmPercentSign& = 64
        CASE 87: cmPercentSign& = 96
        CASE ELSE: cmPercentSign& = 0
    END SELECT
END FUNCTION

FUNCTION cmReadItf% (b AS STRING)
    DIM i AS LONG, j AS LONG, r AS STRING, one AS STRING
    cmReadItf% = 0
    ' start 4, stop 5, two digits 18 modules
    IF LEN(b) < 27 OR (LEN(b) - 9) MOD 18 <> 0 OR LEN(b) > 9009 THEN EXIT FUNCTION
    IF LEFT$(b, 4) <> "1010" OR RIGHT$(b, 5) <> "11101" THEN EXIT FUNCTION
    FOR i = 5 TO LEN(b) - 5 STEP 18
        FOR j = 0 TO 99
            one = cmgItf(j)
            IF one = "" THEN one = MID$(ItfBars$(RIGHT$("0" + cmN$(j), 2)), 5, 18): cmgItf(j) = one
            IF one = MID$(b, i, 18) THEN EXIT FOR
        NEXT
        IF j > 99 THEN EXIT FUNCTION
        r = r + RIGHT$("0" + cmN$(j), 2)
    NEXT
    cmgKind = "ITF": cmgValue = r: cmReadItf% = -1
END FUNCTION

FUNCTION cmReadCodabar% (b AS STRING)
    DIM p AS LONG, k AS LONG, r AS STRING, s AS STRING
    cmReadCodabar% = 0
    p = 1
    DO WHILE p <= LEN(b)
        FOR k = 0 TO 19
            s = cmBarCodabar$(k)
            IF MID$(b, p, LEN(s)) = s AND MID$(b + "00", p + LEN(s), 2) <> "01" THEN EXIT FOR
            IF MID$(b, p, LEN(s) + 2) = s + "01" THEN EXIT FOR
        NEXT
        IF k > 19 THEN EXIT FUNCTION
        r = r + MID$("0123456789-$:/.+ABCD", k + 1, 1)
        p = p + LEN(s) + 1
    LOOP
    IF LEN(r) < 3 THEN EXIT FUNCTION
    IF CodabarBars$(r) <> b THEN EXIT FUNCTION
    cmgKind = "Codabar": cmgValue = r: cmReadCodabar% = -1
END FUNCTION

FUNCTION cmIsAscii% (text AS STRING)
    DIM i AS LONG
    cmIsAscii% = 0
    FOR i = 1 TO LEN(text)
        IF ASC(text, i) > 127 THEN EXIT FUNCTION
    NEXT
    cmIsAscii% = -1
END FUNCTION

FUNCTION cmSmaller& (a AS LONG, b AS LONG)
    IF a < b THEN cmSmaller& = a ELSE cmSmaller& = b
END FUNCTION

FUNCTION cmMost& (a AS LONG, b AS LONG)
    IF a > b THEN cmMost& = a ELSE cmMost& = b
END FUNCTION
