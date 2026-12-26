# Changelog

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and the package follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2026-12-26

### Added

- `QrGrid` gives a QR code as rows of 1 and 0. It and `QrMake` take a version, a mask and an ECI.
- `Ean13Bars`, `Ean8Bars` and `UpcaBars` take an add-on of 2 or 5 digits; `Ean2Bars` and `Ean5Bars` make one alone.
- `BarPng` and `BarSvg` give the files of `BarSavePng` and `BarSaveSvg` as strings.
- Module `codemark_draw`: any code with the text under it, drawn or saved as PNG, SVG, EPS or BMP (`CodeDraw`, `CodeSave`, `CodeFile`, `CodeImage`, `CodeConsole`), with colours, gradients, round modules, a logo, a font and a dpi, and sheets of labels (`CodeSheet`).
- Module `codemark_bars`: UPC-E, ISBN, ISSN, Code 39, Code 93, Codabar, ITF, ITF-14 and GS1-128, GS1 data for QR codes, and `CodeKind`.
- Module `codemark_grids`: Data Matrix, GS1 DataMatrix, PDF417, Aztec, Micro QR, and a text over 2 to 16 QR codes.
- Module `codemark_phone`: the text of QR codes for Wi-Fi, contacts, mails, messages, calls, places, events and web addresses.
- Module `codemark_read`: reads QR codes and barcodes in pictures (`CodeRead`, `CodeReadImage`), and checks a finished picture (`CodeReadable`).
- Module `codemark_thai`: PromptPay codes and Thai captions, with the siamtext package.
- Examples `designer` and `reader`.

### Changed

- QR codes are made five to seven times as fast, SVG texts four times, PNG files and drawing about three times.
- A file that cannot be written (no such folder, a file in use, no name) sets `CodeError` and the program goes on; it was a runtime error.
- Sizes above 1000000 count as 1000000.

### Fixed

- A PNG with a very large scale, height or border ended the program with "Out of string space"; now `CodeError` says that the picture would be too large. `QrText` with a border above 1000 does the same.
- The width and height in an SVG with a very large scale were wrong.

### Upgrading

- Programs written for 0.1 need no change: everything they use is still in `codemark`.
- A program that caught the runtime error of a file that cannot be written has to look at `CodeError` instead.
- The package now installs siamtext too. Only `codemark_thai` uses it.

## [0.1.1] - 2026-12-23

### Added

- `QrPng` and `QrSvg` give the files as strings.

### Changed

- PNG files have 1 bit a pixel and are compressed.

### Fixed

- A scale, height or module width below 1 counts as 1 and a border below 0 as 0, in every statement, and the variables of the program are left as they are.
- `QrVersion` and `QrMask` are 0 when no code was made.
- `Code128Bars` takes texts of up to about 290 symbols, and longer ones set `CodeError`.

## [0.1.0] - 2026-12-14

- First release: QR codes (versions 1 to 40, levels L, M, Q and H), EAN-13, EAN-8, UPC-A and Code 128, drawn, as text, or saved as PNG and SVG.
