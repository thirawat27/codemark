# codemark

QR codes and barcodes for [QBNex](https://github.com/thirawat27/QBNex), as plain BASIC
statements: QR codes of every size and error level, Micro QR, Data Matrix, PDF417, Aztec, EAN, UPC,
Code 128, GS1 and six other barcodes, drawn on the screen, printed in a console, or saved as PNG, SVG,
EPS and BMP files, with colours, a logo and the text under them. It also reads codes in pictures.
Written entirely in QBNex BASIC: no native library, the same on Windows, Linux and macOS.

[ภาษาไทย](README.th.md)

```basic
'$IMPORT:'codemark'
$CONSOLE:ONLY

QrSavePng "link.png", "https://github.com/thirawat27/codemark"
BarSavePng "milk.png", Ean13Bars("885012345678")
PRINT QrText("Hello")
SYSTEM
```

That makes a QR code picture, a barcode picture, and a QR code in the console. There is nothing
to set up.

`codemark` has QR codes, EAN, UPC-A and Code 128. The rest is in modules of its own, so that a program
compiles only what it uses:

| import | |
|---|---|
| `codemark_draw` | any code with its text, colours, shapes and a logo; EPS and BMP too; sheets of labels |
| `codemark_bars` | UPC-E, ISBN, ISSN, Code 39, Code 93, Codabar, ITF and GS1 (comes with `codemark_draw`) |
| `codemark_grids` | Data Matrix, PDF417, Aztec, Micro QR and a text over several QR codes |
| `codemark_phone` | Wi-Fi, contacts, mails, events and more for a phone |
| `codemark_read` | reads codes in pictures (brings `codemark_draw`) |
| `codemark_thai` | PromptPay and Thai captions (brings `codemark_draw`) |

Each of them brings `codemark`, so one or two `'$IMPORT:` lines are enough.

## Install

```sh
qbit install codemark          # from the registry
qbit install ./codemark        # or from a copy of this repository
```

## Showcase

<p align="center"><img src="docs/images/labels.png" width="640" alt="The labels example: EAN-13, UPC-A and Code 128 with their digits, and a QR code with a Thai text, in a window"></p>

The window of [`labels`](examples/labels.bas). [`hello`](examples/hello.bas) prints a QR code in the console:

```text
█████████████████████████████████████
█████████████████████████████████████
████ ▄▄▄▄▄ ███ ▀▀▀▄▀ ▀▀▄ █ ▄▄▄▄▄ ████
████ █   █ █ █▀ ▄▀▀ █▀▄▀██ █   █ ████
████ █▄▄▄█ █ ▄█▀  █▀ █ ▄▄█ █▄▄▄█ ████
████▄▄▄▄▄▄▄█ █▄█ █ ▀ █▄█▄█▄▄▄▄▄▄▄████
████ ▀  ▄▄▄▀▀▄██ ▀██▀▄█ ▀█   ▄▄█▀████
████▄▄▀█  ▄█▀▀█▀▀ ▄  ▄██▀███▄▀█▀█████
████▄ ▀██ ▄▀▄▄█▀ █▄▄▀▄▀▀ ▀▀▀▀▄▄█▀████
████▀█▄█ █▄ ▀█▄  █▀ ▀█▄▀  ▀▀ ▄▄▀█████
████▀█▄█ ▄▄▀ █ ▄▀▀▀▄▀▄█ █ ▀ ▀▄ █▀████
████ █▄▀█▀▄  ██▄█ ▄▄ █▀█ ▀ ▄▄█▄▀█████
████▄███▄▄▄█▀█▀█ █▄█▀▄▄▄ ▄▄▄ ▀   ████
████ ▄▄▄▄▄ █▀█▀▄▀█▀▄▄▄   █▄█ ▄▄▀▀████
████ █   █ █ ██▀▀▀▀▄▀▄▄▀ ▄▄▄▄▀ ▀▀████
████ █▄▄▄█ █▄▀  ▄▄▀▄ ▄█▄  ▄ ▄ ▄ █████
████▄▄▄▄▄▄▄█▄█▄█▄████▄▄▄██▄▄▄█▄██████
█████████████████████████████████████
▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀▀

QR version 3 - 29 x 29 modules. Saved hello.png and hello.svg.
```

## Examples

| | |
|---|---|
| [hello](examples/hello.bas) | a QR code in the console, as a PNG and as an SVG |
| [promptpay](examples/promptpay.bas) | a PromptPay QR code in a window, to pay with a Thai bank app |
| [labels](examples/labels.bas) | shelf labels, drawn, saved, and on a sheet in a PDF to print; needs `qbit install pagecraft` |
| [designer](examples/designer.bas) | type a text, choose the code, its shape and colours, and save it; needs `qbit install formkit` |
| [reader](examples/reader.bas) | the text of the QR code or barcode in a picture |

## QR codes

```basic
QrSavePng "pay.png", payload$                 ' 8 pixels a module, a border of 4
QrSavePng "pay.png", payload$, 10, 4, "H"     ' scale, border, level
QrSaveSvg "pay.svg", payload$                 ' sharp at any size, for print
png$ = QrPng(payload$)                        ' the same without a file; also QrSvg
QrDraw payload$, x, y, 4                      ' on the screen or any image (_DEST)
PRINT QrText(payload$)                        ' in a console
```

The level says how much of the code can be dirty or torn and still be read: `"L"` 7%, `"M"` 15%
(the default), `"Q"` 25%, `"H"` 30%. The smallest version (21 x 21 to 177 x 177 modules) that
holds the text is taken. Text is stored as digits, as capitals (`A-Z 0-9 $%*+-./:` and space) or
as bytes, whichever is smallest; Thai and other UTF-8 text works, as every phone reads it. Up to
7089 digits, 4296 capitals or 2953 bytes fit, at level L.

To draw it yourself, `QrMake(text$, [level$])` makes the code; then `QrSize` is the number of
modules on a side and `QrDark(x, y)` is -1 for a dark module:

```basic
IF QrMake("Hello", "Q") THEN
    FOR y = 0 TO QrSize - 1
        FOR x = 0 TO QrSize - 1
            IF QrDark(x, y) THEN LINE (x * 6, y * 6)-STEP(5, 5), _RGB32(0, 80, 160), BF
        NEXT
    NEXT
END IF
```

`QrText(text$, [level$], [style$])` has three styles: `"blocks"` for a console with a dark
background (the default), `"invert"` for a light one, and `"ascii"` with `##`.

A text that is too long makes `QrMake` give 0 and the other statements do nothing; `CodeError`
says why, also when a file cannot be written.

## Barcodes

```basic
b$ = Ean13Bars("885012345678")      ' 12 digits: the check digit is added
b$ = Ean13Bars("8850123456787")     ' 13 digits: the check digit is checked
b$ = Ean8Bars("9638507")
b$ = UpcaBars("03600029145")
b$ = Code128Bars("INV-2026-0042")   ' letters, digits and signs (characters 32 to 126)

BarDraw b$, x, y, 2, 60             ' module width, height
BarSavePng "label.png", b$, 3, 100
BarSaveSvg "label.svg", b$
```

The bars are a string of `1` (a bar) and `0` (a space), one character for each module, so they
can be drawn any way you like. `EanCheckDigit("885012345678")` gives the check digit (7), and
`EanValid(code$)` checks an EAN-8, UPC-A or EAN-13. Code 128 switches to its digit set for runs of
digits, which makes the code shorter. A code that is not right gives `""` and `CodeError` says
why.

## More codes

Every other code comes from a function that ends in `Bars` or `Grid`, and one set of statements
draws and saves them all:

```basic
'$IMPORT:'codemark_draw'      ' CodeSave, CodeDraw ... and the barcodes
'$IMPORT:'codemark_grids'     ' Data Matrix, PDF417, Aztec, Micro QR

CodeSave "milk.svg", Ean13Bars("885012345678")      ' with its digits and long guard bars
CodeSave "book.png", IsbnBars("978-0-306-40615-7", "51299"), 3   ' and the add-on of a book
CodeSave "tube.png", DataMatrixGrid("A-0042"), 6
CodeSave "box.eps", Gs1Bars("(01)09506000134352(17)261225(10)AB-12")
CodeDraw AztecGrid("ticket 42"), 20, 20, 4          ' on the screen or any 32-bit image
svg$ = CodeFile("svg", Pdf417Grid("a longer text")) ' as a string: a page, a mail, a bot
PRINT CodeConsole(DataMatrixGrid("A-0042"))         ' in a console
```

| | |
|---|---|
| shops and books | `Ean13Bars` `Ean8Bars` `UpcaBars` `UpceBars` with 2- or 5-digit add-ons, `IsbnBars` `IssnBars` |
| goods and stores | `Code128Bars` `Gs1Bars` `Code39Bars` `Code93Bars` `CodabarBars` `ItfBars` `Itf14Bars` |
| QR | `QrGrid` (a version, a mask, an ECI), `QrPartGrid` (a text over 2 to 16 codes), `MicroQrGrid`, `Gs1QrGrid` |
| others with rows | `DataMatrixGrid` `Gs1DataMatrixGrid` `Pdf417Grid` `AztecGrid` |

GS1 data is written with its application identifiers in brackets; lengths, characters, dates and
check digits are checked before a code is made.

## Colours, shapes and a logo

<p align="center"><img src="docs/images/designer.png" width="640" alt="The designer example: a QR code with round modules and a gradient in a formkit window"></p>

```basic
'$IMPORT:'codemark_read'      ' brings codemark_draw; CodeReadable is here

CodeGradient _RGB32(120, 0, 160), _RGB32(0, 90, 200)   ' or CodeColor ink, paper, eyes
CodeShape "round", "circle"                            ' modules: square, round, dots
CodeLogo "logo.png", 20                                ' in the middle, 20% of the width
code$ = QrGrid("https://example.com", "H")
IF CodeReadable(code$, 8) THEN CodeSave "link.png", code$, 8, 0, "สแกนที่นี่"
IF CodeError <> "" THEN PRINT CodeError
CodePlain                                              ' back to black on white
```

A logo that hides more than the error correction can repair is refused, and `CodeReadable` reads
the finished picture back. A paper of `_RGBA32(0, 0, 0, 0)` is transparent, and `CodeDpi 300`
writes the size for printing into the file. Text under a code may be Thai, except in EPS.

`CodeSheet 3, 8` starts a sheet of labels on A4, `CodeSheetAdd code$, "price 45", 6` fills six of
them and `CodeSheetSave "labels.png"` saves as many pages as it takes.

## What a phone does with it

```basic
'$IMPORT:'codemark_draw'
'$IMPORT:'codemark_phone'

CodeSave "wifi.png", QrGrid(QrWifi("Our shop", "secret123"))
CodeSave "card.png", QrGrid(QrVcard("Somchai Jaidee", "+66 81 234 5678", "somchai@example.com"))
CodeSave "party.png", QrGrid(QrEvent("Party", "2026-12-31 18:00", "2027-01-01 01:00", "Bangkok"))
```

Also `QrMeCard`, `QrMail`, `QrSms`, `QrPhone`, `QrGeo` and `QrUrl`. PromptPay is in a module of its
own, which uses the [siamtext](https://github.com/thirawat27/siamtext) package:

```basic
'$IMPORT:'codemark_thai'
$CONSOLE:ONLY
CodeSave "pay.png", PromptPayGrid("081-234-5678", 100), 8, 0, PromptPayCaption("081-234-5678", 100)
PRINT CodeConsoleText(PromptPayGrid("081-234-5678"), "สแกนเพื่อจ่ายเงิน")
SYSTEM
```

## Reading

```basic
'$IMPORT:'codemark_read'

text$ = CodeRead("photo.png")          ' or CodeReadImage(image&)
PRINT CodeFound; ": "; text$           ' QR: https://example.com
```

It reads QR codes, turned to any side, and all the barcodes above, turned by quarters, in clean
pictures: saved codes, screenshots, scans. It is not made for photos taken at an angle or in bad
light, and does not read Micro QR, Data Matrix, PDF417 and Aztec.

## Correct by test

A QR code that is a little wrong is no use, so every part is checked against other programs:

- QR matrices of 91 texts at all four levels, versions 1 to 40, in digits, capitals and bytes, are
  the same module for module as those of [python-qrcode](https://github.com/lincolnloop/python-qrcode)
  with the same mask, and the mask chosen is the one with the lowest penalty by the rules of
  ISO/IEC 18004.
- The PNG files are read back and decoded by OpenCV's QR reader, Thai text included.
- Every other kind of code is decoded by [zxing-cpp](https://github.com/zxing-cpp/zxing-cpp): all sizes
  of Data Matrix, PDF417, Aztec, Micro QR and the barcodes with their add-ons, and thousands of texts
  made at random. The parts of a long text are joined by OpenCV.
- EAN-13, EAN-8 and UPC-A bars are the same as those of
  [python-barcode](https://github.com/WhyNotHugo/python-barcode); Code 128 bars are decoded back
  to their text and their check symbol is checked.

The tests in `tests/cases` keep the results; CI runs them on Windows, Linux and macOS.

[docs/reference.md](docs/reference.md) has every statement and function, [CHANGELOG.md](CHANGELOG.md)
what changed.

## License

MIT
