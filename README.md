# codemark

QR codes and barcodes for [QBNex](https://github.com/thirawat27/QBNex), as plain BASIC
statements: QR codes of every size and error level, EAN-13, EAN-8, UPC-A and Code 128, drawn on
the screen, printed in a console, or saved as PNG and SVG files. Written entirely in QBNex BASIC:
one file, no native library, the same on Windows, Linux and macOS.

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

## Install

```sh
qbit install codemark          # from the registry
qbit install ./codemark        # or from a copy of this repository
```

## Showcase

<p align="center"><img src="docs/images/labels.png" width="640" alt="The labels example: EAN-13, UPC-A, Code 128 and a QR code in a window"></p>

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
| [labels](examples/labels.bas) | shelf labels: EAN-13, UPC-A, Code 128 and a QR code, drawn and saved |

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
says why.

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

## Correct by test

A QR code that is a little wrong is no use, so every part is checked against other programs:

- QR matrices of 91 texts at all four levels, versions 1 to 40, in digits, capitals and bytes, are
  the same module for module as those of [python-qrcode](https://github.com/lincolnloop/python-qrcode)
  with the same mask, and the mask chosen is the one with the lowest penalty by the rules of
  ISO/IEC 18004.
- The PNG files are read back and decoded by OpenCV's QR reader, Thai text included.
- EAN-13, EAN-8 and UPC-A bars are the same as those of
  [python-barcode](https://github.com/WhyNotHugo/python-barcode); Code 128 bars are decoded back
  to their text and their check symbol is checked.

The tests in `tests/cases` keep the results; CI runs them on Windows, Linux and macOS.

[docs/reference.md](docs/reference.md) has every statement and function.

## License

MIT
