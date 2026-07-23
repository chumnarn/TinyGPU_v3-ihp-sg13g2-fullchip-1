PDK_ROOT ?= $(CURDIR)/IHP-Open-PDK
PDK ?= ihp-sg13g2
PDK_COMMIT ?= 3b5a704ba6738aa686b08706187830e6284d2a10
IO_MODEL := $(PDK_ROOT)/$(PDK)/libs.ref/sg13g2_io/verilog/sg13g2_io.v
RTL := $(shell cat rtl/files.f)

.DEFAULT_GOAL := help

help:
	@echo "Targets: pdk check lint synth run run-nodrc openroad klayout clean"

pdk:
	ciel enable $(PDK_COMMIT) --pdk-root $(PDK_ROOT) --pdk-family $(PDK)

check:
	mkdir -p build
	iverilog -g2012 -Wall -s tinygpu_chip_top -o build/elab.vvp $(IO_MODEL) $(RTL)
	iverilog -g2012 -Wall -s tb_tinygpu_chip_top -o build/sim.vvp $(IO_MODEL) $(RTL) sim/tb_tinygpu_chip_top.v
	vvp build/sim.vvp

lint:
	verilator --lint-only --timing -Wall -Wno-fatal --top-module tinygpu_chip_top $(IO_MODEL) $(RTL)

synth:
	librelane --manual-pdk --pdk-root $(PDK_ROOT) --pdk $(PDK) --to Yosys.Synthesis config.yaml

run:
	librelane --manual-pdk --pdk-root $(PDK_ROOT) --pdk $(PDK) --save-views-to final config.yaml

run-nodrc:
	librelane --manual-pdk --pdk-root $(PDK_ROOT) --pdk $(PDK) --save-views-to final \
	  --skip KLayout.DRC --skip Magic.DRC --skip KLayout.Antenna --skip KLayout.Density config.yaml

openroad:
	librelane --manual-pdk --pdk-root $(PDK_ROOT) --pdk $(PDK) --last-run --flow OpenInOpenROAD config.yaml

klayout:
	librelane --manual-pdk --pdk-root $(PDK_ROOT) --pdk $(PDK) --last-run --flow OpenInKLayout config.yaml

clean:
	rm -rf build runs final

.PHONY: help pdk check lint synth run run-nodrc openroad klayout clean
