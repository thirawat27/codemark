# codemark

สร้าง QR code และบาร์โค้ดใน [QBNex](https://github.com/thirawat27/QBNex) ด้วยคำสั่ง BASIC ธรรมดา
ได้ QR code ทุกขนาดและทุกระดับการกู้ข้อมูล รวมถึง Micro QR, Data Matrix, PDF417, Aztec, EAN, UPC, Code 128, GS1
และบาร์โค้ดอื่นอีกหกแบบ วาดลงบนจอ พิมพ์ในคอนโซล หรือบันทึกเป็นไฟล์ PNG, SVG, EPS และ BMP ใส่สี โลโก้
และข้อความใต้โค้ดได้ และอ่านโค้ดจากรูปได้ด้วย เขียนด้วยภาษา QBNex ล้วน ไม่มีไลบรารีภายนอก
ใช้ได้เหมือนกันบน Windows, Linux และ macOS

[English](README.md)

```basic
'$IMPORT:'codemark'
$CONSOLE:ONLY

QrSavePng "link.png", "https://github.com/thirawat27/codemark"
BarSavePng "milk.png", Ean13Bars("885012345678")
PRINT QrText("สวัสดี")
SYSTEM
```

แค่นี้ก็ได้รูป QR code รูปบาร์โค้ด และ QR code ที่แสดงในคอนโซล ไม่ต้องตั้งค่าอะไรก่อน

`codemark` มี QR code, EAN, UPC-A และ Code 128 ส่วนที่เหลือแยกเป็นโมดูล โปรแกรมจึงคอมไพล์เฉพาะส่วนที่ใช้

| import | |
|---|---|
| `codemark_draw` | วาดและบันทึกโค้ดทุกแบบ พร้อมข้อความ สี รูปทรง และโลโก้ มี EPS กับ BMP และแผ่นป้าย |
| `codemark_bars` | UPC-E, ISBN, ISSN, Code 39, Code 93, Codabar, ITF และ GS1 (มากับ `codemark_draw`) |
| `codemark_grids` | Data Matrix, PDF417, Aztec, Micro QR และการแบ่งข้อความเป็นหลาย QR code |
| `codemark_phone` | Wi-Fi รายชื่อติดต่อ อีเมล นัดหมาย และอื่นๆ สำหรับมือถือ |
| `codemark_read` | อ่านโค้ดจากรูป (มี `codemark_draw` มาด้วย) |
| `codemark_thai` | พร้อมเพย์และข้อความไทย (มี `codemark_draw` มาด้วย) |

ทุกโมดูลมี `codemark` มาด้วย จึงเขียน `'$IMPORT:` แค่หนึ่งหรือสองบรรทัดก็พอ

## ติดตั้ง

```sh
qbit install codemark          # จากทะเบียนกลาง
qbit install ./codemark        # หรือจากสำเนาของ repo นี้
```

## Showcase

<p align="center"><img src="docs/images/labels.png" width="640" alt="ตัวอย่าง labels: EAN-13, UPC-A และ Code 128 พร้อมตัวเลข กับ QR code ที่มีข้อความไทย ในหน้าต่าง"></p>

ภาพบนคือหน้าต่างของ [`labels`](examples/labels.bas) ส่วน [`hello`](examples/hello.bas) พิมพ์ QR code ในคอนโซล:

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

## ตัวอย่าง

| | |
|---|---|
| [hello](examples/hello.bas) | QR code ในคอนโซล เป็นไฟล์ PNG และ SVG |
| [promptpay](examples/promptpay.bas) | QR พร้อมเพย์ในหน้าต่าง สแกนจ่ายด้วยแอปธนาคารไทยได้ |
| [labels](examples/labels.bas) | ป้ายติดชั้นวางสินค้า วาดบนจอ บันทึกเป็นไฟล์ และจัดเป็นแผ่นใน PDF พร้อมพิมพ์ ต้องติดตั้งเพิ่ม `qbit install pagecraft` |
| [designer](examples/designer.bas) | พิมพ์ข้อความ เลือกแบบโค้ด รูปทรง และสี แล้วบันทึก ต้องติดตั้งเพิ่ม `qbit install formkit` |
| [reader](examples/reader.bas) | อ่านข้อความจาก QR code หรือบาร์โค้ดในรูป |

## QR code

```basic
QrSavePng "pay.png", payload$                 ' 8 พิกเซลต่อหนึ่งช่อง ขอบ 4 ช่อง
QrSavePng "pay.png", payload$, 10, 4, "H"     ' ขนาด ขอบ ระดับ
QrSaveSvg "pay.svg", payload$                 ' คมชัดทุกขนาด เหมาะกับงานพิมพ์
png$ = QrPng(payload$)                        ' แบบเดียวกันแต่ไม่ต้องมีไฟล์ มี QrSvg ด้วย
QrDraw payload$, x, y, 4                      ' วาดบนจอหรือภาพใดก็ได้ (_DEST)
PRINT QrText(payload$)                        ' แสดงในคอนโซล
```

ระดับบอกว่าโค้ดเปื้อนหรือขาดได้แค่ไหนแล้วยังอ่านได้ `"L"` 7%, `"M"` 15% (ค่าเริ่มต้น), `"Q"` 25%, `"H"` 30%
ขนาด (version) จะเลือกให้เองเป็นขนาดเล็กที่สุดที่ใส่ข้อความได้ ตั้งแต่ 21 x 21 ถึง 177 x 177 ช่อง
ข้อความจะเก็บแบบตัวเลข แบบตัวพิมพ์ใหญ่ (`A-Z 0-9 $%*+-./:` และช่องว่าง) หรือแบบไบต์ เลือกแบบที่สั้นที่สุดให้เอง
ภาษาไทยและข้อความ UTF-8 อื่นใช้ได้ มือถือทุกเครื่องอ่านได้ ที่ระดับ L ใส่ได้สูงสุด 7089 ตัวเลข
4296 ตัวพิมพ์ใหญ่ หรือ 2953 ไบต์

ถ้าจะวาดเอง ใช้ `QrMake(text$, [level$])` สร้างโค้ดก่อน แล้ว `QrSize` คือจำนวนช่องต่อด้าน
และ `QrDark(x, y)` เป็น -1 ถ้าช่องนั้นเป็นสีเข้ม

```basic
IF QrMake("สวัสดี", "Q") THEN
    FOR y = 0 TO QrSize - 1
        FOR x = 0 TO QrSize - 1
            IF QrDark(x, y) THEN LINE (x * 6, y * 6)-STEP(5, 5), _RGB32(0, 80, 160), BF
        NEXT
    NEXT
END IF
```

`QrText(text$, [level$], [style$])` มีสามแบบ `"blocks"` สำหรับคอนโซลพื้นมืด (ค่าเริ่มต้น), `"invert"`
สำหรับพื้นสว่าง และ `"ascii"` ที่ใช้ `##`

ถ้าข้อความยาวเกินไป `QrMake` จะได้ 0 และคำสั่งอื่นจะไม่ทำอะไร ดูสาเหตุได้จาก `CodeError`
รวมถึงตอนที่บันทึกไฟล์ไม่ได้

## บาร์โค้ด

```basic
b$ = Ean13Bars("885012345678")      ' 12 หลัก: เติมเลขตรวจสอบให้
b$ = Ean13Bars("8850123456787")     ' 13 หลัก: ตรวจเลขตรวจสอบให้
b$ = Ean8Bars("9638507")
b$ = UpcaBars("03600029145")
b$ = Code128Bars("INV-2026-0042")   ' ตัวอักษร ตัวเลข และเครื่องหมาย (รหัส 32 ถึง 126)

BarDraw b$, x, y, 2, 60             ' ความกว้างต่อช่อง ความสูง
BarSavePng "label.png", b$, 3, 100
BarSaveSvg "label.svg", b$
```

แท่งบาร์โค้ดเป็นสตริงของ `1` (แท่งดำ) กับ `0` (ช่องว่าง) หนึ่งตัวต่อหนึ่งช่อง จะเอาไปวาดแบบไหนก็ได้
`EanCheckDigit("885012345678")` คืนเลขตรวจสอบ (7) และ `EanValid(code$)` ตรวจรหัส EAN-8, UPC-A หรือ EAN-13
ส่วน Code 128 จะสลับไปใช้ชุดตัวเลขเมื่อเจอตัวเลขติดกันยาวๆ ทำให้บาร์โค้ดสั้นลง
ถ้ารหัสไม่ถูกต้องจะได้ `""` และ `CodeError` บอกสาเหตุ

## โค้ดแบบอื่น

โค้ดแบบอื่นมาจากฟังก์ชันที่ลงท้ายด้วย `Bars` หรือ `Grid` แล้วใช้คำสั่งชุดเดียวกันวาดหรือบันทึกได้ทุกแบบ

```basic
'$IMPORT:'codemark_draw'      ' CodeSave, CodeDraw ... และบาร์โค้ด
'$IMPORT:'codemark_grids'     ' Data Matrix, PDF417, Aztec, Micro QR

CodeSave "milk.svg", Ean13Bars("885012345678")      ' มีตัวเลขข้างใต้และแท่งกั้นยาวตามมาตรฐาน
CodeSave "book.png", IsbnBars("978-0-306-40615-7", "51299"), 3   ' หนังสือ พร้อมรหัสเสริม
CodeSave "tube.png", DataMatrixGrid("A-0042"), 6
CodeSave "box.eps", Gs1Bars("(01)09506000134352(17)261225(10)AB-12")
CodeDraw AztecGrid("ticket 42"), 20, 20, 4          ' วาดบนจอหรือภาพ 32 บิตใดก็ได้
svg$ = CodeFile("svg", Pdf417Grid("a longer text")) ' ได้เป็นสตริง ใช้กับหน้าเว็บ อีเมล หรือบอต
PRINT CodeConsole(DataMatrixGrid("A-0042"))         ' แสดงในคอนโซล
```

| | |
|---|---|
| ร้านค้าและหนังสือ | `Ean13Bars` `Ean8Bars` `UpcaBars` `UpceBars` เติมรหัสเสริม 2 หรือ 5 หลักได้ และ `IsbnBars` `IssnBars` |
| สินค้าและคลัง | `Code128Bars` `Gs1Bars` `Code39Bars` `Code93Bars` `CodabarBars` `ItfBars` `Itf14Bars` |
| QR | `QrGrid` (กำหนดขนาด mask และ ECI ได้), `QrPartGrid` (แบ่งข้อความยาวเป็น 2 ถึง 16 โค้ด), `MicroQrGrid`, `Gs1QrGrid` |
| โค้ดสองมิติแบบอื่น | `DataMatrixGrid` `Gs1DataMatrixGrid` `Pdf417Grid` `AztecGrid` |

ข้อมูล GS1 เขียนโดยใส่รหัสบอกชนิดข้อมูลไว้ในวงเล็บ ก่อนสร้างจะตรวจความยาว ตัวอักษร วันที่ และเลขตรวจสอบให้

## สี รูปทรง และโลโก้

<p align="center"><img src="docs/images/designer.png" width="640" alt="ตัวอย่าง designer: QR code มุมมนไล่สีในหน้าต่างของ formkit"></p>

```basic
'$IMPORT:'codemark_read'      ' มี codemark_draw มาด้วย และมี CodeReadable

CodeGradient _RGB32(120, 0, 160), _RGB32(0, 90, 200)   ' หรือ CodeColor สีเข้ม, สีพื้น, สีมุม
CodeShape "round", "circle"                            ' ช่องเป็น square, round หรือ dots
CodeLogo "logo.png", 20                                ' โลโก้ตรงกลาง กว้าง 20% ของโค้ด
code$ = QrGrid("https://example.com", "H")
IF CodeReadable(code$, 8) THEN CodeSave "link.png", code$, 8, 0, "สแกนที่นี่"
IF CodeError <> "" THEN PRINT CodeError
CodePlain                                              ' กลับเป็นดำบนขาว
```

ถ้าโลโก้บังมากเกินกว่าที่จะกู้ข้อมูลได้ โปรแกรมจะไม่สร้างรูปให้ ส่วน `CodeReadable` ลองอ่านรูปที่ทำเสร็จแล้วกลับมาตรวจ
ถ้าอยากได้พื้นโปร่งใสให้ใช้สีพื้น `_RGBA32(0, 0, 0, 0)` และ `CodeDpi 300` จะบันทึกขนาดสำหรับงานพิมพ์ไว้ในไฟล์
ข้อความใต้โค้ดเป็นภาษาไทยได้ ยกเว้นไฟล์ EPS

`CodeSheet 3, 8` เริ่มแผ่นป้ายบนกระดาษ A4 แล้ว `CodeSheetAdd code$, "ราคา 45", 6` ใส่ป้ายเดียวกันหกดวง
และ `CodeSheetSave "labels.png"` บันทึกให้ครบทุกหน้า

## โค้ดที่มือถือทำงานต่อให้

```basic
'$IMPORT:'codemark_draw'
'$IMPORT:'codemark_phone'

CodeSave "wifi.png", QrGrid(QrWifi("ร้านของเรา", "secret123"))
CodeSave "card.png", QrGrid(QrVcard("สมชาย ใจดี", "+66 81 234 5678", "somchai@example.com"))
CodeSave "party.png", QrGrid(QrEvent("งานปีใหม่", "2026-12-31 18:00", "2027-01-01 01:00", "กรุงเทพฯ"))
```

ยังมี `QrMeCard`, `QrMail`, `QrSms`, `QrPhone`, `QrGeo` และ `QrUrl` ส่วนพร้อมเพย์อยู่ในโมดูลแยก
ซึ่งใช้แพ็กเกจ [siamtext](https://github.com/thirawat27/siamtext)

```basic
'$IMPORT:'codemark_thai'
$CONSOLE:ONLY
CodeSave "pay.png", PromptPayGrid("081-234-5678", 100), 8, 0, PromptPayCaption("081-234-5678", 100)
PRINT CodeConsoleText(PromptPayGrid("081-234-5678"), "สแกนเพื่อจ่ายเงิน")
SYSTEM
```

## อ่านโค้ดจากรูป

```basic
'$IMPORT:'codemark_read'

text$ = CodeRead("photo.png")          ' หรือ CodeReadImage(image&)
PRINT CodeFound; ": "; text$           ' QR: https://example.com
```

อ่าน QR code ที่หมุนมุมใดก็ได้ และบาร์โค้ดข้างต้นทุกแบบที่หมุนทีละ 90 องศา จากรูปที่ชัด เช่น โค้ดที่บันทึกไว้
ภาพหน้าจอ หรือภาพสแกน ไม่ได้ทำมาสำหรับรูปที่ถ่ายเอียงหรือแสงไม่ดี และยังไม่อ่าน Micro QR, Data Matrix, PDF417 และ Aztec

## ทดสอบจนมั่นใจว่าถูก

QR code ที่ผิดแม้นิดเดียวก็ใช้งานไม่ได้ ทุกส่วนจึงตรวจเทียบกับโปรแกรมอื่น

- QR ของข้อความ 91 แบบ ครบสี่ระดับ ขนาด 1 ถึง 40 ทั้งแบบตัวเลข ตัวพิมพ์ใหญ่ และไบต์ ตรงกับ
  [python-qrcode](https://github.com/lincolnloop/python-qrcode) ทุกช่องเมื่อใช้ mask เดียวกัน และ mask ที่เลือก
  คือแบบที่ได้คะแนนโทษต่ำสุดตามกติกาของ ISO/IEC 18004
- ไฟล์ PNG ที่สร้างถูกอ่านกลับด้วยตัวอ่าน QR ของ OpenCV ได้ถูกต้อง รวมถึงข้อความภาษาไทย
- โค้ดแบบอื่นทุกแบบอ่านกลับด้วย [zxing-cpp](https://github.com/zxing-cpp/zxing-cpp) ทั้ง Data Matrix ทุกขนาด, PDF417, Aztec,
  Micro QR และบาร์โค้ดพร้อมรหัสเสริม รวมถึงข้อความสุ่มอีกหลายพันแบบ ส่วนข้อความที่แบ่งเป็นหลายโค้ดต่อกลับด้วย OpenCV
- บาร์โค้ด EAN-13, EAN-8 และ UPC-A ตรงกับ [python-barcode](https://github.com/WhyNotHugo/python-barcode)
  ส่วน Code 128 ถอดรหัสกลับได้ข้อความเดิมและเลขตรวจสอบถูกต้อง

เทสต์ใน `tests/cases` เก็บผลเหล่านี้ไว้ และ CI รันบน Windows, Linux และ macOS

ทุกคำสั่งและฟังก์ชันอยู่ใน [docs/reference.md](docs/reference.md) และสิ่งที่เปลี่ยนในแต่ละรุ่นอยู่ใน [CHANGELOG.md](CHANGELOG.md)

## สัญญาอนุญาต

MIT
