$ErrorActionPreference = "Stop"
$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
Set-Location $root
New-Item -ItemType Directory -Force build | Out-Null

$pdkRoot = if ($env:PDK_ROOT) { $env:PDK_ROOT } else { Join-Path $root "IHP-Open-PDK" }
$ioModel = Join-Path $pdkRoot "ihp-sg13g2/libs.ref/sg13g2_io/verilog/sg13g2_io.v"
if (-not (Test-Path $ioModel)) {
    throw "IHP IO model not found: $ioModel. Set PDK_ROOT or run the PDK install target first."
}

$sources = Get-Content rtl/files.f
& iverilog -g2012 -Wall -s tinygpu_chip_top -o build/elab.vvp $ioModel @sources
if ($LASTEXITCODE -ne 0) { throw "RTL elaboration failed" }

& iverilog -g2012 -Wall -s tb_tinygpu_chip_top -o build/sim.vvp $ioModel @sources sim/tb_tinygpu_chip_top.v
if ($LASTEXITCODE -ne 0) { throw "Simulation compile failed" }
& vvp build/sim.vvp
if ($LASTEXITCODE -ne 0) { throw "Simulation failed" }
