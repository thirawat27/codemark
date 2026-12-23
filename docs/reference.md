# Reference

Every statement and function of codemark. `[...]` may be left out. Names that start with `cm` are
the module's own and may change.

Sizes out of range are the same in every statement and function: a `scale`, `moduleWidth` or
`height` below 1 counts as 1, a `border` below 0 as 0.

## QR codes

`level$` is `"L"`, `"M"` (default), `"Q"` or `"H"`. `scale` is pixels (PNG, screen) or units
(SVG) for a module; `border` is the light margin in modules (4 is what the standard asks for).

| | |
|---|---|
| `QrMake(text$, [level$])` | makes the code: -1, or 0 when the text is too long or the level is wrong (`CodeError` says which) |
| `QrSize` | modules on a side of the code made last, without the border: 21 to 177; 0 before `QrMake` |
| `QrDark(x, y)` | -1 when the module at column `x`, row `y` (from 0) is dark; 0 outside the code |
| `QrVersion` | 1 to 40; 0 when the last `QrMake` made no code |
| `QrMask` | 0 to 7, the mask with the lowest penalty |
| `QrText(text$, [level$], [style$], [border])` | lines of text, each ending in `CHR$(10)`. `"blocks"`: two rows a line with `█ ▀ ▄`, light modules drawn (a dark console); `"invert"`: dark modules drawn; `"ascii"`: `##` and two spaces a module. `border` default 4 |
| `QrDraw text$, x, y, [scale], [border], [level$], [ink~&], [paper~&]` | on the current image (`_DEST`); default scale 4, black on white |
| `QrSavePng file$, text$, [scale], [border], [level$]` | a black and white PNG; default scale 8 |
| `QrSaveSvg file$, text$, [scale], [border], [level$]` | an SVG with one path; default scale 8 |
| `QrPng(text$, [scale], [border], [level$])` | the PNG that `QrSavePng` writes, as a string: for a web page, a mail or a bot. `""` when no code can be made |
| `QrSvg(text$, [scale], [border], [level$])` | the same for the SVG |

Every statement that takes `text$` makes the code again, so after it `QrSize`, `QrDark`,
`QrVersion` and `QrMask` describe that code.

**How text is stored.** All digits: numeric mode. All of `0-9 A-Z`, space and `$%*+-./:`:
alphanumeric mode. Anything else: byte mode, the bytes of the string as they are (UTF-8 in a QBNex
program), without an ECI. One mode for the whole text.

**Capacity at level L, version 40:** 7089 digits, 4296 alphanumeric characters, 2953 bytes. M,
Q and H hold less (`QrMake` gives 0 when it does not fit).

**What is made.** ISO/IEC 18004: Reed-Solomon error correction over GF(256) with the polynomial
`x^8+x^4+x^3+x^2+1`, the blocks of the standard interleaved, finder, timing and alignment
patterns, format information (BCH 15,5) and from version 7 version information (BCH 18,6). The
mask is the one of the eight with the lowest penalty (runs, 2 x 2 blocks, finder-like patterns
and the balance of dark and light), counted on the finished symbol.

## Barcodes

The bars are a string of `"1"` (bar) and `"0"` (space), one character a module, without the quiet
zone. Draw and save statements add a light margin of `border` modules (default 10) on both sides.

| | |
|---|---|
| `EanCheckDigit(digits$)` | the GS1 check digit (weights 3 and 1 from the right) of 7 (EAN-8), 11 (UPC-A) or 12 (EAN-13) digits; -1 when `digits$` is not digits |
| `EanValid(code$)` | -1 when `code$` is 8, 12 or 13 digits ending in the right check digit |
| `Ean13Bars(digits$)` | 95 modules; 12 digits (the check digit is added) or 13 (it is checked) |
| `Ean8Bars(digits$)` | 67 modules; 7 or 8 digits |
| `UpcaBars(digits$)` | 95 modules; 11 or 12 digits |
| `Code128Bars(text$)` | characters 32 to 126. Set C (two digits a symbol) for 4 or more digits at the start or end, 6 or more between, or a text of digits only; set B for the rest. With the check symbol and the stop (13 modules). Up to about 290 symbols |
| `BarDraw bars$, x, y, [moduleWidth], [height], [border], [ink~&], [paper~&]` | default 2 pixels a module, 60 high |
| `BarSavePng file$, bars$, [moduleWidth], [height], [border]` | a black and white PNG |
| `BarSaveSvg file$, bars$, [moduleWidth], [height], [border]` | an SVG with one path |

A wrong code gives `""`; `BarDraw` and the save statements do nothing with `""`.

## Errors

| | |
|---|---|
| `CodeError` | why the last `QrMake`, `Ean13Bars`, `Ean8Bars`, `UpcaBars` or `Code128Bars` failed; `""` when it did not |

## Files

PNG files are greyscale, 1 bit a pixel, and compressed. A file of the same name is replaced.
