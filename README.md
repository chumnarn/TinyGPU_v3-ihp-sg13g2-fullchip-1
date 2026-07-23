# TinyGPU_v3 full-chip port for LibreLane 3 / IHP SG13G2

This directory is a standalone ASIC implementation of upstream
[`pongsagon/ttsky26a_TinyGPU_v3`](https://github.com/pongsagon/ttsky26a_TinyGPU_v3)
at commit `4bf02bd66ad72ec3036ffe354e20e7a846bf047c`. The upstream GPU RTL is
copied unchanged into `rtl/`; only `rtl/tinygpu_chip_top.v` is new.

## What is implemented

- LibreLane 3 `Chip` flow and IHP `sg13g2_stdcell` / `sg13g2_io`.
- 32-pad ring: 24 functional signals and eight supply pads.
- IHP input, 16 mA output, 16 mA bidirectional, core/IO supply pad cells.
- Automatic `sg13g2_Corner` and I/O filler insertion by the PDK pad-ring setup.
- 70 x 70 um bond-pad macro copied from the official IHP LibreLane template.
- PDK-configured KLayout seal-ring step. The seal ring is generated at stream-out;
  it is not an RTL cell.
- Separate PNR and signoff SDC files, pad ordering, RTL simulation, lint and
  synthesis helpers.

## Pin and package summary

The 24 signal pads are: clock and active-low reset (2), SPI latency configuration
(3), gamepad latch/clock/data (3), VGA RGB222 plus HSYNC/VSYNC (8), and QSPI (8).
The QSPI vector preserves upstream mapping: bit 0 flash CS, 1 SD0, 2 SD1, 3 SCK,
4 SD2, 5 SD3, 6 RAM-A CS, 7 RAM-B CS.

There are two pads for each of VDD (nominal 1.2 V core), VSS, IOVDD (3.3 V), and
IOVSS. Thus a package needs at least 32 bonded pins. Add package-level exposed
paddle/grounds or test pins only after electrical/package review. The current
1600 x 1600 um die and two supply pads per rail are engineering starting points,
not an IR-drop or package-signoff result.

## Exact commands

Use Linux, WSL2, or a LibreLane-supported Nix environment. Install LibreLane 3,
`ciel`, Icarus Verilog, Verilator, GNU Make, and the normal LibreLane tools.

```sh
cd TinyGPU_v3-ihp-sg13g2-fullchip-1

# Install the pinned PDK snapshot into ./IHP-Open-PDK.
make pdk

# Elaborate and run the wrapper smoke test.
make check

# Optional standalone lint.
make lint

# Stop after synthesis for a fast area/netlist check.
make synth

# Complete chip flow, including pad ring, bond pads, corner/filler cells,
# PDN, routing, signoff checks and stream-out/seal-ring support.
make run
```

Equivalent direct command:

```sh
librelane --manual-pdk \
  --pdk-root "$PWD/IHP-Open-PDK" \
  --pdk ihp-sg13g2 \
  --save-views-to final \
  config.yaml
```

Inspect the latest results:

```sh
make openroad
make klayout
```

Only for debugging a PDK/tool-rule problem, not for tapeout:

```sh
make run-nodrc
```

On Windows with Icarus already installed, point at an existing manual PDK:

```powershell
$env:PDK_ROOT = "C:\path\to\IHP-Open-PDK"
.\scripts\check.ps1
```

## Timing model and required board devices

The 25.175 MHz input is both pixel and system clock. PNR uses a 39.722 ns period
and 0.25 ns uncertainty; signoff uses 0.50 ns uncertainty.

QSPI is deliberately cut from the system-clock STA in these baseline constraints.
The core generates QSPI SCK and uses external flash plus RAM/PSRAM. Before signoff,
replace the QSPI false paths with generated-clock and min/max I/O delays derived
from the selected memories, PCB/package skew, voltage, and temperature corners.
The design is not self-contained: it requires external nonvolatile storage and
external random-access memory for program/texture/geometry/frame/depth data.

The upstream gamepad signals are asynchronous to the system clock and are not
synchronized in the RTL. They are false-pathed here to describe the RTL as-is.
For a production chip, add CDC synchronizers or formally justify the interface
protocol; doing so was intentionally left out to avoid altering the core.

## PDK and flow limitations / assumptions

- The IHP Open PDK describes itself as a preview and not currently intended for
  production use. Foundry tapeout review remains mandatory.
- IHP's LibreLane support requires `--manual-pdk`; `config.yaml` uses schema
  version 3 and the `Chip` flow.
- The PDK supplies IO GDS/LEF/liberty/CDL/Verilog, corner and filler cells. The
  official template states that the bond-pad macro is not yet part of the PDK,
  so the template macro is vendored under `ip/`.
- Seal-ring generation is provided through the PDK's
  `KLAYOUT_SEALRING_SCRIPT`. Its geometry is not validated until a complete
  KLayout stream-out run succeeds with the installed PDK revision.
- The selected 16 mA VGA/QSPI pads are conservative functional choices. VGA
  resistor DAC values, edge rate, simultaneous switching noise, ESD, drive
  strength, and the final package must be reviewed electrically.
- No internal SRAM macros were added because the architecture explicitly uses
  external QSPI memory. Small RTL arrays remain synthesized as standard cells.
- `GRT_ALLOW_CONGESTION` is false. If routing fails, increase die/core area before
  accepting congestion or weakening checks.

## File map

- `rtl/tinygpu_chip_top.v`: full-chip wrapper and IHP pad cells
- `rtl/files.f`: authoritative ordered RTL source list
- `config.yaml`: LibreLane 3 chip configuration and pad ordering
- `constraints/pnr.sdc`, `constraints/signoff.sdc`: timing constraints
- `physical/padframe.csv`: human-readable package/pad map
- `sim/tb_tinygpu_chip_top.v`: smoke test
- `scripts/check.ps1`, `Makefile`: validation and build entry points
