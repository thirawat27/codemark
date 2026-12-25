'===============================================================================
' codemark_draw ('$IMPORT:'codemark_draw')
'===============================================================================
' Any code drawn or saved, with its text under it, colours, shapes and a logo:
'
'   '$IMPORT:'codemark_draw'
'   CodeSave "milk.svg", Ean13Bars("885012345678")   .png .svg .eps or .bmp
'   CodeColor _RGB32(90, 0, 150): CodeShape "round", "circle"
'   CodeDraw QrGrid("Hello", "H"), 10, 10, 6, 0, "Scan me"
'
' CodeDraw CodeSave CodeFile CodeImage CodeWidth CodeHeight CodeConsole; the style: CodeColor
' CodeGradient CodeShape CodeLogo CodeLogoImage CodeFont CodeDpi CodePlain; sheets of labels:
' CodeSheet CodeSheetAdd CodeSheetPages CodeSheetSave. The module brings codemark_bars and
' codemark.
'
' Names that start with cm are the module's own and may change.
'===============================================================================

'$IMPORT:'codemark_bars'
'$IMPORT:'utf8'

' the rows of a QR code that is looked at
REDIM SHARED cmgRd(0 TO 0, 0 TO 0) AS _BYTE

' the style set by CodeColor, CodeGradient, CodeShape, CodeLogo, CodeFont and CodeDpi
DIM SHARED cmgStyled AS LONG, cmgInk AS _UNSIGNED LONG, cmgInk2 AS _UNSIGNED LONG, cmgPaper AS _UNSIGNED LONG, cmgEyeInk AS _UNSIGNED LONG
DIM SHARED cmgFade AS LONG, cmgDots AS LONG, cmgEyes AS LONG, cmgLogo AS LONG, cmgLogoPart AS LONG, cmgLogoN AS LONG, cmgDpi AS LONG, cmgFontFile AS STRING

' the picture being made: cmgTarget 0 an image, 1 SVG, 2 EPS; its layout and its text
DIM SHARED cmgTarget AS LONG, cmgImg AS LONG, cmgOut AS STRING, cmgPath AS STRING, cmgPiece AS STRING, cmgOver AS STRING, cmgOutInk AS _UNSIGNED LONG, cmgOneInk AS _UNSIGNED LONG
DIM SHARED cmgPicSizeW AS LONG, cmgPicSizeH AS LONG, cmgBadText AS LONG, cmgSc AS LONG, cmgBo AS LONG, cmgBarH AS LONG, cmgTotalW AS LONG, cmgTotalH AS LONG
DIM SHARED cmgGx AS LONG, cmgGy AS LONG, cmgGw AS LONG, cmgGh AS LONG, cmgGrid AS STRING, cmgText AS STRING, cmgTextK AS LONG, cmgTextH AS LONG, cmgTextLeast AS LONG
DIM SHARED cmgEan AS LONG, cmgEanKind AS STRING, cmgEanAdd AS STRING, cmgFontPx AS LONG, cmgFontOpen AS STRING, cmgFontOpenPx AS LONG, cmgFontNow AS LONG, cmgFontImg AS LONG
' how much of the pixels a small round corner covers, for the radius cmgArcR
DIM SHARED cmgArc(0 TO 1023) AS LONG, cmgArcR AS DOUBLE
DIM SHARED cmgFontCell AS LONG, cmgFontBase AS LONG, cmgFontLift AS LONG

' the sheet of labels
DIM SHARED cmgSheetC AS LONG, cmgSheetR AS LONG, cmgSheetN AS LONG, cmgSheetW AS DOUBLE, cmgSheetH AS DOUBLE, cmgSheetM AS DOUBLE, cmgSheetG AS DOUBLE
REDIM SHARED cmgSheetCode(0 TO 0) AS STRING, cmgSheetText(0 TO 0) AS STRING

'-------------------------------------------------------------------------------
' code is what the functions that end in Bars and Grid give. In all of these scale is the
' pixels of a module (0: 2 for bars and PDF417, 4 for the others), height that of the bars
' (0: 30 modules; codes with rows have their own), caption the text under the code ("auto":
' the digits or text of a barcode, "" none) and border the light margin in modules (-1: what
' the standard of the code asks for).

' Draws code on the current image (_DEST, a 32-bit one) at x, y.
SUB CodeDraw (code AS STRING, x AS LONG, y AS LONG, OPTIONAL scale AS LONG = 0, OPTIONAL height AS LONG = 0, OPTIONAL caption AS STRING = "auto", OPTIONAL border AS LONG = -1)
    DIM img AS LONG, blend1 AS LONG
    IF code = "" THEN EXIT SUB
    IF _PIXELSIZE(_DEST) <> 4 THEN cmgError = "CodeDraw needs a 32-bit image": EXIT SUB
    img = CodeImage&(code, scale, height, caption, border)
    IF img = 0 THEN EXIT SUB
    blend1 = _BLEND(_DEST)
    _BLEND _DEST
    _PUTIMAGE (x, y), img, _DEST
    IF NOT blend1 THEN _DONTBLEND _DEST
    _FREEIMAGE img
END SUB

' A new 32-bit image with code on it, to be freed with _FREEIMAGE; 0 when it cannot be made.
FUNCTION CodeImage& (code AS STRING, OPTIONAL scale AS LONG = 0, OPTIONAL height AS LONG = 0, OPTIONAL caption AS STRING = "auto", OPTIONAL border AS LONG = -1)
    CodeImage& = 0
    IF code = "" THEN EXIT FUNCTION
    IF NOT cmLayout%(code, scale, height, caption, border) THEN EXIT FUNCTION
    IF NOT cmOpenImage%(cmgTotalW, cmgTotalH, cmgPaper) THEN EXIT FUNCTION
    cmRender code, 0, 0
    CodeImage& = cmgImg
END FUNCTION

' How wide and high the picture of code is in pixels; 0 when it cannot be made.
FUNCTION CodeWidth& (code AS STRING, OPTIONAL scale AS LONG = 0, OPTIONAL height AS LONG = 0, OPTIONAL caption AS STRING = "auto", OPTIONAL border AS LONG = -1)
    CodeWidth& = 0
    IF code <> "" THEN IF cmLayout%(code, scale, height, caption, border) THEN CodeWidth& = cmgTotalW
END FUNCTION

FUNCTION CodeHeight& (code AS STRING, OPTIONAL scale AS LONG = 0, OPTIONAL height AS LONG = 0, OPTIONAL caption AS STRING = "auto", OPTIONAL border AS LONG = -1)
    CodeHeight& = 0
    IF code <> "" THEN IF cmLayout%(code, scale, height, caption, border) THEN CodeHeight& = cmgTotalH
END FUNCTION

' Saves code as a picture; the end of the name says which: .png .bmp .svg or .eps. Nothing is
' saved when there is an error (CodeError).
SUB CodeSave (file AS STRING, code AS STRING, OPTIONAL scale AS LONG = 0, OPTIONAL height AS LONG = 0, OPTIONAL caption AS STRING = "auto", OPTIONAL border AS LONG = -1)
    DIM s AS STRING
    IF code = "" THEN EXIT SUB
    s = CodeFile$(MID$(file, _INSTRREV(file, ".") + 1), code, scale, height, caption, border)
    IF s <> "" THEN cmWriteFile file, s
END SUB

' The bytes of the file that CodeSave writes; kind is "png", "bmp", "svg" or "eps".
FUNCTION CodeFile$ (kind AS STRING, code AS STRING, OPTIONAL scale AS LONG = 0, OPTIONAL height AS LONG = 0, OPTIONAL caption AS STRING = "auto", OPTIONAL border AS LONG = -1)
    CodeFile$ = ""
    IF code = "" THEN EXIT FUNCTION
    IF NOT cmLayout%(code, scale, height, caption, border) THEN EXIT FUNCTION
    IF NOT cmOpen%(kind, cmgTotalW, cmgTotalH, cmgPaper) THEN EXIT FUNCTION
    cmRender code, 0, 0
    CodeFile$ = cmClose$(kind, cmgDpi)
END FUNCTION

' Any code as lines of text for a console; style and border are as in QrText. Bars are 8
' lines high.
FUNCTION CodeConsole$ (code AS STRING, OPTIONAL style AS STRING = "blocks", OPTIONAL border AS LONG = -1)
    DIM bo AS LONG
    CodeConsole$ = "": cmgError = ""
    IF NOT cmShape%(code) THEN EXIT FUNCTION
    bo = border: IF bo < 0 THEN bo = cmBorderOf&(code)
    CodeConsole$ = cmLines$(code, cmgCols, cmgRows, style, bo)
END FUNCTION

' The colours from now on for the Code statements: dark modules, light background (alpha 0,
' as _RGBA32(0, 0, 0, 0), leaves it transparent in PNG, SVG and EPS) and the three finder
' patterns of a QR code (0: as the rest).
SUB CodeColor (ink AS _UNSIGNED LONG, OPTIONAL paper AS _UNSIGNED LONG = &HFFFFFFFF~&, OPTIONAL eyes AS _UNSIGNED LONG = 0)
    cmStyleInit
    cmgInk = ink: cmgInk2 = ink: cmgPaper = paper: cmgEyeInk = eyes: cmgFade = 0
END SUB

' Colours that go from one to the other over the code: direction is "down", "right",
' "diagonal" or "radial" (from the middle).
SUB CodeGradient (ink AS _UNSIGNED LONG, ink2 AS _UNSIGNED LONG, OPTIONAL direction AS STRING = "diagonal")
    cmStyleInit
    cmgError = ""
    SELECT CASE LCASE$(direction)
        CASE "down": cmgFade = 1
        CASE "right": cmgFade = 2
        CASE "diagonal", "": cmgFade = 3
        CASE "radial": cmgFade = 4
        CASE ELSE: cmgError = "the direction is down, right, diagonal or radial": EXIT SUB
    END SELECT
    cmgInk = ink: cmgInk2 = ink2
END SUB

' The shape of the modules of QR and Micro QR codes, "square", "round" (their corners, where
' no other module is) or "dots", and of the finder patterns, "square", "round" or "circle".
SUB CodeShape (modules AS STRING, OPTIONAL eyes AS STRING = "square")
    DIM m AS LONG, e AS LONG
    cmStyleInit
    cmgError = ""
    m = INSTR("square round  dots   ", LCASE$(modules) + " "): e = INSTR("square round  circle ", LCASE$(eyes) + " ")
    IF m MOD 7 <> 1 OR modules = "" THEN cmgError = "the modules are square, round or dots": EXIT SUB
    IF e MOD 7 <> 1 OR eyes = "" THEN cmgError = "the finder patterns are square, round or circle": EXIT SUB
    cmgDots = m \ 7: cmgEyes = e \ 7
END SUB

' A picture in the middle of QR codes, percent (5 to 40) of the width of the code. Use level
' H. A logo that hides more than can be repaired makes no picture (CodeError). "" ends it.
SUB CodeLogo (file AS STRING, OPTIONAL percent AS LONG = 20)
    DIM img AS LONG
    cmStyleInit
    cmgError = ""
    IF file = "" THEN CodeLogoImage 0: EXIT SUB
    IF NOT _FILEEXISTS(file) THEN cmgError = "there is no file " + file: EXIT SUB
    img = _LOADIMAGE(file, 32)
    IF img >= -1 THEN cmgError = "the logo is not a picture that can be read": EXIT SUB
    CodeLogoImage img, percent
    _FREEIMAGE img
END SUB

' The same with an image; it is copied. 0 ends it.
SUB CodeLogoImage (image AS LONG, OPTIONAL percent AS LONG = 20)
    cmStyleInit
    cmgError = ""
    IF image < -1 AND (percent < 5 OR percent > 40) THEN cmgError = "a logo is 5 to 40 percent of the code": EXIT SUB
    IF image < -1 THEN IF cmNoPicture%(image) THEN EXIT SUB
    IF cmgLogo < -1 THEN _FREEIMAGE cmgLogo: cmgLogo = 0
    IF image >= -1 THEN EXIT SUB
    cmgLogo = _NEWIMAGE(_WIDTH(image), _HEIGHT(image), 32)
    _DONTBLEND cmgLogo
    IF _PIXELSIZE(image) = 4 THEN cmCopyPixels image, cmgLogo ELSE _PUTIMAGE , image, cmgLogo
    cmgLogoPart = percent
END SUB

' -1 and CodeError when image cannot be read as a picture.
FUNCTION cmNoPicture% (image AS LONG)
    DIM bytes AS LONG, bad AS LONG
    TRY
        bytes = _PIXELSIZE(image)
    CATCH bad
        cmgError = "there is no such image"
    END TRY
    IF bad = 0 AND bytes = 0 THEN cmgError = "a text screen is not a picture"
    cmNoPicture% = bytes = 0
END FUNCTION

' The font of the text under codes, a TrueType file; "" is the built-in one. Text that is
' not ASCII, such as Thai, uses a font of the computer when none is set.
SUB CodeFont (file AS STRING)
    cmgError = ""
    IF file <> "" AND NOT _FILEEXISTS(file) THEN cmgError = "there is no file " + file: EXIT SUB
    cmgFontFile = file
END SUB

' The pixels of an inch in saved files, so that they are printed at their size: 300 makes a
' module of 4 pixels 0.34 mm. 0 leaves it out.
SUB CodeDpi (dpi AS LONG)
    cmgError = ""
    IF dpi < 0 OR dpi > 10000 THEN cmgError = "the dpi are 0 to 10000": EXIT SUB
    cmgDpi = dpi
END SUB

' Back to square black modules on white, no logo, the built-in font, no dpi.
SUB CodePlain
    cmgStyled = 0
    cmStyleInit
    CodeLogoImage 0
    cmgFontFile = "": cmgDpi = 0
END SUB

'-------------------------------------------------------------------------------
' Sheets of labels
'-------------------------------------------------------------------------------

' Starts a sheet of columns x rows labels. paper is "A4", "A5", "A6", "Letter", "Legal" or
' millimetres as "100x150"; margin and gap are millimetres.
SUB CodeSheet (columns AS LONG, rows AS LONG, OPTIONAL paper AS STRING = "A4", OPTIONAL margin AS DOUBLE = 8, OPTIONAL gap AS DOUBLE = 2)
    DIM p AS STRING, w AS DOUBLE, h AS DOUBLE
    cmgError = "": cmgSheetN = 0: cmgSheetC = 0
    p = LCASE$(paper)
    SELECT CASE p
        CASE "a4", "": w = 210: h = 297
        CASE "a5": w = 148: h = 210
        CASE "a6": w = 105: h = 148
        CASE "letter": w = 215.9: h = 279.4
        CASE "legal": w = 215.9: h = 355.6
        CASE ELSE: w = VAL(p): h = VAL(MID$(p, INSTR(p + "x", "x") + 1))
    END SELECT
    IF w < 10 OR h < 10 OR w > 1000 OR h > 1000 THEN cmgError = "the paper is A4, A5, A6, Letter, Legal or a size as 100x150": EXIT SUB
    IF columns < 1 OR rows < 1 OR columns > 100 OR rows > 100 THEN cmgError = "a sheet has 1 to 100 columns and rows": EXIT SUB
    IF margin < 0 OR gap < 0 OR (w - margin * 2 - gap * (columns - 1)) / columns < 5 OR (h - margin * 2 - gap * (rows - 1)) / rows < 5 THEN cmgError = "the labels are less than 5 mm": EXIT SUB
    cmgSheetC = columns: cmgSheetR = rows: cmgSheetW = w: cmgSheetH = h: cmgSheetM = margin: cmgSheetG = gap
    REDIM cmgSheetCode(0 TO 63) AS STRING, cmgSheetText(0 TO 63) AS STRING
END SUB

' Puts code on the next label, or on the next copies labels. caption is as in CodeDraw.
SUB CodeSheetAdd (code AS STRING, OPTIONAL caption AS STRING = "auto", OPTIONAL copies AS LONG = 1)
    DIM i AS LONG
    IF code = "" THEN EXIT SUB
    IF NOT cmShape%(code) THEN EXIT SUB
    cmgError = ""
    IF cmgSheetC = 0 THEN cmgError = "there is no sheet: CodeSheet starts one": EXIT SUB
    FOR i = 1 TO copies
        IF cmgSheetN >= 10000 THEN cmgError = "a sheet takes up to 10000 labels": EXIT SUB
        IF cmgSheetN > UBOUND(cmgSheetCode) THEN
            REDIM _PRESERVE cmgSheetCode(0 TO cmgSheetN * 2) AS STRING
            REDIM _PRESERVE cmgSheetText(0 TO cmgSheetN * 2) AS STRING
        END IF
        cmgSheetCode(cmgSheetN) = code: cmgSheetText(cmgSheetN) = caption
        cmgSheetN = cmgSheetN + 1
    NEXT
END SUB

' How many pages the labels fill.
FUNCTION CodeSheetPages&
    CodeSheetPages& = 0
    IF cmgSheetC > 0 THEN CodeSheetPages& = (cmgSheetN + cmgSheetC * cmgSheetR - 1) \ (cmgSheetC * cmgSheetR)
END FUNCTION

' Saves the sheet as .png .bmp .svg or .eps, at the dpi of CodeDpi or 300. The second page
' of labels.png is labels-2.png, and so on. Every code is drawn as large as its label lets it
' (bars up to twice their normal size), with modules of whole pixels.
SUB CodeSheetSave (file AS STRING)
    DIM dot AS LONG, kind AS STRING, page AS LONG, i AS LONG, k AS LONG, per AS LONG, mm AS DOUBLE, cw AS LONG, ch AS LONG, x AS LONG, y AS LONG
    DIM dpi AS LONG, s AS STRING, sc AS LONG, ht AS LONG, last AS LONG, name1 AS STRING
    IF CodeSheetPages& = 0 THEN cmgError = "there are no labels on the sheet": EXIT SUB
    cmgError = ""
    dpi = cmgDpi: IF dpi = 0 THEN dpi = 300
    mm = dpi / 25.4
    dot = _INSTRREV(file, "."): kind = MID$(file, dot + 1)
    per = cmgSheetC * cmgSheetR
    cw = INT((cmgSheetW - cmgSheetM * 2 - cmgSheetG * (cmgSheetC - 1)) / cmgSheetC * mm)
    ch = INT((cmgSheetH - cmgSheetM * 2 - cmgSheetG * (cmgSheetR - 1)) / cmgSheetR * mm)
    cmgTextLeast = INT(2.6 * mm / 16) ' text of 2 mm or more, where there is room
    FOR i = 0 TO cmgSheetN - 1 ' does every one fit?
        IF cmNewLabel%(i) THEN IF NOT cmFitLabel%(i, cw, ch, mm, sc, ht) THEN cmgTextLeast = 0: EXIT SUB
    NEXT
    FOR page = 1 TO CodeSheetPages&
        IF NOT cmOpen%(kind, CINT(cmgSheetW * mm), CINT(cmgSheetH * mm), cmgPaper) THEN EXIT FOR
        last = cmSmaller&(page * per, cmgSheetN) - 1
        FOR i = (page - 1) * per TO last
            IF i = 0 OR cmNewLabel%(i) THEN IF NOT cmFitLabel%(i, cw, ch, mm, sc, ht) THEN EXIT FOR
            k = i MOD per
            x = CINT((cmgSheetM + (k MOD cmgSheetC) * (cmgSheetW - cmgSheetM * 2 + cmgSheetG) / cmgSheetC) * mm)
            y = CINT((cmgSheetM + (k \ cmgSheetC) * (cmgSheetH - cmgSheetM * 2 + cmgSheetG) / cmgSheetR) * mm)
            cmRender cmgSheetCode(i), x + (cw - cmgTotalW) \ 2, y + (ch - cmgTotalH) \ 2
        NEXT
        s = cmClose$(kind, dpi)
        name1 = file
        IF page > 1 THEN name1 = LEFT$(file, dot - 1) + "-" + cmN$(page) + MID$(file, dot)
        IF s <> "" THEN cmWriteFile name1, s
        IF cmgError <> "" THEN EXIT FOR
    NEXT
    cmgTextLeast = 0
END SUB

'-------------------------------------------------------------------------------
' The module's own: drawing any code
'-------------------------------------------------------------------------------

SUB cmStyleInit
    IF cmgStyled THEN EXIT SUB
    cmgStyled = -1
    cmgInk = &HFF000000~&: cmgInk2 = cmgInk: cmgPaper = &HFFFFFFFF~&: cmgEyeInk = 0
    cmgFade = 0: cmgDots = 0: cmgEyes = 0
END SUB

' The light margin that a code needs, in modules.
FUNCTION cmBorderOf& (code AS STRING)
    IF cmgRows = 1 THEN
        cmBorderOf& = 10
        IF cmgCols = 95 OR cmgCols > 119 THEN IF cmReadBars%(cmBarsOnly$(code)) THEN IF cmgKind = "EAN-13" THEN cmBorderOf& = 11
        EXIT FUNCTION
    END IF
    SELECT CASE cmGridKind$(code)
        CASE "QR": cmBorderOf& = 4
        CASE ELSE: cmBorderOf& = 2
    END SELECT
END FUNCTION

' Works out where everything goes; 0 and CodeError when the picture cannot be made.
FUNCTION cmLayout% (code AS STRING, scale AS LONG, height AS LONG, caption AS STRING, border AS LONG)
    DIM w AS DOUBLE, h AS DOUBLE, i AS LONG
    cmLayout% = 0: cmStyleInit
    cmgError = ""
    IF NOT cmShape%(code) THEN EXIT FUNCTION
    cmgGrid = "": cmgText = caption: cmgEan = 0: cmgTextH = 0: cmgFontPx = 0
    IF cmgRows > 1 THEN cmgGrid = cmGridKind$(code)
    cmgBo = border: IF cmgBo < 0 THEN cmgBo = cmBorderOf&(code)
    cmgSc = scale: IF cmgSc < 1 THEN cmgSc = 4: IF cmgRows = 1 OR cmgGrid = "PDF417" THEN cmgSc = 2
    cmgBarH = height: IF cmgBarH < 1 THEN cmgBarH = cmgSc * 30
    IF cmgSc > 1000 OR cmgBarH > 30000 OR cmgBo > 1000 THEN cmgError = "the picture would be too large": EXIT FUNCTION
    IF LCASE$(caption) = "auto" THEN
        cmgText = ""
        IF cmgRows = 1 THEN IF cmReadBars%(cmBarsOnly$(code)) THEN cmgEanKind = cmgKind: cmgEanAdd = cmgAddOn: cmgText = cmPrinted$: cmgEan = INSTR("EAN-13 EAN-8 UPC-A UPC-E ", cmgEanKind + " ") > 0
    END IF
    FOR i = 1 TO LEN(cmgText)
        IF ASC(cmgText, i) < 32 THEN cmgError = "the text under a code is one line": EXIT FUNCTION
    NEXT
    IF LEN(cmgText) > 1000 THEN cmgError = "the text under a code is too long": EXIT FUNCTION
    w = CDBL(cmgCols + cmgBo * 2) * cmgSc
    h = cmgBarH: IF cmgRows > 1 THEN h = CDBL(cmgRows + cmgBo * 2) * cmgSc
    ' the digits beside an EAN-13, UPC-A or UPC-E need their place
    IF cmgEan AND cmgEanKind <> "EAN-8" AND cmgBo < 9 THEN w = CDBL(cmgCols + 18) * cmgSc
    cmgTextK = (cmgSc * 7) \ 8: IF cmgRows > 1 AND cmgGrid <> "PDF417" THEN cmgTextK = cmgSc \ 3
    IF cmgTextK < cmgTextLeast AND NOT cmgEan THEN cmgTextK = cmgTextLeast
    IF cmgTextK < 1 THEN cmgTextK = 1
    IF cmgText <> "" THEN
        IF NOT cmTextReady%(w) THEN EXIT FUNCTION
        h = h + cmgTextH: IF cmgRows = 1 THEN h = h + cmgSc
        IF NOT cmgEan AND cmTextWidth&(cmgText) + 8 * cmgTextK > w THEN w = cmTextWidth&(cmgText) + 8 * cmgTextK
    END IF
    IF w > 32000 OR h > 32000 OR w * h > 50000000 THEN cmgError = "the picture would be too large": EXIT FUNCTION
    cmgTotalW = w: cmgTotalH = h
    IF cmgLogo < -1 AND cmgGrid = "QR" THEN IF NOT cmLogoFits%(code) THEN EXIT FUNCTION
    cmLayout% = -1
END FUNCTION

' The text that is printed under the bars read last.
FUNCTION cmPrinted$
    DIM i AS LONG, r AS STRING, ai AS STRING, p AS LONG, n AS LONG, spec AS STRING, a AS LONG
    IF cmgKind = "Codabar" THEN cmPrinted$ = MID$(cmgValue, 2, LEN(cmgValue) - 2): EXIT FUNCTION
    IF cmgKind <> "GS1-128" THEN
        FOR i = 1 TO LEN(cmgValue) ' control characters are not shown
            a = ASC(cmgValue, i)
            IF a >= 32 AND a < 127 THEN r = r + CHR$(a) ELSE r = r + " "
        NEXT
        cmPrinted$ = r: EXIT FUNCTION
    END IF
    p = 1 ' the application identifiers in brackets
    DO WHILE p <= LEN(cmgValue)
        FOR n = 2 TO 4
            ai = MID$(cmgValue, p, n): spec = cmGs1Spec$(ai)
            IF spec <> "" THEN EXIT FOR
        NEXT
        IF spec = "" THEN cmPrinted$ = r + MID$(cmgValue, p): EXIT FUNCTION
        p = p + n
        IF LEFT$(spec, 1) = "*" THEN
            n = VAL(MID$(spec, 3))
        ELSE
            n = INSTR(p, cmgValue + CHR$(29), CHR$(29)) - p
        END IF
        r = r + "(" + ai + ")" + MID$(cmgValue, p, n): p = p + n
        IF MID$(cmgValue, p, 1) = CHR$(29) THEN p = p + 1
    LOOP
    cmPrinted$ = r
END FUNCTION

' -1 when a QR code can still be read with the logo over it: no fixed pattern but those of
' alignment is hidden, and each block can repair what it loses. Sets cmgLogoN, the modules
' on a side of the light square.
FUNCTION cmLogoFits% (code AS STRING)
    DIM n AS LONG, v AS LONG, a AS LONG, z AS LONG, x AS LONG, y AS LONG, i AS LONG, f AS LONG, lv AS LONG, al(0 TO 7) AS LONG, na AS LONG, col AS LONG, vert AS LONG, j AS LONG, up AS LONG, b AS LONG, k AS LONG
    DIM total AS LONG, nb AS LONG, ec AS LONG, dataN AS LONG, shortLen AS LONG, hurt(0 TO 80) AS LONG, last AS LONG
    cmLogoFits% = 0
    cmInit
    n = cmgCols: v = (n - 17) \ 4
    cmgLogoN = CINT(n * cmgLogoPart / 100): IF cmgLogoN MOD 2 = 0 THEN cmgLogoN = cmgLogoN + 1
    a = (n - cmgLogoN) \ 2: z = a + cmgLogoN - 1
    cmTakeRows code
    f = cmReadFormat&(n)
    IF f < 0 THEN cmgError = "the QR code cannot be read": EXIT FUNCTION
    lv = f \ 8
    cmgError = "the logo hides too much of the QR code: use level H, a smaller logo or a longer text"
    cmCenters v, al(), na
    FOR y = a TO z
        FOR x = a TO z
            IF cmIsFixed%(x, y, v, al(), na, 0) THEN EXIT FUNCTION
        NEXT
    NEXT
    total = cmRawModules(v) \ 8: nb = cmgBlockTable(lv, v): ec = cmgEcTable(lv, v)
    dataN = total - nb * ec: shortLen = total \ nb - ec
    last = -1: i = 0: col = n - 1
    DO WHILE col >= 1
        IF col = 6 THEN col = 5
        up = ((col + 1) AND 2) = 0
        FOR vert = 0 TO n - 1
            IF up THEN y = n - 1 - vert ELSE y = vert
            FOR j = 0 TO 1
                x = col - j
                IF NOT cmIsFixed%(x, y, v, al(), na, -1) THEN
                    k = i \ 8: i = i + 1
                    IF x >= a AND x <= z AND y >= a AND y <= z AND k < total AND k <> last THEN
                        last = k ' this codeword is lost: which block has it?
                        IF k >= dataN THEN
                            b = (k - dataN) MOD nb
                        ELSEIF k >= shortLen * nb THEN
                            b = nb - total MOD nb + k - shortLen * nb
                        ELSE
                            b = k MOD nb
                        END IF
                        hurt(b) = hurt(b) + 1
                    END IF
                END IF
            NEXT
        NEXT
        col = col - 2
    LOOP
    FOR b = 0 TO nb - 1 ' a fifth of what can be repaired is left for dirt
        IF hurt(b) * 5 > (ec \ 2) * 4 THEN EXIT FUNCTION
    NEXT
    cmgError = ""
    cmLogoFits% = -1
END FUNCTION

' Puts the rows of a QR code, after cmShape, in cmgRd.
SUB cmTakeRows (code AS STRING)
    DIM i AS LONG
    cmReadSize cmgCols
    FOR i = 0 TO cmgCols * cmgCols - 1: cmgRd(i \ cmgCols, i MOD cmgCols) = ASC(code, i + i \ cmgCols + 1) - 48: NEXT
END SUB

SUB cmReadSize (n AS LONG)
    REDIM cmgRd(0 TO n - 1, 0 TO n - 1) AS _BYTE
END SUB

' -1 when the module of a QR code of version v is one of its fixed patterns; with centres
' the alignment patterns count too.
FUNCTION cmIsFixed% (x AS LONG, y AS LONG, v AS LONG, al() AS LONG, na AS LONG, centres AS LONG)
    DIM n AS LONG, i AS LONG, j AS LONG
    n = v * 4 + 17
    cmIsFixed% = -1
    IF x = 6 OR y = 6 THEN EXIT FUNCTION
    IF (x < 9 AND (y < 9 OR y >= n - 8)) OR (x >= n - 8 AND y < 9) THEN EXIT FUNCTION
    IF v >= 7 THEN IF (x < 6 AND y >= n - 11) OR (y < 6 AND x >= n - 11) THEN EXIT FUNCTION
    IF centres THEN
        FOR i = 0 TO na - 1
            IF ABS(x - al(i)) <= 2 THEN
                FOR j = 0 TO na - 1
                    IF ABS(y - al(j)) <= 2 AND NOT ((i = 0 AND j = 0) OR (i = 0 AND j = na - 1) OR (i = na - 1 AND j = 0)) THEN EXIT FUNCTION
                NEXT
            END IF
        NEXT
    END IF
    cmIsFixed% = 0
END FUNCTION

' The level and mask in the format of the QR code in cmgRd, n modules a side; -1 for none.
FUNCTION cmReadFormat& (n AS LONG)
    DIM a AS LONG, b AS LONG, i AS LONG, k AS LONG, f AS LONG, d AS LONG, best AS LONG
    FOR i = 0 TO 5: a = a - (cmgRd(i, 8) <> 0) * 2 ^ i: NEXT
    a = a - (cmgRd(7, 8) <> 0) * 64 - (cmgRd(8, 8) <> 0) * 128 - (cmgRd(8, 7) <> 0) * 256
    FOR i = 9 TO 14: a = a - (cmgRd(8, 14 - i) <> 0) * 2 ^ i: NEXT
    FOR i = 0 TO 7: b = b - (cmgRd(8, n - 1 - i) <> 0) * 2 ^ i: NEXT
    FOR i = 8 TO 14: b = b - (cmgRd(n - 15 + i, 8) <> 0) * 2 ^ i: NEXT
    cmReadFormat& = -1: best = 4
    FOR k = 0 TO 31
        f = cmFormatBits&(k) XOR &H5412
        d = cmSmaller&(cmOnes&(f XOR a), cmOnes&(f XOR b))
        IF d < best THEN best = d: cmReadFormat& = VAL(MID$("1032", k \ 8 + 1, 1)) * 8 + (k AND 7)
    NEXT
END FUNCTION

FUNCTION cmOnes& (v AS LONG)
    DIM i AS LONG, n AS LONG
    FOR i = 0 TO 14: n = n - cmBit(v, i): NEXT
    cmOnes& = n
END FUNCTION

' -1 when label i is another one than the label before.
FUNCTION cmNewLabel% (i AS LONG)
    cmNewLabel% = -1
    IF i > 0 THEN cmNewLabel% = cmgSheetCode(i) <> cmgSheetCode(i - 1) OR cmgSheetText(i) <> cmgSheetText(i - 1)
END FUNCTION

' The size at which label i fits in cw x ch pixels: the scale and the height of the bars.
FUNCTION cmFitLabel% (i AS LONG, cw AS LONG, ch AS LONG, mm AS DOUBLE, sc AS LONG, ht AS LONG)
    DIM code AS STRING
    cmFitLabel% = 0
    code = cmgSheetCode(i)
    IF NOT cmShape%(code) THEN EXIT FUNCTION
    IF cmgRows = 1 THEN
        sc = cmSmaller&(cw \ (cmgCols + cmBorderOf&(code) * 2), INT(.66 * mm))
        IF sc < 1 THEN sc = 1
    ELSE
        sc = cmSmaller&(cw \ (cmgCols + cmBorderOf&(code) * 2), ch \ (cmgRows + cmBorderOf&(code) * 2))
        IF sc > 1000 THEN sc = 1000
    END IF
    DO WHILE sc >= 1
        ht = 1
        IF NOT cmLayout%(code, sc, ht, cmgSheetText(i), -1) THEN EXIT FUNCTION
        IF cmgRows = 1 THEN
            ht = ch - cmgTotalH + 1 ' what the text leaves
            IF cmgTotalW <= cw AND ht >= sc * 8 THEN cmFitLabel% = cmLayout%(code, sc, ht, cmgSheetText(i), -1): EXIT FUNCTION
        ELSEIF cmgTotalW <= cw AND cmgTotalH <= ch THEN
            cmFitLabel% = -1: EXIT FUNCTION
        END IF
        sc = sc - 1
    LOOP
    cmgError = "label " + cmN$(i + 1) + " is too small for its code"
END FUNCTION

' Draws code, after cmLayout, with its corner at x0, y0 of the open picture.
SUB cmRender (code AS STRING, x0 AS LONG, y0 AS LONG)
    DIM y AS LONG, i AS LONG, left1 AS LONG, top AS LONG, m AS LONG, sc AS LONG, eyes AS LONG, n AS LONG, styled AS LONG, a AS LONG, z AS LONG, was AS LONG
    DIM row AS STRING, up AS STRING, here AS STRING, down AS STRING, light AS STRING
    sc = cmgSc: n = cmgCols
    left1 = x0 + (cmgTotalW - n * sc) \ 2: top = y0
    was = _DEST
    IF cmgTarget = 0 THEN _DEST cmgImg
    cmgPath = "": cmgOver = ""
    cmgGx = left1: cmgGy = top: cmgGw = n * sc: cmgGh = cmgBarH
    IF cmgEan THEN
        cmRenderEan code, left1, top
    ELSEIF cmgRows = 1 THEN
        cmBars code, left1, top, cmgBarH
        IF cmgText <> "" THEN cmWriteText x0 + cmgTotalW / 2, top + cmgBarH + sc, cmgText
    ELSE
        top = top + cmgBo * sc
        cmgGy = top: cmgGh = cmgRows * sc
        eyes = (cmgGrid = "QR" OR cmgGrid = "Micro QR") AND (cmgEyes <> 0 OR cmgDots <> 0 OR cmgEyeInk <> 0)
        styled = cmgDots <> 0 AND (cmgGrid = "QR" OR cmgGrid = "Micro QR")
        a = n: z = -1
        IF cmgLogo < -1 AND cmgGrid = "QR" THEN a = (n - cmgLogoN) \ 2: z = a + cmgLogoN - 1
        light = STRING$(n + 2, 48): here = light: down = "0" + LEFT$(code, n) + "0"
        FOR y = 0 TO cmgRows - 1
            row = MID$(code, y * (n + 1) + 1, n)
            up = here: here = down: down = light
            IF y < cmgRows - 1 THEN MID$(down, 2) = MID$(code, (y + 1) * (n + 1) + 1, n)
            IF eyes THEN ' the finder patterns are drawn later, in one piece
                IF y < 7 OR (y >= n - 7 AND cmgGrid = "QR") THEN MID$(row, 1, 7) = light
                IF y < 7 AND cmgGrid = "QR" THEN MID$(row, n - 6, 7) = light
            END IF
            IF y >= a AND y <= z THEN MID$(row, a + 1, cmgLogoN) = light
            IF styled THEN
                i = INSTR(row, "1")
                DO WHILE i
                    m = 15
                    IF cmgDots = 1 THEN ' round the corners that touch nothing
                        IF ASC(up, i + 1) = 49 THEN m = m AND 12
                        IF ASC(here, i + 2) = 49 THEN m = m AND 9
                        IF ASC(down, i + 1) = 49 THEN m = m AND 3
                        IF ASC(here, i) = 49 THEN m = m AND 6
                    END IF
                    cmRounded left1 + (i - 1) * sc, top + y * sc, sc, sc / 2, m, 0
                    i = INSTR(i + 1, row, "1")
                LOOP
            ELSE
                cmBars row, left1, top + y * sc, sc
            END IF
        NEXT
        IF eyes THEN
            cmEye left1, top, sc
            IF cmgGrid = "QR" THEN cmEye left1 + (n - 7) * sc, top, sc: cmEye left1, top + (n - 7) * sc, sc
        END IF
        IF z >= 0 THEN cmPutLogo left1 + a * sc, top + a * sc, cmgLogoN * sc
        IF cmgText <> "" THEN cmWriteText x0 + cmgTotalW / 2, y0 + (cmgRows + cmgBo * 2) * sc, cmgText
    END IF
    cmPut ""
    IF cmgTarget = 1 THEN cmFlushSvg
    _DEST was
END SUB

' The runs of 1 in a row as dark rectangles.
SUB cmBars (bits AS STRING, x AS LONG, y AS LONG, h AS LONG)
    DIM a AS LONG, b AS LONG
    a = INSTR(bits, "1")
    DO WHILE a
        b = INSTR(a, bits + "0", "0")
        cmRect x + (a - 1) * cmgSc, y, (b - a) * cmgSc, h
        a = INSTR(b, bits, "1")
    LOOP
END SUB

' Adds text to the outlines of an SVG or to an EPS. It is gathered in small pieces, because
' adding to a long string again and again is slow; "" puts all of it in its place.
SUB cmPut (s AS STRING)
    cmgPiece = cmgPiece + s
    IF s <> "" AND LEN(cmgPiece) < 4000 THEN EXIT SUB
    IF cmgTarget = 1 THEN cmgPath = cmgPath + cmgPiece ELSE cmgOut = cmgOut + cmgPiece
    cmgPiece = ""
END SUB

' A finder pattern: the ring and the middle.
SUB cmEye (x AS LONG, y AS LONG, sc AS LONG)
    DIM outer AS DOUBLE, middle AS DOUBLE
    cmgOneInk = cmgEyeInk
    IF cmgEyes = 1 THEN outer = 2: middle = 1
    IF cmgEyes = 2 THEN outer = 3.5: middle = 1.5
    cmRounded x, y, 7 * sc, outer * sc, 15, sc
    cmRounded x + 2 * sc, y + 2 * sc, 3 * sc, middle * sc, 15, 0
    cmgOneInk = 0
END SUB

' EAN and UPC: the guard bars go down between the digits, the add-on has its digits above.
SUB cmRenderEan (code AS STRING, x0 AS LONG, y0 AS LONG)
    DIM i AS LONG, j AS LONG, n AS LONG, sc AS LONG, h AS LONG, guard AS LONG, deep AS LONG, v AS STRING, k AS STRING, add1 AS STRING, a AS LONG, ty AS LONG
    sc = cmgSc: h = cmgBarH: v = cmgText: k = cmgEanKind: add1 = cmgEanAdd
    n = 95: IF k = "EAN-8" THEN n = 67
    IF k = "UPC-E" THEN n = 51
    deep = cmSmaller&(5 * sc, cmgTextH)
    i = 0
    DO WHILE i < cmgCols
        j = i
        DO WHILE MID$(code, j + 1, 1) = "1": j = j + 1: LOOP
        IF j > i THEN
            IF i >= n THEN ' the add-on
                cmRect x0 + i * sc, y0 + cmgTextH, (j - i) * sc, h - cmgTextH + deep
            ELSE
                guard = i < 3 OR i >= n - 3
                IF k = "UPC-E" THEN guard = i < 3 OR i >= 45 ELSE IF i >= n \ 2 - 2 AND i <= n \ 2 + 2 THEN guard = -1
                IF k = "UPC-A" AND (i < 10 OR i >= 85) THEN guard = -1
                cmRect x0 + i * sc, y0, (j - i) * sc, h + (guard <> 0) * -deep
            END IF
        END IF
        i = j + 1
    LOOP
    ty = y0 + h + sc
    SELECT CASE k
        CASE "EAN-13"
            cmWriteText x0 - 5 * sc, ty, LEFT$(v, 1)
            FOR i = 0 TO 5
                cmWriteText x0 + (6.5 + i * 7) * sc, ty, MID$(v, i + 2, 1)
                cmWriteText x0 + (53.5 + i * 7) * sc, ty, MID$(v, i + 8, 1)
            NEXT
        CASE "EAN-8"
            FOR i = 0 TO 3
                cmWriteText x0 + (6.5 + i * 7) * sc, ty, MID$(v, i + 1, 1)
                cmWriteText x0 + (39.5 + i * 7) * sc, ty, MID$(v, i + 5, 1)
            NEXT
        CASE "UPC-A"
            cmWriteText x0 - 5 * sc, ty, LEFT$(v, 1)
            FOR i = 0 TO 4
                cmWriteText x0 + (13.5 + i * 7) * sc, ty, MID$(v, i + 2, 1)
                cmWriteText x0 + (53.5 + i * 7) * sc, ty, MID$(v, i + 7, 1)
            NEXT
            cmWriteText x0 + 100 * sc, ty, RIGHT$(v, 1)
        CASE ELSE
            cmWriteText x0 - 5 * sc, ty, LEFT$(v, 1)
            FOR i = 0 TO 5: cmWriteText x0 + (6.5 + i * 7) * sc, ty, MID$(v, i + 2, 1): NEXT
            cmWriteText x0 + 56 * sc, ty, RIGHT$(v, 1)
    END SELECT
    IF add1 <> "" THEN
        a = cmgCols - LEN(add1) * 9 - 2
        FOR i = 0 TO LEN(add1) - 1: cmWriteText x0 + (a + 7.5 + i * 9) * sc, y0, MID$(add1, i + 1, 1): NEXT
    END IF
END SUB

' Starts a picture of w x h pixels for a kind of file.
FUNCTION cmOpen% (kind AS STRING, w AS LONG, h AS LONG, paper AS _UNSIGNED LONG)
    DIM q AS STRING
    cmOpen% = 0: cmgBadText = 0: cmgPiece = ""
    q = CHR$(34)
    IF w < 1 OR h < 1 OR w > 32000 OR h > 32000 OR CDBL(w) * h > 50000000 THEN cmgError = "the picture would be too large": EXIT FUNCTION
    SELECT CASE LCASE$(kind)
        CASE "png", "bmp"
            cmOpen% = cmOpenImage%(w, h, paper)
        CASE "svg"
            cmgTarget = 1: cmgPicSizeW = w: cmgPicSizeH = h
            cmgOut = ""
            IF _ALPHA32(paper) > 0 THEN cmgOut = "<rect width=" + q + "100%" + q + " height=" + q + "100%" + q + cmFill$(paper) + "/>"
            cmOpen% = -1
        CASE "eps"
            cmgTarget = 2: cmgPicSizeW = w: cmgPicSizeH = h
            cmgOut = "": cmgOutInk = 0
            IF _ALPHA32(paper) > 0 THEN cmEpsInk paper: cmPut "0 0 " + cmN$(w) + " " + cmN$(h) + " r" + CHR$(10)
            cmOpen% = -1
        CASE ELSE
            cmgError = "the name of the picture ends in .png, .bmp, .svg or .eps"
    END SELECT
END FUNCTION

FUNCTION cmOpenImage% (w AS LONG, h AS LONG, paper AS _UNSIGNED LONG)
    DIM was AS LONG
    cmOpenImage% = 0: cmgTarget = 0: cmgBadText = 0
    cmgImg = _NEWIMAGE(w, h, 32)
    IF cmgImg >= -1 THEN cmgError = "the picture would be too large": cmgImg = 0: EXIT FUNCTION
    was = _DEST
    _DEST cmgImg
    CLS , paper
    _DEST was
    cmOpenImage% = -1
END FUNCTION

' The bytes of the picture that cmOpen started.
FUNCTION cmClose$ (kind AS STRING, dpi AS LONG)
    DIM q AS STRING, nl AS STRING, s AS STRING, w AS STRING, h AS STRING
    cmClose$ = "": q = CHR$(34): nl = CHR$(10)
    SELECT CASE cmgTarget
        CASE 0
            IF LCASE$(kind) = "bmp" THEN cmClose$ = cmBmpOf$(cmgImg, dpi) ELSE cmClose$ = cmPngOf$(cmgImg, dpi)
            _FREEIMAGE cmgImg: cmgImg = 0
        CASE 1
            w = cmN$(cmgPicSizeW): h = cmN$(cmgPicSizeH)
            IF dpi > 0 THEN w = cmShort$(cmgPicSizeW * 25.4 / dpi) + "mm": h = cmShort$(cmgPicSizeH * 25.4 / dpi) + "mm"
            s = "<svg xmlns=" + q + "http://www.w3.org/2000/svg" + q + " width=" + q + w + q + " height=" + q + h + q
            cmClose$ = s + " viewBox=" + q + "0 0 " + cmN$(cmgPicSizeW) + " " + cmN$(cmgPicSizeH) + q + ">" + cmgOut + "</svg>" + nl
        CASE ELSE
            IF cmgBadText THEN cmgError = "the text in an EPS file is ASCII only": EXIT FUNCTION
            DIM u AS DOUBLE
            u = .75: IF dpi > 0 THEN u = 72 / dpi ' points of a pixel
            s = "%!PS-Adobe-3.0 EPSF-3.0" + nl
            s = s + "%%BoundingBox: 0 0 " + cmN$(-INT(-cmgPicSizeW * u)) + " " + cmN$(-INT(-cmgPicSizeH * u)) + nl
            s = s + "%%HiResBoundingBox: 0 0 " + cmShort$(cmgPicSizeW * u) + " " + cmShort$(cmgPicSizeH * u) + nl
            s = s + "%%LanguageLevel: 2" + nl + "%%EndComments" + nl + "save 10 dict begin" + nl
            s = s + "/r {rectfill} bind def /k {setrgbcolor} bind def /m {moveto} bind def /l {lineto} bind def /c {curveto} bind def /z {closepath} bind def /f {eofill} bind def" + nl
            ' text: middle, baseline, size
            s = s + "/t {/Courier findfont exch scalefont setfont gsave translate 1 -1 scale dup stringwidth pop -2 div 0 moveto show grestore} bind def" + nl
            s = s + cmShort$(u) + " " + cmShort$(-u) + " scale 0 " + cmN$(-cmgPicSizeH) + " translate" + nl
            cmClose$ = s + cmgOut + "end restore" + nl + "%%EOF" + nl
    END SELECT
    cmgOut = ""
END FUNCTION

' A number with at most 4 digits after the point, without an exponent.
FUNCTION cmShort$ (v AS DOUBLE)
    DIM n AS DOUBLE, s AS STRING
    n = INT(ABS(v) * 10000 + .5)
    s = RIGHT$("0000" + cmN$(n), cmMost&(LEN(cmN$(n)), 5))
    s = LEFT$(s, LEN(s) - 4) + "." + RIGHT$(s, 4)
    DO WHILE RIGHT$(s, 1) = "0": s = LEFT$(s, LEN(s) - 1): LOOP
    IF RIGHT$(s, 1) = "." THEN s = LEFT$(s, LEN(s) - 1)
    IF v < 0 AND n > 0 THEN s = "-" + s
    cmShort$ = s
END FUNCTION

' The ink at a place of the picture: one colour, or between two.
FUNCTION cmInkAt~& (x AS DOUBLE, y AS DOUBLE)
    DIM t AS DOUBLE, dx AS DOUBLE, dy AS DOUBLE
    IF cmgOneInk <> 0 THEN cmInkAt~& = cmgOneInk: EXIT FUNCTION
    IF cmgFade = 0 THEN cmInkAt~& = cmgInk: EXIT FUNCTION
    dx = (x - cmgGx) / cmgGw: dy = (y - cmgGy) / cmgGh
    SELECT CASE cmgFade
        CASE 1: t = dy
        CASE 2: t = dx
        CASE 3: t = (dx + dy) / 2
        CASE ELSE: t = SQR((dx - .5) ^ 2 + (dy - .5) ^ 2) / SQR(.5)
    END SELECT
    IF t < 0 THEN t = 0
    IF t > 1 THEN t = 1
    cmInkAt~& = _RGBA32(cmFade&(_RED32(cmgInk), _RED32(cmgInk2), t), cmFade&(_GREEN32(cmgInk), _GREEN32(cmgInk2), t), cmFade&(_BLUE32(cmgInk), _BLUE32(cmgInk2), t), cmFade&(_ALPHA32(cmgInk), _ALPHA32(cmgInk2), t))
END FUNCTION

FUNCTION cmFade& (a AS LONG, b AS LONG, t AS DOUBLE)
    cmFade& = CINT(a + (b - a) * t)
END FUNCTION

' The colour of a pixel of the image that ink covers by cover (0 to 255).
FUNCTION cmMix~& (cover AS LONG, ink AS _UNSIGNED LONG)
    DIM t AS DOUBLE
    IF cover = 255 AND (_ALPHA32(ink) = 255 OR _ALPHA32(cmgPaper) < 255) THEN cmMix~& = ink: EXIT FUNCTION
    t = cover / 255 * _ALPHA32(ink) / 255
    IF _ALPHA32(cmgPaper) < 255 THEN
        cmMix~& = _RGBA32(_RED32(ink), _GREEN32(ink), _BLUE32(ink), CINT(t * 255))
    ELSE
        cmMix~& = _RGB32(cmFade&(_RED32(cmgPaper), _RED32(ink), t), cmFade&(_GREEN32(cmgPaper), _GREEN32(ink), t), cmFade&(_BLUE32(cmgPaper), _BLUE32(ink), t))
    END IF
END FUNCTION

' A dark rectangle.
SUB cmRect (x AS LONG, y AS LONG, w AS LONG, h AS LONG)
    DIM i AS LONG, j AS LONG, sw AS LONG, sh AS LONG, c AS _UNSIGNED LONG
    IF w < 1 OR h < 1 THEN EXIT SUB
    IF cmgTarget = 1 THEN
        cmPut "M" + cmN$(x) + " " + cmN$(y) + "h" + cmN$(w) + "v" + cmN$(h) + "h-" + cmN$(w) + "z"
        EXIT SUB
    END IF
    sw = w: sh = h
    IF cmgFade <> 0 AND cmgOneInk = 0 THEN sw = cmgSc: sh = cmgSc
    j = 0
    DO WHILE j < h
        IF sh > h - j THEN sh = h - j
        i = 0: IF cmgFade <> 0 AND cmgOneInk = 0 THEN sw = cmgSc
        DO WHILE i < w
            IF sw > w - i THEN sw = w - i
            c = cmInkAt~&(x + i + sw / 2, y + j + sh / 2)
            IF cmgTarget = 2 THEN
                cmEpsInk c
                cmPut cmN$(x + i) + " " + cmN$(y + j) + " " + cmN$(sw) + " " + cmN$(sh) + " r" + CHR$(10)
            ELSE
                LINE (x + i, y + j)-(x + i + sw - 1, y + j + sh - 1), cmMix~&(255, c), BF
            END IF
            i = i + sw
        LOOP
        j = j + sh
    LOOP
END SUB

' A dark square of size pixels; the corners in the mask (1 left top, 2 right top, 4 right
' bottom, 8 left bottom) are round with this radius. With ring it is only a frame so thick.
SUB cmRounded (x AS LONG, y AS LONG, size AS LONG, radius AS DOUBLE, corners AS LONG, ring AS LONG)
    DIM s AS STRING, i AS LONG, j AS LONG, a AS LONG, c AS _UNSIGNED LONG, full AS _UNSIGNED LONG, inner AS DOUBLE, z AS LONG
    inner = radius - ring: IF inner < 0 THEN inner = 0
    c = cmInkAt~&(x + size / 2, y + size / 2)
    IF cmgTarget > 0 THEN
        s = cmOutline$(x, y, size, radius, corners)
        IF ring THEN s = s + cmOutline$(x + ring, y + ring, size - ring * 2, inner, corners)
        IF cmgTarget = 2 THEN
            cmEpsInk c
            cmPut s + "f" + CHR$(10)
        ELSEIF cmgOneInk THEN
            cmgOver = cmgOver + "<path fill-rule=" + CHR$(34) + "evenodd" + CHR$(34) + " d=" + CHR$(34) + s + CHR$(34) + cmFill$(c) + "/>"
        ELSE
            cmPut s
        END IF
        EXIT SUB
    END IF
    full = cmMix~&(255, c)
    IF ring = 0 AND (size = cmgSc OR cmgFade = 0 OR cmgOneInk <> 0) THEN ' one ink: from the round ends a line between
        FOR j = 0 TO size - 1
            i = 0: z = size - 1
            DO WHILE i <= z
                a = cmCover&(i, j, size, radius, corners): IF a = 255 THEN EXIT DO
                IF a > 0 THEN PSET (x + i, y + j), cmMix~&(a, c)
                i = i + 1
            LOOP
            DO WHILE z >= i
                a = cmCover&(z, j, size, radius, corners): IF a = 255 THEN EXIT DO
                IF a > 0 THEN PSET (x + z, y + j), cmMix~&(a, c)
                z = z - 1
            LOOP
            IF i <= z THEN LINE (x + i, y + j)-(x + z, y + j), full, BF
        NEXT
        EXIT SUB
    END IF
    ' a finder pattern: its left and right halves are the same
    DIM part(0 TO size) AS LONG
    FOR j = 0 TO size - 1
        FOR i = 0 TO size - 1: part(i) = 255: NEXT
        FOR i = 0 TO size \ 2
            a = cmCover&(i, j, size, radius, corners): IF a = 255 THEN EXIT FOR
            part(i) = a: part(size - 1 - i) = a
        NEXT
        IF ring > 0 AND j >= ring AND j < size - ring THEN ' less what is inside the ring
            z = size - ring * 2
            FOR i = ring TO (size - 1) \ 2
                a = cmCover&(i - ring, j - ring, z, inner, corners)
                IF a = 255 THEN EXIT FOR
                part(i) = part(i) - a: IF i * 2 < size - 1 THEN part(size - 1 - i) = part(size - 1 - i) - a
            NEXT
            FOR i = i TO size - 1 - i: part(i) = part(i) - 255: NEXT
        END IF
        FOR i = 0 TO size - 1
            IF part(i) > 0 THEN
                IF cmgFade <> 0 AND cmgOneInk = 0 THEN c = cmInkAt~&(x + i, y + j): full = cmMix~&(255, c)
                IF part(i) = 255 THEN PSET (x + i, y + j), full ELSE PSET (x + i, y + j), cmMix~&(part(i), c)
            END IF
        NEXT
    NEXT
END SUB

' How much of pixel i, j is in the rounded square, 0 to 255.
FUNCTION cmCover& (i AS LONG, j AS LONG, size AS LONG, r AS DOUBLE, corners AS LONG)
    DIM p AS LONG, q AS LONG, n AS LONG, corner AS LONG
    cmCover& = 255
    ' the corner as if it were left top
    p = i: q = j: corner = 1
    IF i * 2 >= size THEN p = size - 1 - i: corner = 2
    IF p >= r THEN EXIT FUNCTION
    IF j * 2 >= size THEN q = size - 1 - j: corner = 8 \ corner
    IF q >= r THEN EXIT FUNCTION
    IF (corners AND corner) = 0 THEN EXIT FUNCTION
    IF size <> cmgSc OR r > 32 THEN cmCover& = cmArc&(p, q, r): EXIT FUNCTION
    ' the corners of the modules come again and again: they are kept
    IF r <> cmgArcR THEN
        cmgArcR = r
        FOR n = 0 TO 1023
            cmgArc(n) = cmArc&(n MOD 32, n \ 32, r)
        NEXT
    END IF
    cmCover& = cmgArc(q * 32 + p)
END FUNCTION

' How much of pixel p, q is in a quarter of a circle with this radius, of 16 places in it.
FUNCTION cmArc& (p AS LONG, q AS LONG, r AS DOUBLE)
    DIM n AS LONG, i AS LONG, dx AS DOUBLE, dy AS DOUBLE
    cmArc& = 255: dx = r - p: dy = r - q
    IF dx <= 0 OR dy <= 0 OR dx * dx + dy * dy <= r * r THEN EXIT FUNCTION
    cmArc& = 0
    IF dx > 1 AND dy > 1 AND (dx - 1) * (dx - 1) + (dy - 1) * (dy - 1) > r * r THEN EXIT FUNCTION
    FOR i = 0 TO 15
        dx = r - p - (i \ 4 + .5) / 4: dy = r - q - (i MOD 4 + .5) / 4
        IF dx <= 0 OR dy <= 0 THEN n = n + 1 ELSE IF dx * dx + dy * dy <= r * r THEN n = n + 1
    NEXT
    cmArc& = n * 255 \ 16
END FUNCTION

' The outline of a rounded square as a path of an SVG or EPS file.
FUNCTION cmOutline$ (x AS LONG, y AS LONG, size AS LONG, r AS DOUBLE, corners AS LONG)
    DIM a AS DOUBLE, b AS DOUBLE, c AS DOUBLE, d AS DOUBLE, k AS DOUBLE, s AS STRING, e AS DOUBLE
    IF corners AND 1 THEN a = r
    IF corners AND 2 THEN b = r
    IF corners AND 4 THEN c = r
    IF corners AND 8 THEN d = r
    k = .44772: e = size ' a quarter of a circle as a curve
    s = cmPoint$("M", x + a, y) + cmPoint$("L", x + e - b, y)
    IF b > 0 THEN s = s + cmCurve$(x + e - b * k, y, x + e, y + b * k, x + e, y + b)
    s = s + cmPoint$("L", x + e, y + e - c)
    IF c > 0 THEN s = s + cmCurve$(x + e, y + e - c * k, x + e - c * k, y + e, x + e - c, y + e)
    s = s + cmPoint$("L", x + d, y + e)
    IF d > 0 THEN s = s + cmCurve$(x + d * k, y + e, x, y + e - d * k, x, y + e - d)
    s = s + cmPoint$("L", x, y + a)
    IF a > 0 THEN s = s + cmCurve$(x, y + a * k, x + a * k, y, x + a, y)
    cmOutline$ = s + "z": IF cmgTarget = 2 THEN cmOutline$ = s + "z "
END FUNCTION

FUNCTION cmPoint$ (what AS STRING, x AS DOUBLE, y AS DOUBLE)
    IF cmgTarget = 2 THEN cmPoint$ = cmShort$(x) + " " + cmShort$(y) + " " + LCASE$(what) + " " ELSE cmPoint$ = what + cmShort$(x) + " " + cmShort$(y)
END FUNCTION

FUNCTION cmCurve$ (x1 AS DOUBLE, y1 AS DOUBLE, x2 AS DOUBLE, y2 AS DOUBLE, x3 AS DOUBLE, y3 AS DOUBLE)
    DIM s AS STRING
    s = cmShort$(x1) + " " + cmShort$(y1) + " " + cmShort$(x2) + " " + cmShort$(y2) + " " + cmShort$(x3) + " " + cmShort$(y3)
    IF cmgTarget = 2 THEN cmCurve$ = s + " c " ELSE cmCurve$ = "C" + s
END FUNCTION

' Sets the colour in an EPS file when it is another one.
SUB cmEpsInk (c AS _UNSIGNED LONG)
    IF (c OR &HFF000000~&) = cmgOutInk THEN EXIT SUB
    cmgOutInk = c OR &HFF000000~&
    cmPut cmShort$(_RED32(c) / 255) + " " + cmShort$(_GREEN32(c) / 255) + " " + cmShort$(_BLUE32(c) / 255) + " k" + CHR$(10)
END SUB

' A colour as in SVG.
FUNCTION cmHexColor$ (c AS _UNSIGNED LONG)
    cmHexColor$ = "#" + LCASE$(RIGHT$("0" + HEX$(_RED32(c)), 2) + RIGHT$("0" + HEX$(_GREEN32(c)), 2) + RIGHT$("0" + HEX$(_BLUE32(c)), 2))
END FUNCTION

FUNCTION cmFill$ (c AS _UNSIGNED LONG)
    DIM q AS STRING
    q = CHR$(34)
    cmFill$ = " fill=" + q + cmHexColor$(c) + q
    IF _ALPHA32(c) < 255 THEN cmFill$ = " fill=" + q + cmHexColor$(c) + q + " fill-opacity=" + q + cmShort$(_ALPHA32(c) / 255) + q
END FUNCTION

' Puts the code drawn last into the SVG file: its path, then what lies over it.
SUB cmFlushSvg
    DIM q AS STRING, id AS STRING, s AS STRING, k AS LONG, c AS _UNSIGNED LONG, crisp AS STRING, t AS STRING
    q = CHR$(34)
    IF cmgDots = 0 AND cmgEyes = 0 THEN crisp = " shape-rendering=" + q + "crispEdges" + q
    IF cmgFade = 0 THEN
        s = cmFill$(cmgInk)
    ELSE
        id = "cm" + LCASE$(HEX$(Hash_Crc32~&(cmgPath + HEX$(cmgInk) + HEX$(cmgInk2) + cmN$(cmgFade))))
        IF cmgFade = 4 THEN
            t = "<radialGradient id=" + q + id + q + " gradientUnits=" + q + "userSpaceOnUse" + q + " cx=" + q + cmShort$(cmgGx + cmgGw / 2) + q + " cy=" + q + cmShort$(cmgGy + cmgGh / 2) + q + " r=" + q + cmShort$(cmgGw * SQR(.5)) + q + ">"
        ELSE
            t = "<linearGradient id=" + q + id + q + " gradientUnits=" + q + "userSpaceOnUse" + q + " x1=" + q + cmN$(cmgGx) + q + " y1=" + q + cmN$(cmgGy) + q
            t = t + " x2=" + q + cmN$(cmgGx + cmgGw * ((cmgFade AND 2) \ 2)) + q + " y2=" + q + cmN$(cmgGy + cmgGh * (cmgFade AND 1)) + q + ">"
        END IF
        FOR k = 0 TO 1
            c = cmgInk: IF k THEN c = cmgInk2
            t = t + "<stop offset=" + q + cmN$(k) + q + " stop-color=" + q + cmHexColor$(c) + q
            IF _ALPHA32(c) < 255 THEN t = t + " stop-opacity=" + q + cmShort$(_ALPHA32(c) / 255) + q
            t = t + "/>"
        NEXT
        IF cmgFade = 4 THEN t = t + "</radialGradient>" ELSE t = t + "</linearGradient>"
        cmgOut = cmgOut + "<defs>" + t + "</defs>"
        s = " fill=" + q + "url(#" + id + ")" + q
    END IF
    cmgOut = cmgOut + "<path fill-rule=" + q + "evenodd" + q + crisp + " d=" + q + cmgPath + q + s + "/>" + cmgOver
END SUB

' Puts the logo in a square of side pixels, half a module from its edges.
SUB cmPutLogo (x AS LONG, y AS LONG, side AS LONG)
    DIM w AS DOUBLE, h AS DOUBLE, room AS DOUBLE, lx AS LONG, ly AS LONG, lw AS LONG, lh AS LONG, q AS STRING
    room = side - cmgSc
    w = _WIDTH(cmgLogo): h = _HEIGHT(cmgLogo)
    IF w > h THEN lw = room: lh = cmMost&(CINT(room * h / w), 1) ELSE lh = room: lw = cmMost&(CINT(room * w / h), 1)
    lx = x + (side - lw) \ 2: ly = y + (side - lh) \ 2
    SELECT CASE cmgTarget
        CASE 0
            _BLEND cmgImg: _BLEND cmgLogo
            _PUTIMAGE (lx, ly)-(lx + lw - 1, ly + lh - 1), cmgLogo, cmgImg, , _SMOOTH
            _DONTBLEND cmgImg
        CASE 1
            q = CHR$(34)
            cmgOver = cmgOver + "<image x=" + q + cmN$(lx) + q + " y=" + q + cmN$(ly) + q + " width=" + q + cmN$(lw) + q + " height=" + q + cmN$(lh) + q + " href=" + q + "data:image/png;base64," + Base64_Encode(cmPngOf$(cmgLogo, 0)) + q + "/>"
        CASE ELSE
            cmPut "gsave " + cmN$(lx) + " " + cmN$(ly) + " translate " + cmN$(lw) + " " + cmN$(lh) + " scale " + cmN$(w) + " " + cmN$(h) + " 8 [" + cmN$(w) + " 0 0 " + cmN$(h) + " 0 0] {currentfile " + cmN$(w * 3) + " string readhexstring pop} false 3 colorimage" + CHR$(10) + cmHexPixels$(cmgLogo) + "grestore" + CHR$(10)
    END SELECT
END SUB

' The pixels of an image on the paper as hexadecimal numbers, for an EPS file.
FUNCTION cmHexPixels$ (img AS LONG)
    DIM m AS _MEM, i AS LONG, c AS _UNSIGNED LONG, p AS _UNSIGNED LONG, t AS DOUBLE, s AS STRING, r AS STRING, w AS LONG
    m = _MEMIMAGE(img): w = _WIDTH(img)
    p = cmgPaper: IF _ALPHA32(p) = 0 THEN p = &HFFFFFFFF~&
    FOR i = 0 TO w * _HEIGHT(img) - 1
        c = _MEMGET(m, m.OFFSET + i * 4, _UNSIGNED LONG)
        t = _ALPHA32(c) / 255
        s = MID$(cmHexColor$(_RGB32(cmFade&(_RED32(p), _RED32(c), t), cmFade&(_GREEN32(p), _GREEN32(c), t), cmFade&(_BLUE32(p), _BLUE32(c), t))), 2)
        r = r + s
        IF i MOD 12 = 11 OR i MOD w = w - 1 THEN r = r + CHR$(10)
    NEXT
    _MEMFREE m
    cmHexPixels$ = r
END FUNCTION

SUB cmCopyPixels (a AS LONG, b AS LONG)
    DIM m AS _MEM, n AS _MEM
    m = _MEMIMAGE(a): n = _MEMIMAGE(b)
    _MEMCOPY m, m.OFFSET, m.SIZE TO n, n.OFFSET
    _MEMFREE m: _MEMFREE n
END SUB

' An image as a PNG file: 1 bit a pixel when it has two colours, else 24 or 32 bits. Most rows
' of a code are the same as the one before: they are not worked out again.
FUNCTION cmPngOf$ (img AS LONG, dpi AS LONG)
    DIM m AS _MEM, w AS LONG, h AS LONG, x AS LONG, y AS LONG, c AS _UNSIGNED LONG, a AS _UNSIGNED LONG, b AS _UNSIGNED LONG, colours AS LONG, clear1 AS LONG, s AS STRING, p AS LONG, r AS STRING, bits AS LONG, kind AS LONG
    DIM at AS _OFFSET, row AS STRING, last AS STRING, line1 AS STRING, bit1 AS LONG
    m = _MEMIMAGE(img): w = _WIDTH(img): h = _HEIGHT(img)
    a = _MEMGET(m, m.OFFSET, _UNSIGNED LONG): b = a: colours = 1
    row = SPACE$(w * 4)
    FOR y = 0 TO h - 1
        at = m.OFFSET + y * w * 4
        _MEMGET m, at, row
        IF row <> last THEN
            FOR x = 0 TO w - 1
                c = _MEMGET(m, at + x * 4, _UNSIGNED LONG)
                IF c <> a AND c <> b THEN colours = colours + 1: b = c
                IF c < 4278190080 THEN clear1 = 1
            NEXT
            last = row
            IF colours > 2 AND clear1 THEN EXIT FOR
        END IF
    NEXT
    IF colours <= 2 THEN kind = 3: bits = (w + 7) \ 8 + 1 ELSE kind = 2 + clear1 * 4: bits = w * (3 + clear1) + 1
    s = STRING$(h * bits, 0): line1 = STRING$(bits, 0): last = ""
    FOR y = 0 TO h - 1
        at = m.OFFSET + y * w * 4
        _MEMGET m, at, row
        IF row <> last THEN
            last = row: p = 2
            IF kind = 3 THEN
                bits = 0: bit1 = 128
                FOR x = 0 TO w - 1
                    IF _MEMGET(m, at + x * 4, _UNSIGNED LONG) = b THEN bits = bits + bit1
                    bit1 = bit1 \ 2
                    IF bit1 = 0 THEN ASC(line1, p) = bits: p = p + 1: bits = 0: bit1 = 128
                NEXT
                IF bit1 < 128 THEN ASC(line1, p) = bits
            ELSE
                FOR x = 0 TO w - 1
                    c = _MEMGET(m, at + x * 4, _UNSIGNED LONG)
                    ASC(line1, p) = (c \ 65536) AND 255: ASC(line1, p + 1) = (c \ 256) AND 255: ASC(line1, p + 2) = c AND 255
                    IF clear1 THEN ASC(line1, p + 3) = c \ 16777216
                    p = p + 3 + clear1
                NEXT
            END IF
        END IF
        MID$(s, y * LEN(line1) + 1) = line1
    NEXT
    _MEMFREE m
    r = cmPngHead$
    IF kind = 3 THEN x = 1 ELSE x = 8
    r = r + cmChunk$("IHDR", cmBe32$(w) + cmBe32$(h) + CHR$(x) + CHR$(kind) + STRING$(3, 0))
    IF dpi > 0 THEN r = r + cmChunk$("pHYs", cmBe32$(CLNG(dpi / .0254)) + cmBe32$(CLNG(dpi / .0254)) + CHR$(1))
    IF kind = 3 THEN
        r = r + cmChunk$("PLTE", MID$(cmBe32$(a), 2) + MID$(cmBe32$(b), 2))
        IF _ALPHA32(a) < 255 OR _ALPHA32(b) < 255 THEN r = r + cmChunk$("tRNS", CHR$(_ALPHA32(a)) + CHR$(_ALPHA32(b)))
    END IF
    cmPngOf$ = r + cmChunk$("IDAT", _DEFLATE$(s)) + cmChunk$("IEND", "")
END FUNCTION

' An image as a BMP file of 24 bits a pixel; what is transparent becomes white.
FUNCTION cmBmpOf$ (img AS LONG, dpi AS LONG)
    DIM m AS _MEM, w AS LONG, h AS LONG, x AS LONG, y AS LONG, c AS _UNSIGNED LONG, s AS STRING, p AS LONG, wide AS LONG, a AS LONG, r AS STRING
    DIM at AS _OFFSET, row AS STRING, last AS STRING, line1 AS STRING
    m = _MEMIMAGE(img): w = _WIDTH(img): h = _HEIGHT(img)
    wide = ((w * 3 + 3) \ 4) * 4
    s = STRING$(wide * h, 0): line1 = STRING$(wide, 0): row = SPACE$(w * 4)
    FOR y = 0 TO h - 1
        at = m.OFFSET + y * w * 4
        _MEMGET m, at, row
        IF row <> last THEN
            last = row
            FOR x = 0 TO w - 1
                c = _MEMGET(m, at + x * 4, _UNSIGNED LONG)
                a = c \ 16777216: p = x * 3
                ASC(line1, p + 1) = 255 - (255 - (c AND 255)) * a \ 255
                ASC(line1, p + 2) = 255 - (255 - ((c \ 256) AND 255)) * a \ 255
                ASC(line1, p + 3) = 255 - (255 - ((c \ 65536) AND 255)) * a \ 255
            NEXT
        END IF
        MID$(s, (h - 1 - y) * wide + 1) = line1
    NEXT
    _MEMFREE m
    a = CLNG(dpi / .0254)
    r = "BM" + MKL$(54 + LEN(s)) + MKL$(0) + MKL$(54) + MKL$(40) + MKL$(w) + MKL$(h) + MKI$(1) + MKI$(24) + MKL$(0) + MKL$(LEN(s)) + MKL$(a) + MKL$(a) + MKL$(0) + MKL$(0)
    cmBmpOf$ = r + s
END FUNCTION

'-------------------------------------------------------------------------------
' The module's own: the text under a code
'-------------------------------------------------------------------------------

' Gets the font for cmgText in a picture w pixels wide, smaller when it would not fit: sets
' cmgTextK (the size) and cmgTextH (the height of the line).
FUNCTION cmTextReady% (w AS DOUBLE)
    DIM file AS STRING, turn AS LONG, n AS LONG
    cmTextReady% = 0
    IF NOT Utf8_IsValid(cmgText) THEN cmgError = "the text under a code is not UTF-8": EXIT FUNCTION
    file = cmgFontFile
    IF file = "" AND NOT cmIsAscii%(cmgText) THEN
        file = cmThaiFont$
        IF file = "" THEN cmgError = "there is no font for this text: set one with CodeFont": EXIT FUNCTION
    END IF
    FOR turn = 0 TO 1
        IF file = "" THEN
            cmgFontPx = 0: cmgTextH = 16 * cmgTextK
        ELSE
            IF NOT cmOpenFont%(file, 13 * cmgTextK) THEN cmgError = "the font cannot be used: " + file: EXIT FUNCTION
            cmgTextH = 20 * cmgTextK
        END IF
        IF cmgEan THEN EXIT FOR
        n = cmTextWidth&(cmgText) + 8 * cmgTextK
        IF n <= w OR cmgTextK = 1 THEN EXIT FOR
        cmgTextK = cmMost&(INT(cmgTextK * w / n), 1)
    NEXT
    cmTextReady% = -1
END FUNCTION

FUNCTION cmTextWidth& (text AS STRING)
    DIM i AS LONG, n AS LONG, c AS LONG
    IF cmgFontPx = 0 THEN cmTextWidth& = LEN(text) * 8 * cmgTextK: EXIT FUNCTION
    i = 1
    DO WHILE i <= LEN(text)
        c = cmChar&(text, i): IF c = &HE33 THEN c = &HE32
        n = n + cmAdvance&(c)
    LOOP
    cmTextWidth& = n
END FUNCTION

' Writes text with its middle at x and the top of its line at y.
SUB cmWriteText (x AS DOUBLE, y AS LONG, text AS STRING)
    DIM q AS STRING, k AS LONG, i AS LONG, j AS LONG, img AS LONG, was AS LONG, src AS LONG, w AS LONG, left1 AS LONG, s AS STRING, c AS LONG, at AS LONG, up AS LONG, before AS LONG, p AS LONG, ink AS _UNSIGNED LONG
    k = cmgTextK
    IF cmgTarget = 1 THEN
        q = CHR$(34)
        FOR i = 1 TO LEN(text)
            SELECT CASE MID$(text, i, 1)
                CASE "&": s = s + "&amp;"
                CASE "<": s = s + "&lt;"
                CASE ">": s = s + "&gt;"
                CASE " ": s = s + "&#160;"
                CASE ELSE: s = s + MID$(text, i, 1)
            END SELECT
        NEXT
        cmgOver = cmgOver + "<text x=" + q + cmShort$(x) + q + " text-anchor=" + q + "middle" + q + " font-size=" + q + cmN$(13 * k) + q + cmFill$(cmgInk)
        IF cmgFontPx = 0 THEN
            cmgOver = cmgOver + " y=" + q + cmN$(y + 12 * k) + q + " font-family=" + q + "Courier New,monospace" + q + ">" + s + "</text>"
        ELSE
            cmgOver = cmgOver + " y=" + q + cmN$(y + 15 * k) + q + " font-family=" + q + "Tahoma,sans-serif" + q + ">" + s + "</text>"
        END IF
        EXIT SUB
    END IF
    IF cmgTarget = 2 THEN
        IF NOT cmIsAscii%(text) THEN cmgBadText = -1: EXIT SUB
        FOR i = 1 TO LEN(text)
            IF INSTR("()\", MID$(text, i, 1)) THEN s = s + "\"
            s = s + MID$(text, i, 1)
        NEXT
        cmEpsInk cmgInk
        i = y + 12 * k: IF cmgFontPx THEN i = y + 15 * k
        cmPut "(" + s + ") " + cmShort$(x) + " " + cmN$(i) + " " + cmN$(13 * k) + " t" + CHR$(10)
        EXIT SUB
    END IF
    was = _DEST: src = _SOURCE
    w = cmTextWidth&(text): left1 = INT(x - w / 2 + .5)
    ink = cmMix~&(255, cmgInk)
    IF cmgFontPx = 0 THEN
        img = _NEWIMAGE(LEN(text) * 8, 16, 32)
        _FONT 16, img
        _DEST img
        COLOR _RGB32(255, 255, 255), _RGB32(0, 0, 0): CLS
        _PRINTSTRING (0, 0), text
        _DEST was: _SOURCE img
        FOR j = 0 TO 15
            FOR i = 0 TO LEN(text) * 8 - 1
                IF _GREEN32(POINT(i, j)) > 127 THEN
                    LINE (left1 + i * k, y + j * k)-STEP(k - 1, k - 1), ink, BF
                END IF
            NEXT
        NEXT
    ELSE
        ' room on the left for marks that reach back
        img = _NEWIMAGE(w + cmgFontPx * 4, cmgFontCell, 32)
        _FONT cmgFontNow, img
        _DEST img
        COLOR _RGB32(255, 255, 255), _RGB32(0, 0, 0): CLS
        _PRINTMODE _KEEPBACKGROUND
        _DEST was
        at = cmgFontPx * 2: i = 1
        DO WHILE i <= LEN(text)
            c = cmChar&(text, i)
            up = 0 ' a tone mark over a vowel goes higher
            IF c >= &HE48 AND c <= &HE4C THEN
                p = i: j = 0: IF p <= LEN(text) THEN j = cmChar&(text, p)
                IF before = &HE31 OR (before >= &HE34 AND before <= &HE37) OR before = &HE4D OR j = &HE33 THEN up = cmgFontLift
            END IF
            IF c = &HE33 THEN cmGlyph img, &HE4D, at, 0: c = &HE32 ' sara am: its ring stands on the letter before
            cmGlyph img, c, at, -up
            at = at + cmAdvance&(c): before = c
        LOOP
        _SOURCE img
        up = y + 15 * k - cmgFontBase
        FOR j = 0 TO cmgFontCell - 1
            IF up + j >= y AND up + j < y + cmgTextH THEN
                FOR i = 0 TO _WIDTH(img) - 1
                    c = _GREEN32(POINT(i, j))
                    IF c > 8 THEN PSET (left1 - cmgFontPx * 2 + i, up + j), cmMix~&(c, cmgInk)
                NEXT
            END IF
        NEXT
    END IF
    _SOURCE src: _DEST was
    _FREEIMAGE img
END SUB

' The character of a UTF-8 text at byte p, which goes on to the next.
FUNCTION cmChar& (s AS STRING, p AS LONG)
    DIM a AS LONG, n AS LONG
    a = ASC(s, p): p = p + 1
    IF a >= 240 THEN
        a = a AND 7: n = 3
    ELSEIF a >= 224 THEN
        a = a AND 15: n = 2
    ELSEIF a >= 192 THEN
        a = a AND 31: n = 1
    END IF
    DO WHILE n > 0 AND p <= LEN(s)
        a = a * 64 + (ASC(s, p) AND 63): p = p + 1: n = n - 1
    LOOP
    cmChar& = a
END FUNCTION

' Draws a character. _PRINTSTRING knows 256 of them; any other takes the place of one for a
' moment. A mark reaches back from x, and after spaces it has the room to.
SUB cmGlyph (img AS LONG, c AS LONG, x AS LONG, y AS LONG)
    DIM was AS LONG, g AS STRING
    IF c < 128 THEN _PRINTSTRING (x, y), CHR$(c), img: EXIT SUB
    IF c > 65535 THEN _PRINTSTRING (x, y), "?", img: EXIT SUB
    was = _MAPUNICODE(254)
    _MAPUNICODE c TO 254
    IF cmIsMark%(c) THEN
        g = SPACE$(6)
        _PRINTSTRING (x - _PRINTWIDTH(g, img), y), g + CHR$(254), img
    ELSE
        _PRINTSTRING (x, y), CHR$(254), img
    END IF
    _MAPUNICODE was TO 254
END SUB

' How far a character moves the next one.
FUNCTION cmAdvance& (c AS LONG)
    DIM was AS LONG
    cmAdvance& = 0
    IF cmIsMark%(c) THEN EXIT FUNCTION
    IF c < 128 THEN cmAdvance& = _PRINTWIDTH(CHR$(c), cmgFontImg): EXIT FUNCTION
    IF c > 65535 THEN cmAdvance& = _PRINTWIDTH("?", cmgFontImg): EXIT FUNCTION
    was = _MAPUNICODE(254)
    _MAPUNICODE c TO 254
    cmAdvance& = _PRINTWIDTH(CHR$(254), cmgFontImg)
    _MAPUNICODE was TO 254
END FUNCTION

FUNCTION cmIsMark% (c AS LONG)
    cmIsMark% = (c >= &H300 AND c <= &H36F) OR c = &HE31 OR (c >= &HE34 AND c <= &HE3A) OR (c >= &HE47 AND c <= &HE4E) OR c = &HEB1 OR (c >= &HEB4 AND c <= &HEBC) OR (c >= &HEC8 AND c <= &HECE)
END FUNCTION

' Opens a font for letters of px pixels. _LOADFONT gives a letter a cell only as high as the
' size, which cuts off the marks of Thai: a copy of the font that says its letters are half
' as big in their cell is opened at twice the size.
FUNCTION cmOpenFont% (file AS STRING, px AS LONG)
    DIM f AS LONG, b AS STRING, i AS LONG, p AS LONG, at AS LONG, em AS LONG, head AS LONG, hhea AS LONG, twin AS STRING, e AS LONG, font AS LONG, top AS LONG, bottom AS LONG, high AS LONG, low AS LONG
    cmOpenFont% = -1
    IF cmgFontOpen = file AND cmgFontOpenPx = px THEN cmgFontPx = px: EXIT FUNCTION
    cmOpenFont% = 0
    f = FREEFILE
    OPEN file FOR BINARY ACCESS READ AS #f
    b = SPACE$(LOF(f))
    GET #f, 1, b
    CLOSE #f
    IF LEN(b) > 100 THEN
        IF LEFT$(b, 4) = CHR$(0) + CHR$(1) + CHR$(0) + CHR$(0) OR LEFT$(b, 4) = "true" THEN
            FOR i = 0 TO cmWord&(b, 5) - 1
                p = 13 + i * 16: IF p + 15 > LEN(b) THEN EXIT FOR
                at = cmWord&(b, p + 8) * 65536 + cmWord&(b, p + 10) + 1
                IF MID$(b, p, 4) = "head" THEN head = at
                IF MID$(b, p, 4) = "hhea" THEN hhea = at
                IF MID$(b, p, 4) = "hdmx" THEN MID$(b, p, 4) = "hdmw" ' widths for sizes that are no longer so
            NEXT
            IF head > 0 AND hhea > 0 AND head + 54 <= LEN(b) AND hhea + 36 <= LEN(b) THEN em = cmWord&(b, head + 18)
        END IF
    END IF
    cmgFontCell = px * 2: cmgFontBase = (px * 5) \ 4
    IF em >= 16 AND em <= 8192 THEN
        MID$(b, head + 18, 2) = CHR$(em * 2 \ 256) + CHR$(em * 2 AND 255)
        i = em * 5 \ 4: MID$(b, hhea + 4, 2) = CHR$(i \ 256) + CHR$(i AND 255)
        i = 65536 - em * 3 \ 4: MID$(b, hhea + 6, 2) = CHR$(i \ 256) + CHR$(i AND 255)
        MID$(b, hhea + 8, 2) = CHR$(0) + CHR$(0)
        twin = cmTempFile$
        IF twin <> "" THEN
            TRY
                OPEN twin FOR BINARY AS #f
                PUT #f, 1, b
                CLOSE #f
                font = _LOADFONT(twin, px * 2)
                KILL twin
            CATCH e
                CLOSE #f
            END TRY
        END IF
    END IF
    IF font < 32 THEN font = _LOADFONT(file, px): cmgFontCell = px: cmgFontBase = px * 4 \ 5
    IF font < 32 THEN EXIT FUNCTION
    IF cmgFontImg < -1 THEN _FREEIMAGE cmgFontImg
    IF cmgFontNow >= 32 THEN _FREEFONT cmgFontNow
    cmgFontNow = font: cmgFontOpen = file: cmgFontOpenPx = px: cmgFontPx = px
    cmgFontImg = _NEWIMAGE(px * 8, cmgFontCell, 32)
    _FONT font, cmgFontImg
    ' how far a tone mark has to go up to clear a vowel
    cmInkRows &HE48, top, bottom
    cmInkRows &HE35, high, low
    cmgFontLift = 0
    IF bottom >= high AND low > high THEN cmgFontLift = cmSmaller&(bottom + 1 - high, px \ 3)
    cmOpenFont% = -1
END FUNCTION

FUNCTION cmWord& (b AS STRING, p AS LONG)
    cmWord& = ASC(b, p) * 256& + ASC(b, p + 1)
END FUNCTION

' The first and last row that a character has ink in.
SUB cmInkRows (c AS LONG, top AS LONG, bottom AS LONG)
    DIM x AS LONG, y AS LONG, was AS LONG, src AS LONG
    was = _DEST: src = _SOURCE
    _DEST cmgFontImg
    COLOR _RGB32(255, 255, 255), _RGB32(0, 0, 0): CLS
    _PRINTMODE _KEEPBACKGROUND
    _DEST was
    cmGlyph cmgFontImg, c, cmgFontOpenPx * 4, 0
    _SOURCE cmgFontImg
    top = -1: bottom = -1
    FOR y = 0 TO cmgFontCell - 1
        FOR x = 0 TO _WIDTH(cmgFontImg) - 1
            IF _GREEN32(POINT(x, y)) > 70 THEN
                IF top < 0 THEN top = y
                bottom = y: EXIT FOR
            END IF
        NEXT
    NEXT
    _SOURCE src
END SUB

' A name for a file of our own in the folder for such files; "" when none can be made.
FUNCTION cmTempFile$
    DIM i AS LONG, t AS STRING, claim AS STRING, e AS LONG, mine AS LONG
    cmTempFile$ = ""
    FOR i = 1 TO 1000
        claim = _DIR$("temp") + "codemark" + HEX$(CLNG(TIMER * 100)) + "-" + HEX$(i): t = claim + ".ttf": mine = 0
        TRY
            MKDIR claim ' only one program can: another gets an error here
            mine = -1
            IF _FILEEXISTS(t) THEN mine = 0
            RMDIR claim
        CATCH e
        END TRY
        IF mine THEN cmTempFile$ = t: EXIT FUNCTION
    NEXT
END FUNCTION

' A font with Thai letters of this computer.
FUNCTION cmThaiFont$
    DIM d AS STRING, n AS STRING, t AS STRING, i AS LONG, j AS LONG, p AS LONG, q AS LONG, file AS STRING
    STATIC found AS STRING
    IF found <> "" THEN cmThaiFont$ = found: EXIT FUNCTION
    cmThaiFont$ = ""
    IF INSTR(_OS$, "WINDOWS") THEN
        d = ENVIRON$("WINDIR"): IF d = "" THEN d = "C:\Windows"
        d = d + "\Fonts": n = "tahoma.ttf|LeelawUI.ttf"
    ELSEIF INSTR(_OS$, "MACOSX") THEN
        d = "/System/Library/Fonts/Supplemental|/Library/Fonts|/System/Library/Fonts": n = "Tahoma.ttf|Arial Unicode.ttf|Ayuthaya.ttf"
    ELSE
        t = "/usr/share/fonts/"
        d = t + "truetype/tlwg|" + t + "tlwg|" + t + "thai-scalable|" + t + "truetype/noto|" + t + "noto|" + t + "google-noto|" + t + "truetype/freefont"
        n = "Loma.ttf|Garuda.ttf|Waree.ttf|NotoSansThai-Regular.ttf|FreeSerif.ttf"
    END IF
    p = 1
    DO WHILE p <= LEN(n)
        q = INSTR(p, n + "|", "|"): i = 1
        DO WHILE i <= LEN(d)
            j = INSTR(i, d + "|", "|")
            file = MID$(d, i, j - i) + "/" + MID$(n, p, q - p)
            IF _FILEEXISTS(file) THEN found = file: cmThaiFont$ = file: EXIT FUNCTION
            i = j + 1
        LOOP
        p = q + 1
    LOOP
END FUNCTION
