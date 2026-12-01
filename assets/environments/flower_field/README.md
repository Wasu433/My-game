# พื้นหลังทุ่งดอกไม้

ทุ่งดอกไม้แบ่งเป็น 2 ช่วง (area) วิ่งชนขอบขวาของช่วงไหน เกมจะเปลี่ยนไปช่วงถัดไป ช่วงสุดท้ายคือช่วงที่มาเรียรออยู่

## รูปพื้นหลัง

`area_1.png` และ `area_2.png` เป็นภาพ pixel art ที่สร้างจากโค้ด `source/FieldBuild.cs` (ใช้เครื่องมือวาดร่วมกับแผนที่อื่นใน `../pixel_art/PixelArt.cs`) ในรูปมีหญ้า ทางดิน เนินผา ต้นสน และพุ่มไม้

- ดอกไม้สีฟ้า **ไม่ได้อยู่ในรูป** เกมวาดเองใน `scripts/levels/flower_field.gd` (คลาส `FlowerChunk`) เพื่อให้ดอกไม้ไหวตามลมและเหี่ยวได้
- รูปวาดที่ขนาดครึ่งหนึ่ง (`ART_SCALE` = 2): 1 ช่อง pixel ในรูป = 3 pixel ในไฟล์ = 1.5 pixel ในเกม

## แก้รูป

1. แก้ตำแหน่งทางดิน เนินผา ต้นสน หรือจำนวนพุ่มไม้ใน `source/FieldBuild.cs`
2. รันใน PowerShell (ในโฟลเดอร์ `source`):
   ```
   Add-Type -Path ..\..\pixel_art\PixelArt.cs, FieldBuild.cs -ReferencedAssemblies System.Drawing
   [FieldBuild]::Run("..")
   ```
3. โค้ดจะพิมพ์ `AREAS` ออกมา ให้นำไปวางแทนของเดิมใน `scripts/levels/flower_field.gd` (กล่องชนของเนินผาและพุ่มไม้ใช้ค่าจากตรงนี้)
4. เปิด Godot หนึ่งครั้งเพื่อให้ import รูปใหม่

## ปรับดอกไม้

ใน `flower_field.gd`:
- `FLOWER_SPACING` ยิ่งมาก ดอกไม้ยิ่งน้อย
- `FLOWER_PATCHES` (-1 ถึง 1) ยิ่งมาก ยิ่งมีพื้นหญ้าโล่งระหว่างกอดอกไม้มากขึ้น
- `WITHER_RADIUS` คือระยะรอบตัวโรสที่ดอกไม้จะเหี่ยว
