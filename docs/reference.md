# Reference

Every statement and function of codemark. `[...]` may be left out. Names that start with `cm` are
the module's own and may change.

Import the module that has what you use. A program compiles only the modules it imports, and
`codemark` alone compiles much faster than all of them.

| import | what is in it | brings |
|---|---|---|
| `codemark` | [QR codes](#qr-codes), `QrGrid`, the [barcodes](#barcodes) EAN, UPC-A and Code 128, `CodeError` | |
| `codemark_phone` | [text for a phone](#text-for-a-phone): `QrWifi`, `QrVcard` ... | `codemark` |
| `codemark_bars` | [more barcodes](#more-barcodes), [GS1](#gs1), `CodeKind` | `codemark` |
| `codemark_grids` | [Data Matrix, PDF417, Aztec, Micro QR, QR codes in parts](#codes-with-rows) | `codemark_bars` |
| `codemark_draw` | [any code: draw, save, style](#any-code-draw-save-style), [sheets of labels](#sheets-of-labels) | `codemark_bars` |
| `codemark_read` | [reading](#reading) | `codemark_draw` |
| `codemark_thai` | [PromptPay and Thai](#promptpay-and-thai) | `codemark_draw`, the siamtext package |

Sizes out of range are the same in every statement and function: a `scale`, `moduleWidth` or
`height` below 1 counts as 1, a `border` below 0 as 0, and anything above 1000000 as 1000000. A PNG of
more than 2147483648 pixels (256 MB in memory) is not made (`CodeError`); a picture of the `Code`
statements has up to 32000 pixels a side and 50 million in all.

## QR codes

`level$` is `"L"`, `"M"` (default), `"Q"` or `"H"`. `scale` is pixels (PNG, screen) or units
(SVG) for a module; `border` is the light margin in modules (4 is what the standard asks for).

| | |
|---|---|
| `QrMake(text$, [level$], [version], [mask], [eci])` | makes the code: -1, or 0 when the text is too long or the level is wrong (`CodeError` says which). `version` 1 to 40 is a size that is wanted (0: the smallest), `mask` 0 to 7 a mask (-1: the best), `eci` names the character set of the bytes, 26 for UTF-8 (-1: it is not said) |
| `QrSize` | modules on a side of the code made last, without the border: 21 to 177; 0 before `QrMake` |
| `QrDark(x, y)` | -1 when the module at column `x`, row `y` (from 0) is dark; 0 outside the code |
| `QrVersion` | 1 to 40; 0 when the last `QrMake` made no code |
| `QrMask` | 0 to 7: the mask with the lowest penalty, or the one that was asked for |
| `QrText(text$, [level$], [style$], [border])` | lines of text, each ending in `CHR$(10)`. `"blocks"`: two rows a line with `█ ▀ ▄`, light modules drawn (a dark console); `"invert"`: dark modules drawn; `"ascii"`: `##` and two spaces a module. `border` default 4 |
| `QrDraw text$, x, y, [scale], [border], [level$], [ink~&], [paper~&]` | on the current image (`_DEST`); default scale 4, black on white |
| `QrSavePng file$, text$, [scale], [border], [level$]` | a black and white PNG; default scale 8 |
| `QrSaveSvg file$, text$, [scale], [border], [level$]` | an SVG with one path; default scale 8 |
| `QrPng(text$, [scale], [border], [level$])` | the PNG that `QrSavePng` writes, as a string: for a web page, a mail or a bot. `""` when no code can be made |
| `QrSvg(text$, [scale], [border], [level$])` | the same for the SVG |

**A size for a chat or a page.** Keep the border of 4 and the default scale of 8. Such pictures were
still read after they were made smaller to 240 x 240 pixels, with texts of up to 250 bytes; below about
3 pixels a module not every reader could.

Every statement that takes `text$` makes the code again, so after it `QrSize`, `QrDark`,
`QrVersion` and `QrMask` describe that code.

**How text is stored.** All digits: numeric mode. All of `0-9 A-Z`, space and `$%*+-./:`:
alphanumeric mode. Anything else: byte mode, the bytes of the string as they are (UTF-8 in a QBNex
program), without an ECI unless you ask for one. One mode for the whole text.

**Capacity at level L, version 40:** 7089 digits, 4296 alphanumeric characters, 2953 bytes. M,
Q and H hold less (`QrMake` gives 0 when it does not fit).

**What is made.** ISO/IEC 18004: Reed-Solomon error correction over GF(256) with the polynomial
`x^8+x^4+x^3+x^2+1`, the blocks of the standard interleaved, finder, timing and alignment
patterns, format information (BCH 15,5) and from version 7 version information (BCH 18,6). The
mask is the one of the eight with the lowest penalty (runs, 2 x 2 blocks, finder-like patterns
and the balance of dark and light), counted on the finished symbol.

## Codes with rows

These give a string of rows of `1` (dark) and `0`, each ending in `CHR$(10)`, without the light
margin: what the `Code` statements below take. `""` and `CodeError` when a code cannot be made.
`QrGrid` is in `codemark`, the others in `codemark_grids`.
Text that is not ASCII is marked as UTF-8 in Data Matrix, PDF417 and Aztec.

| | |
|---|---|
| `QrGrid(text$, [level$], [version], [mask], [eci])` | the QR code of `text$`; the last three as in `QrMake` |
| `QrPartGrid(text$, part, parts, [level$], [version])` | code `part` of the 2 to 16 QR codes that hold `text$` together (structured append); a UTF-8 character is not cut |
| `MicroQrGrid(text$, [level$], [version])` | Micro QR, 11 to 17 modules a side, up to 35 digits, 21 capitals or 15 bytes. `level$` is `"L"`, `"M"`, `"Q"` or `""` (default: the smallest code); `version` 1 to 4 or 0 |
| `DataMatrixGrid(text$, [shape$])` | Data Matrix ECC 200. `shape$` is `"square"` (default, 10 x 10 to 144 x 144), `"rectangle"` or rows x columns such as `"16x48"`. Up to 3116 digits or 1555 bytes |
| `Pdf417Grid(text$, [columns], [level])` | PDF417. `columns` 1 to 30 (0: about three times as wide as high), `level` of error correction 0 to 8 (-1: what the standard advises) |
| `AztecGrid(text$, [percent])` | Aztec. `percent` 5 to 90 (default 23) of the code is error correction |

### GS1

In `codemark_bars`, `Gs1DataMatrixGrid` in `codemark_grids`.

`text$` has its application identifiers in brackets, `"(01)09506000134352(17)261225(10)AB-12"`; a
bracket in a value is written `\(`. The identifiers, lengths, characters, dates and check digits are
checked against the GS1 Syntax Dictionary; rules between identifiers are not.

| | |
|---|---|
| `Gs1Data(text$)` | the data as it is put in a code, `CHR$(29)` after values of any length |
| `Gs1Bars(text$)` | GS1-128, up to 48 characters of data |
| `Gs1QrGrid(text$, [level$], [version])` | GS1 QR code |
| `Gs1DataMatrixGrid(text$, [shape$])` | GS1 DataMatrix |

## Text for a phone

`'$IMPORT:'codemark_phone'`. The text to put in a QR code: `QrGrid(QrWifi("Shop", "secret123"))`. Signs that need it are escaped.
`""` and `CodeError` when something is wrong.

| | |
|---|---|
| `QrWifi(network$, [password$], [security$], [hidden])` | joins a network. `security$` is `"WPA"` (default, WPA2 and WPA3 too), `"WEP"` or `"nopass"`; without a password it is `nopass` |
| `QrVcard(who$, [phone$], [email$], [company$], [job$], [web$], [address$])` | a contact, vCard 3.0 |
| `QrMeCard(who$, [phone$], [email$], [web$], [address$], [note$])` | a contact in a shorter form |
| `QrMail(address$, [subject$], [body$])` | a mail to send |
| `QrSms(number$, [message$])`, `QrPhone(number$)` | a message, a call; spaces, brackets and hyphens are taken out of the number |
| `QrGeo(latitude, longitude)` | a place on the map, to 6 decimals |
| `QrEvent(what$, start$, [finish$], [place$], [notes$])` | an event: `"2026-12-31 18:00"`, or `"2026-12-31"` for whole days (`finish$` is the last one) |
| `QrUrl(url$)` | a web address: `https://` is added when there is none, Thai letters and spaces in the path are encoded |

## Barcodes

The bars are a string of `"1"` (bar) and `"0"` (space), one character a module, without the quiet
zone. Draw and save statements add a light margin of `border` modules (default 10) on both sides.

| | |
|---|---|
| `EanCheckDigit(digits$)` | the GS1 check digit (weights 3 and 1 from the right) of 7 (EAN-8), 11 (UPC-A) or 12 (EAN-13) digits; -1 when `digits$` is not digits |
| `EanValid(code$)` | -1 when `code$` is 8, 12 or 13 digits ending in the right check digit |
| `Ean13Bars(digits$, [addon$])` | 95 modules; 12 digits (the check digit is added) or 13 (it is checked). `addon$` is 2 or 5 digits that stand right of the code |
| `Ean8Bars(digits$, [addon$])` | 67 modules; 7 or 8 digits |
| `UpcaBars(digits$, [addon$])` | 95 modules; 11 or 12 digits |
| `Ean2Bars(digits$)`, `Ean5Bars(digits$)` | an add-on alone |
| `Code128Bars(text$)` | characters 32 to 126. Set C (two digits a symbol) for 4 or more digits at the start or end, 6 or more between, or a text of digits only; set B for the rest. With the check symbol and the stop (13 modules). Up to about 290 symbols |
| `BarDraw bars$, x, y, [moduleWidth], [height], [border], [ink~&], [paper~&]` | default 2 pixels a module, 60 high |
| `BarSavePng file$, bars$, [moduleWidth], [height], [border]` | a black and white PNG |
| `BarSaveSvg file$, bars$, [moduleWidth], [height], [border]` | an SVG with one path |
| `BarPng(bars$, [moduleWidth], [height], [border])`, `BarSvg(bars$, ...)` | the same files as strings; `""` for no bars |

A wrong code gives `""`; `BarDraw` and the save statements do nothing with `""`.

### More barcodes

`'$IMPORT:'codemark_bars'`.

| | |
|---|---|
| `UpceBars(digits$, [addon$])` | 51 modules; 6, 7 or 8 digits, or a UPC-A of 12 that has a short form |
| `UpceToUpca(digits$)` | the 12 digits a UPC-E stands for |
| `IsbnBars(isbn$, [addon$])` | the EAN-13 of a book, from an ISBN of 13 or 10 characters, hyphens allowed |
| `IssnBars(issn$, [addon$], [variant$])` | the EAN-13 of a magazine; `variant$` is two digits (default `"00"`) |
| `Code39Bars(text$, [check], [fullAscii])` | capitals, digits, space and `-.$/+%`. `check` adds the check character; `fullAscii` allows characters 0 to 127, for readers set to it |
| `Code93Bars(text$)` | characters 0 to 127, with its two check characters |
| `CodabarBars(text$, [start$], [finish$])` | digits and `-$:/.+` between two of the letters A to D (default A) |
| `ItfBars(digits$, [check])` | Interleaved 2 of 5; a 0 is put before an odd number of digits. `check` adds a check digit |
| `Itf14Bars(digits$)` | ITF-14 for cartons, 13 or 14 digits; without the frame that is printed round it |

## Any code: draw, save, style

`'$IMPORT:'codemark_draw'`. `code$` is what a function that ends in `Bars` or `Grid` gives. In all of these `scale` is the pixels
of a module (0: 2 for bars and PDF417, 4 for the others), `height` that of the bars (0: 30 modules),
`caption$` the text under the code (`"auto"`: the digits or text of a barcode; `""`: none) and
`border` the light margin in modules (-1: what the code needs). EAN and UPC codes get long guard bars
and their digits in the usual places.

| | |
|---|---|
| `CodeDraw code$, x, y, [scale], [height], [caption$], [border]` | on the current image (`_DEST`), which has 32 bits |
| `CodeImage(code$, ...)` | a new 32-bit image, for `_FREEIMAGE` later; 0 when it cannot be made |
| `CodeWidth(code$, ...)`, `CodeHeight(code$, ...)` | the size of the picture in pixels |
| `CodeSave file$, code$, ...` | a file; its name ends in `.png`, `.svg`, `.eps` or `.bmp` |
| `CodeFile(kind$, code$, ...)` | the bytes of that file: `kind$` is `"png"`, `"svg"`, `"eps"` or `"bmp"` |
| `CodeConsole(code$, [style$], [border])` | lines of text, `style$` as in `QrText` |
| `CodeColor ink~&, [paper~&], [eyes~&]` | the colours from now on. A paper with alpha 0 is transparent (white in BMP); `eyes~&` is for the finder patterns of a QR code |
| `CodeGradient ink~&, ink2~&, [direction$]` | from one colour to the other: `"down"`, `"right"`, `"diagonal"` (default), `"radial"` |
| `CodeShape modules$, [eyes$]` | QR and Micro QR: modules `"square"`, `"round"` or `"dots"`, finder patterns `"square"`, `"round"` or `"circle"` |
| `CodeLogo file$, [percent]` | a picture in the middle of QR codes, 5 to 40 percent (default 20) of the width; `""` ends it. When it hides more than can be repaired no picture is made: use level H |
| `CodeLogoImage image&, [percent]` | the same with an image, which is copied; 0 ends it |
| `CodeFont file$` | a TrueType file for the captions in PNG, BMP and on the screen; `""` for the built-in font. Text that is not ASCII takes a Thai font of the computer when none is set |
| `CodeDpi dpi` | written in saved files, so that they are printed at that size; 0 leaves it out |
| `CodePlain` | black on white, square, no logo, the built-in font, no dpi |

Captions in SVG and EPS are text, shown in the font of the program that opens them; those in EPS are
ASCII only. The old statements (`QrDraw`, `QrSavePng`, `BarDraw`, ...) do not use the style.

### Sheets of labels

| | |
|---|---|
| `CodeSheet columns, rows, [paper$], [margin], [gap]` | starts a sheet. `paper$` is `"A4"` (default), `"A5"`, `"A6"`, `"Letter"`, `"Legal"` or millimetres as `"100x150"`; `margin` (8) and `gap` (2) are millimetres |
| `CodeSheetAdd code$, [caption$], [copies]` | fills the next label, or the next `copies` |
| `CodeSheetPages` | how many pages there are |
| `CodeSheetSave file$` | saves them at the dpi of `CodeDpi`, or 300. Page 2 of `labels.png` is `labels-2.png` |

## Reading

`'$IMPORT:'codemark_read'`; `CodeKind` is in `codemark_bars`.

| | |
|---|---|
| `CodeRead(file$)` | the text of the QR code or barcode in a picture file; `""` and `CodeError` when there is none |
| `CodeReadImage(image&)` | the same for an image |
| `CodeFound` | what the last of these found, as `CodeKind` names it |
| `CodeReadable(code$, [scale], [height], [caption$], [border])` | -1 when the picture with the style that is set can be read back |
| `CodeKind(code$)` | `"EAN-13"` `"EAN-8"` `"UPC-A"` `"UPC-E"` `"EAN-2"` `"EAN-5"` `"Code 128"` `"GS1-128"` `"Code 39"` `"Code 93"` `"Codabar"` `"ITF"` `"QR"` `"Micro QR"` `"Data Matrix"` `"PDF417"` `"Aztec"` or `""` |
| `CodeValue(code$)` | the text in bars or in the rows of a QR code; an add-on follows after a space |

Pictures have to be clean: a saved code, a screenshot, a scan. QR codes may be turned to any side,
barcodes by quarter turns. Damaged QR codes are repaired as their level allows. Micro QR, Data Matrix,
PDF417 and Aztec are not read, nor a QR code in kanji mode.

## PromptPay and Thai

`'$IMPORT:'codemark_thai'` brings `codemark_draw`, the siamtext package and these functions.

| | |
|---|---|
| `PromptPayGrid(target$, [amount], [level$])` | the PromptPay QR code for a mobile number, a Thai ID or tax number, or an e-wallet ID; with an amount of 0 the one who pays types it |
| `PromptPayCaption(target$, [amount])` | `"081-234-5678  1,250.00 บาท"`, for the caption |
| `CodeConsoleText(code$, caption$, [style$], [border])` | `CodeConsole` with a caption in the middle under it, Thai too |

## Errors

| | |
|---|---|
| `CodeError` | why the last function or statement that makes, draws, saves or reads a code failed; `""` when it did not |

## Files

PNG files of the `Qr` and `Bar` statements are greyscale, 1 bit a pixel, and compressed; those of
`CodeSave` have a palette of two colours, or 24 or 32 bits when there are more. A file of the same name is replaced. When a file cannot be written (no such folder, a file that is
in use), the program goes on and `CodeError` says so.
