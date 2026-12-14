' A QR code three ways: in the console, as a PNG and as an SVG.
'   qb run examples/hello.bas
'$IMPORT:'codemark'
$CONSOLE:ONLY

link$ = "https://github.com/thirawat27/codemark"
PRINT QrText(link$)
QrSavePng "hello.png", link$
QrSaveSvg "hello.svg", link$
PRINT "QR version"; QrVersion; "-"; QrSize; "x"; QrSize; "modules. Saved hello.png and hello.svg."
SYSTEM
