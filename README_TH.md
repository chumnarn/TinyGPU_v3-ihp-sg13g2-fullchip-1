# คู่มือ TinyGPU_v3 Full-Chip ASIC

คู่มือนี้อธิบายวิธีตรวจสอบและสร้าง full-chip ASIC ของ TinyGPU_v3 ด้วย
LibreLane 3 และ IHP SG13G2 PDK ตั้งแต่การเตรียมเครื่องมือจนถึงการตรวจผลลัพธ์

โครงการนี้อ้างอิง RTL จาก
[`pongsagon/ttsky26a_TinyGPU_v3`](https://github.com/pongsagon/ttsky26a_TinyGPU_v3)
ที่ commit:

```text
4bf02bd66ad72ec3036ffe354e20e7a846bf047c
```

RTL ต้นฉบับทั้ง 11 ไฟล์ใน `rtl/` ไม่ถูกแก้ไขสถาปัตยกรรม ส่วนที่เพิ่มใหม่คือ
full-chip wrapper, pad ring, timing constraints และไฟล์ช่วยรัน flow

## 1. ภาพรวมชิป

โมดูลบนสุดสำหรับ physical implementation คือ:

```text
tinygpu_chip_top
```

ภายในประกอบด้วย:

```text
tinygpu_chip_top
├── IHP SG13G2 input pads
├── IHP SG13G2 VGA output pads
├── IHP SG13G2 bidirectional QSPI pads
├── core และ I/O power pads
├── tt_um_TinyGPU_v3
│   ├── VGA timing generator
│   ├── graphics/rasterization pipeline
│   ├── programmable pixel shader
│   ├── multiplier, divider และ dot-product units
│   ├── QSPI controller
│   └── gamepad interface
├── pad fillers และ corner cells
├── bond pads
└── seal ring ที่เพิ่มในขั้นตอน stream-out
```

ชิปใช้ clock 25.175 MHz หรือคาบประมาณ 39.722 ns โดย clock เดียวกันขับทั้ง
VGA, graphics pipeline, shader, QSPI controller และ gamepad logic

## 2. จำนวน pads และข้อกำหนด package

pad ring มีทั้งหมด 32 pads:

| กลุ่ม | จำนวน |
|---|---:|
| Clock และ reset | 2 |
| SPI latency configuration | 3 |
| Gamepad | 3 |
| VGA | 8 |
| QSPI | 8 |
| VDD/VSS core | 4 |
| IOVDD/IOVSS | 4 |
| **รวม** | **32** |

แรงดันที่คาดหมาย:

| Rail | แรงดันใช้งาน |
|---|---:|
| VDD | 1.2 V nominal |
| VSS | 0 V |
| IOVDD | 3.3 V nominal |
| IOVSS | 0 V |

มี power pad อย่างละสองตัวสำหรับ VDD, VSS, IOVDD และ IOVSS การเลือกจำนวนนี้
เป็นจุดเริ่มต้นสำหรับ implementation เท่านั้น ยังต้องตรวจ IR drop,
simultaneous-switching noise, package inductance และกระแสจริงก่อน tapeout

package ต้องมีขา bonded อย่างน้อย 32 ขา หากต้องการ test/debug pins หรือ
exposed ground paddle จะต้องเลือก package ที่มีจำนวนขามากขึ้น

ตำแหน่งและลำดับ pads อ่านได้จาก:

```text
physical/padframe.csv
```

## 3. การแมปสัญญาณ

### VGA

| Pad vector | หน้าที่ |
|---|---|
| `vga_PAD[0]` | R1 |
| `vga_PAD[1]` | G1 |
| `vga_PAD[2]` | B1 |
| `vga_PAD[3]` | VSYNC |
| `vga_PAD[4]` | R0 |
| `vga_PAD[5]` | G0 |
| `vga_PAD[6]` | B0 |
| `vga_PAD[7]` | HSYNC |

เอาต์พุตสีเป็น RGB อย่างละ 2 บิต ต้องออกแบบ resistor DAC, VGA connector,
ESD path และ PCB impedance ภายนอกชิปให้เหมาะสม

### QSPI

| Pad vector | หน้าที่ |
|---|---|
| `qspi_PAD[0]` | Flash CS |
| `qspi_PAD[1]` | SD0 |
| `qspi_PAD[2]` | SD1 |
| `qspi_PAD[3]` | SCK |
| `qspi_PAD[4]` | SD2 |
| `qspi_PAD[5]` | SD3 |
| `qspi_PAD[6]` | RAM-A CS |
| `qspi_PAD[7]` | RAM-B CS |

QSPI pad ใช้ `sg13g2_IOPadInOut16mA` แม้ CS และ SCK จะทำงานเป็น output
เป็นหลัก เพื่อคงการแมป `uio_in/uio_out/uio_oe` ของ Tiny Tapeout core
โดยไม่เปลี่ยน architecture ภายใน

### Gamepad และ configuration

```text
cfg_latency_PAD[2:0] = QSPI latency configuration
gamepad_latch_PAD    = gamepad latch
gamepad_clk_PAD      = gamepad clock
gamepad_data_PAD     = gamepad serial data
```

`ui_in[3]` และ `ui_in[7]` ถูกผูกเป็น logic 0 ภายใน wrapper ส่วน `ena`
ถูกผูกเป็น logic 1

## 4. โครงสร้างไฟล์

```text
TinyGPU_v3-ihp-sg13g2-fullchip-1/
├── config.yaml
├── Makefile
├── README.md
├── README_TH.md
├── constraints/
│   ├── pnr.sdc
│   └── signoff.sdc
├── physical/
│   └── padframe.csv
├── rtl/
│   ├── tinygpu_chip_top.v
│   ├── files.f
│   └── RTL ต้นฉบับของ TinyGPU_v3
├── sim/
│   └── tb_tinygpu_chip_top.v
├── scripts/
│   └── check.ps1
└── ip/
    └── bondpad_70x70_novias/
```

ไฟล์สำคัญ:

- `rtl/tinygpu_chip_top.v` — wrapper และ IHP pad instances
- `config.yaml` — LibreLane 3 Chip flow และลำดับ pad ring
- `constraints/pnr.sdc` — timing constraints ระหว่าง PNR
- `constraints/signoff.sdc` — timing constraints สำหรับ signoff
- `rtl/files.f` — source list ตามลำดับ
- `physical/padframe.csv` — ตาราง pad/package
- `Makefile` — คำสั่งหลักสำหรับติดตั้ง ตรวจสอบ และรัน flow

## 5. เครื่องมือที่ต้องใช้

แนะนำให้รันบน Linux, WSL2 หรือ Nix environment ที่ LibreLane รองรับ

เครื่องมือหลัก:

- LibreLane 3
- IHP SG13G2 PDK
- Ciel
- Yosys
- OpenROAD
- KLayout
- Magic
- Netgen
- Icarus Verilog
- Verilator
- GNU Make

ตรวจว่าเครื่องมืออยู่ใน `PATH`:

```sh
librelane --version
ciel --version
iverilog -V
verilator --version
make --version
```

หากใช้ Nix ให้เข้า environment ของ LibreLane ก่อนรันคำสั่งในคู่มือนี้

## 6. ติดตั้ง IHP SG13G2 PDK

เข้า directory โครงการ:

```sh
cd TinyGPU_v3-ihp-sg13g2-fullchip-1
```

ติดตั้ง PDK revision ที่กำหนดไว้ใน Makefile:

```sh
make pdk
```

PDK จะถูกติดตั้งลงใน:

```text
./IHP-Open-PDK/ihp-sg13g2
```

ตรวจไฟล์สำคัญ:

```sh
test -f IHP-Open-PDK/ihp-sg13g2/libs.tech/librelane/config.tcl
test -f IHP-Open-PDK/ihp-sg13g2/libs.ref/sg13g2_io/verilog/sg13g2_io.v
test -f IHP-Open-PDK/ihp-sg13g2/libs.ref/sg13g2_io/lef/sg13g2_io.lef
```

หากมี PDK อยู่ที่ตำแหน่งอื่น ให้กำหนด:

```sh
export PDK_ROOT=/absolute/path/to/IHP-Open-PDK
```

## 7. ตรวจ RTL และจำลองการทำงาน

รัน elaboration และ smoke simulation:

```sh
make check
```

ขั้นตอนนี้:

1. อ่าน IHP I/O Verilog model
2. อ่าน RTL ทุกไฟล์จาก `rtl/files.f`
3. elaborate `tinygpu_chip_top`
4. compile testbench
5. ปล่อย reset
6. ตรวจว่า VGA ไม่เป็นค่า unknown
7. สร้าง waveform ที่ `build/tinygpu_chip_top.vcd`

ผลสำเร็จควรมีข้อความลักษณะ:

```text
PASS: wrapper elaborated, reset released, VGA=88 QSPI=ZZ
```

`QSPI=ZZ` ในช่วงที่ตรวจไม่ใช่ความผิดพลาด แต่หมายถึง pad อยู่ในสถานะ
high-impedance ตาม output-enable ของ core

รัน lint:

```sh
make lint
```

warning จาก RTL upstream ควรได้รับการตรวจทีละรายการ แต่ไม่ควรแก้ logic
โดยอัตโนมัติเพียงเพื่อกำจัด warning

### ตรวจบน Windows

ถ้าติดตั้ง Icarus Verilog แล้ว และมี PDK อยู่ในเครื่อง:

```powershell
$env:PDK_ROOT = "C:\path\to\IHP-Open-PDK"
.\scripts\check.ps1
```

## 8. รัน synthesis

ทดสอบถึงขั้น Yosys synthesis ก่อน:

```sh
make synth
```

คำสั่งนี้หยุดหลัง `Yosys.Synthesis` เพื่อให้ตรวจ:

- module หรือ cell ที่หาไม่พบ
- latch ที่ไม่ได้ตั้งใจ
- unmapped cells
- จำนวน standard cells
- combinational loops
- warning เกี่ยวกับ memory/register arrays
- พื้นที่ logic โดยประมาณ

ถ้า synthesis ผ่าน จึงดำเนินการ full-chip flow

## 9. รัน LibreLane 3 full-chip flow

รัน:

```sh
make run
```

หรือใช้คำสั่งตรง:

```sh
librelane --manual-pdk \
  --pdk-root "$PWD/IHP-Open-PDK" \
  --pdk ihp-sg13g2 \
  --save-views-to final \
  config.yaml
```

ต้องใช้ `--manual-pdk` เพราะ IHP SG13G2 ใช้ PDK configuration จาก repository
โดยตรง ไม่ใช่ PDK family ที่ LibreLane ดาวน์โหลดแบบปกติทั้งหมด

flow จะดำเนินการโดยประมาณดังนี้:

1. Verilog lint
2. Yosys synthesis
3. STA ก่อน PNR
4. Floorplan
5. สร้าง pad ring
6. เพิ่ม corner และ pad filler cells
7. เพิ่ม bond pads
8. สร้าง core PDN และเชื่อม power pads
9. Placement
10. Clock-tree synthesis
11. Global และ detailed routing
12. Timing repair และ signoff STA
13. Antenna, DRC และ LVS checks
14. GDS stream-out
15. เพิ่ม seal ring ผ่าน KLayout script ของ PDK

ห้ามใช้ผลจาก flow ที่จบโดยมี error เป็นข้อมูล tapeout แม้จะมี GDS ถูกสร้างขึ้น

## 10. เปิดผลลัพธ์

เปิด run ล่าสุดใน OpenROAD:

```sh
make openroad
```

เปิดใน KLayout:

```sh
make klayout
```

ตรวจด้วยสายตาอย่างน้อย:

- pad ทั้ง 32 ตัวครบและเรียงตาม `physical/padframe.csv`
- corner cells ครบทั้งสี่มุม
- filler cells ปิดช่องว่างของ pad ring
- bond pads อยู่บน signal และ power pads
- core ring เชื่อมถึง VDD/VSS pads
- ไม่มี signal routing ตัดผ่าน seal ring
- clock/reset pads อยู่ด้านใต้ตาม configuration
- QSPI pads ถูกจัดเป็นกลุ่ม
- VGA pads ถูกจัดเป็นกลุ่ม
- die boundary และ seal-ring clearance ถูกต้อง

## 11. Timing constraints

clock constraint:

```tcl
create_clock -name sys_clk -period 39.722 [get_pins clk_pad/p2c]
```

PNR ใช้ clock uncertainty 0.25 ns และ signoff baseline ใช้ 0.50 ns

QSPI ถูกกำหนด false path ใน baseline SDC เนื่องจากยังไม่มีข้อมูลของ:

- รุ่นและ timing ของ flash
- รุ่นและ timing ของ RAM/PSRAM
- QSPI mode และ SCK frequency ที่ต้อง signoff
- package delay
- PCB trace delay/skew
- input/output capacitance
- operating voltage และ temperature

ก่อน tapeout ต้องแทน false paths ด้วย generated clock และ min/max I/O delays
ที่คำนวณจากอุปกรณ์และบอร์ดจริง

gamepad signals เป็น asynchronous inputs และ RTL upstream ไม่มี CDC
synchronizers จึงถูก false-path ไว้ เพื่อคง architecture เดิม สำหรับผลิตภัณฑ์จริง
ควรเพิ่ม synchronizers หรือพิสูจน์ protocol/CDC อย่างเป็นทางการ

## 12. หน่วยความจำภายนอก

TinyGPU_v3 ไม่ใช่ GPU แบบ self-contained โดยพื้นที่ข้อมูลหลักอยู่ใน
flash และ RAM/PSRAM ภายนอกผ่าน QSPI

memory map ที่ RTL upstream ระบุ:

```text
0       : front framebuffer
38400   : back framebuffer
76800   : Z-buffer
153600  : texture หรือ triangle data
```

ระบบจริงจึงต้องมีอย่างน้อย:

- QSPI flash สำหรับ program/shader/texture/geometry
- QSPI RAM หรือ PSRAM สำหรับ framebuffer และ Z-buffer

ต้องตรวจข้อจำกัด burst transaction ของ RAM ที่เลือกด้วย เพราะ comment
ใน RTL เตือนว่าบาง transaction อาจยาวกว่าข้อจำกัด 8 µs ของอุปกรณ์บางชนิด

## 13. การอ่านรายงานก่อนยอมรับผล

หลัง flow จบ ให้ตรวจ:

### Synthesis

- ไม่มี unmapped logic cells
- ไม่มี black box ที่ไม่ตั้งใจ
- ไม่มี inferred latch ใหม่
- จำนวน flip-flops และ combinational cells สมเหตุสมผล

### Timing

- setup slack ผ่านทุก PVT corner
- hold slack ผ่านทุก PVT corner
- ไม่มี unconstrained endpoints ที่ไม่ทราบสาเหตุ
- clock-tree skew และ insertion delay ยอมรับได้

### Routing

- global routing ไม่มี congestion
- detailed routing ไม่มี violation
- antenna repair สำเร็จ

### Physical verification

- KLayout และ Magic DRC ผ่าน
- LVS ผ่าน
- powered netlist ตรงกับ layout
- seal ring และ bond pads อยู่ใน final GDS

### Power integrity

- ตรวจ IR drop
- ตรวจ current density/electromigration
- ตรวจจำนวน power pads
- ตรวจ simultaneous switching ของ VGA และ QSPI

## 14. Debug flow ที่ปิด DRC

หากต้องการแยกปัญหาที่เกิดจาก PDK rule deck สามารถรัน:

```sh
make run-nodrc
```

คำสั่งนี้ใช้สำหรับ debug เท่านั้น ผลลัพธ์ไม่พร้อมสำหรับ tapeout เพราะปิด
DRC, antenna หรือ density checks บางส่วน

## 15. ข้อจำกัดที่ยังต้องยืนยัน

1. IHP Open PDK ยังระบุสถานะเป็น preview และไม่ควรถือว่า production-ready
   โดยไม่มีการตรวจจาก foundry
2. ยังต้องรัน LibreLane full flow ใน environment ที่ติดตั้งเครื่องมือครบ
3. ขนาด die 1600 x 1600 µm เป็นค่าเริ่มต้น ต้องปรับตาม utilization,
   routing, bond-pad clearance และ shuttle rules
4. การเลือก pad 16 mA ต้องตรวจร่วมกับ resistor DAC, QSPI memory,
   package และ PCB จริง
5. ต้องสร้าง QSPI signoff constraints จากอุปกรณ์ภายนอกที่เลือก
6. ต้องตรวจ CDC ของ gamepad
7. ต้องตรวจ IR drop, electromigration และ power-pad count
8. ต้องยืนยัน seal ring จาก final GDS ไม่ใช่จาก RTL หรือ config เพียงอย่างเดียว
9. ต้องทำ package pin assignment และ PCB schematic review
10. ต้องได้รับการตรวจ DRC/LVS และ tapeout checklist จาก IHP/shuttle

## 16. ลำดับการทำงานที่แนะนำ

```sh
cd tinygpu_v3_ihp_fullchip
make pdk
make check
make lint
make synth
make run
make openroad
make klayout
```

จากนั้น:

1. แก้เฉพาะปัญหาที่มีหลักฐานจากรายงาน
2. เพิ่ม timing model ของ flash/RAM/package/PCB
3. รัน full flow ใหม่
4. ตรวจ STA, DRC, LVS, antenna และ density
5. ตรวจ IR drop และ electromigration
6. ตรวจ final GDS พร้อม pad/bond/seal ring
7. ทำ package และ PCB review
8. ส่ง foundry/shuttle pre-tapeout review

ชุดไฟล์นี้เป็น implementation starting point ที่พร้อมรัน LibreLane 3
แต่จะถือว่า tapeout-ready ได้ต่อเมื่อ full physical verification และข้อสมมติ
ด้าน memory, package, power และ timing ได้รับการยืนยันครบถ้วนแล้ว
