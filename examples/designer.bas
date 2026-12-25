' A designer of codes: type the text, choose the code, its shape and colours, see it at once
' and save it. The window comes from formkit, the code from codemark, which also tries
' whether the finished picture can still be read.
'   qbit install codemark formkit
'   qb run examples/designer.bas
'$IMPORT:'formkit'
'$IMPORT:'codemark_grids'
'$IMPORT:'codemark_read'
DIM img AS LONG

kinds$ = "QR code|Micro QR|Data Matrix|PDF417|Aztec|Code 128|EAN-13|Code 39|GS1-128"
samples$ = "https://example.com|MICRO 42|A-0042|PDF417|Aztec|INV-2026-0042|885012345678|CODE 39|(01)09506000134352(10)AB-12"
kind = 1: module1 = 2: eyes = 2: level = 4: text$ = "https://example.com"
ink~& = _RGB32(90, 0, 150): ink2~& = _RGB32(0, 90, 200): paper~& = _RGB32(255, 255, 255)

Form "Code designer", 820, 560
FormResizable
DO WHILE FormOpen
    SELECT CASE MenuBar("File:Save=Ctrl+S,Logo...,No logo,-,Exit|View:Light,Dark")
        CASE "File:Save": save1 = -1
        CASE "File:Logo..."
            f$ = OpenBox("The picture in the middle", "*.png;*.jpg;*.bmp")
            IF f$ <> "" THEN CodeLogo f$, 20: shown$ = "": IF CodeError <> "" THEN MsgBox "Logo", CodeError
        CASE "File:No logo": CodeLogo "": shown$ = ""
        CASE "File:Exit": FormClose
        CASE "View:Light": FormTheme "light"
        CASE "View:Dark": FormTheme "dark"
    END SELECT

    ColumnAt 20, 48, 310
    ScrollBox
    kind = ComboBox("Code", kinds$, kind)
    IF IsChanged THEN text$ = PartOf$(samples$, kind)
    text$ = TextBox("Text", text$)
    caption$ = TextBox("Caption", caption$)
    IF kind = 1 THEN
        level = ComboBox("Error correction", "L 7%|M 15%|Q 25%|H 30%", level)
    END IF
    IF kind <= 2 THEN
        RowOf 2
        module1 = ComboBox("Modules", "square|round|dots", module1)
        eyes = ComboBox("Finder patterns", "square|round|circle", eyes)
    END IF
    RowOf 2
    ink~& = ColorBox("Ink", ink~&)
    ink2~& = ColorBox("Ink below", ink2~&)
    paper~& = ColorBox("Paper", paper~&)
    IF PrimaryButton("Save") THEN save1 = -1
    ScrollEnd

    ' a new picture only when something changed
    roomW = FormWidth - 370: roomH = FormHeight - 100
    want$ = text$ + CHR$(0) + caption$ + STR$(kind) + STR$(level) + STR$(module1) + STR$(eyes) + STR$(ink~&) + STR$(ink2~&) + STR$(paper~&) + STR$(roomW) + STR$(roomH)
    IF want$ <> shown$ THEN
        shown$ = want$
        CodeColor ink~&, paper~&
        CodeGradient ink~&, ink2~&, "down"
        CodeShape PartOf$("square|round|dots", module1), PartOf$("square|round|circle", eyes)
        IF img < -1 THEN _FREEIMAGE img: img = 0
        code$ = MakeCode$(kind, text$, MID$("LMQH", level, 1))
        problem$ = CodeError: state$ = ""
        under$ = caption$: IF under$ = "" THEN under$ = "auto"
        IF code$ <> "" THEN
            size1 = 1 ' the largest that has room
            DO WHILE size1 < 20 AND CodeWidth(code$, size1 + 1, 0, under$) <= roomW AND CodeHeight(code$, size1 + 1, 0, under$) <= roomH: size1 = size1 + 1: LOOP
            img = CodeImage(code$, size1, 0, under$): problem$ = CodeError
        END IF
        IF img < -1 THEN
            state$ = CodeKind(code$)
            IF kind = 1 OR kind > 5 THEN IF CodeReadable(code$, 0, 0, under$) THEN state$ = state$ + ", read back: right" ELSE state$ = state$ + ", hard to read: use more contrast"
        END IF
    END IF

    ColumnAt 350, 48, roomW
    IF img < -1 THEN
        SmallText state$
        NextHeight SpaceBelow
        PictureBox img
    ELSE
        Paragraph "No code: " + problem$
    END IF

    IF save1 THEN
        save1 = 0
        IF img < -1 THEN f$ = SaveBox("Save the code", "code.png", "*.png;*.svg;*.eps;*.bmp") ELSE f$ = ""
        IF f$ <> "" THEN
            CodeSave f$, code$, 8, 0, under$
            IF CodeError = "" THEN Toast "Saved " + f$ ELSE MsgBox "Not saved", CodeError
        END IF
    END IF
LOOP
SYSTEM

FUNCTION MakeCode$ (kind, text$, level$)
    SELECT CASE kind
        CASE 1: MakeCode$ = QrGrid(text$, level$)
        CASE 2: MakeCode$ = MicroQrGrid(text$)
        CASE 3: MakeCode$ = DataMatrixGrid(text$)
        CASE 4: MakeCode$ = Pdf417Grid(text$)
        CASE 5: MakeCode$ = AztecGrid(text$)
        CASE 6: MakeCode$ = Code128Bars(text$)
        CASE 7: MakeCode$ = Ean13Bars(text$)
        CASE 8: MakeCode$ = Code39Bars(text$)
        CASE 9: MakeCode$ = Gs1Bars(text$)
    END SELECT
END FUNCTION

' Part n (from 1) of a list with | between the parts.
FUNCTION PartOf$ (list$, n)
    DIM i AS LONG, t AS STRING
    t = list$ + "|"
    FOR i = 2 TO n: t = MID$(t, INSTR(t, "|") + 1): NEXT
    PartOf$ = LEFT$(t, INSTR(t, "|") - 1)
END FUNCTION
