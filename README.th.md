# codemark

สร้าง QR code และบาร์โค้ดใน [QBNex](https://github.com/thirawat27/QBNex) ด้วยคำสั่ง BASIC ธรรมดา
ได้ QR code ทุกขนาดและทุกระดับการกู้ข้อมูล บาร์โค้ด EAN-13, EAN-8, UPC-A และ Code 128 วาดลงบนจอ
พิมพ์ในคอนโซล หรือบันทึกเป็นไฟล์ PNG และ SVG เขียนด้วยภาษา QBNex ล้วน ไฟล์เดียว ไม่มีไลบรารีภายนอก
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

## ติดตั้ง

```sh
qbit install codemark          # จากทะเบียนกลาง
qbit install ./codemark        # หรือจากสำเนาของ repo นี้
```

## ตัวอย่าง

| | |
|---|---|
| [hello](examples/hello.bas) | QR code ในคอนโซล เป็นไฟล์ PNG และ SVG |
| [promptpay](examples/promptpay.bas) | QR พร้อมเพย์ในหน้าต่าง สแกนจ่ายด้วยแอปธนาคารไทยได้ |
| [labels](examples/labels.bas) | ป้ายติดชั้นวางสินค้า มี EAN-13, UPC-A, Code 128 และ QR code วาดบนจอและบันทึกเป็นไฟล์ |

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

## ทดสอบจนมั่นใจว่าถูก

QR code ที่ผิดแม้นิดเดียวก็ใช้งานไม่ได้ ทุกส่วนจึงตรวจเทียบกับโปรแกรมอื่น

- QR ของข้อความ 91 แบบ ครบสี่ระดับ ขนาด 1 ถึง 40 ทั้งแบบตัวเลข ตัวพิมพ์ใหญ่ และไบต์ ตรงกับ
  [python-qrcode](https://github.com/lincolnloop/python-qrcode) ทุกช่องเมื่อใช้ mask เดียวกัน และ mask ที่เลือก
  คือแบบที่ได้คะแนนโทษต่ำสุดตามกติกาของ ISO/IEC 18004
- ไฟล์ PNG ที่สร้างถูกอ่านกลับด้วยตัวอ่าน QR ของ OpenCV ได้ถูกต้อง รวมถึงข้อความภาษาไทย
- บาร์โค้ด EAN-13, EAN-8 และ UPC-A ตรงกับ [python-barcode](https://github.com/WhyNotHugo/python-barcode)
  ส่วน Code 128 ถอดรหัสกลับได้ข้อความเดิมและเลขตรวจสอบถูกต้อง

เทสต์ใน `tests/cases` เก็บผลเหล่านี้ไว้ และ CI รันบน Windows, Linux และ macOS

ทุกคำสั่งและฟังก์ชันอยู่ใน [docs/reference.md](docs/reference.md)

## สัญญาอนุญาต

MIT
