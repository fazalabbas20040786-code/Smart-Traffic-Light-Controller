# Simulate the RTL with Icarus Verilog (https://steveicarus.github.io/iverilog/)
IVERILOG ?= iverilog
VVP ?= vvp
SRC = ../rtl/traffic_controller.v ../rtl/tb_traffic_controller.v

.PHONY: all run wave clean
all: run

sim.vvp: $(SRC)
	$(IVERILOG) -g2012 -o sim.vvp $(SRC)

run: sim.vvp
	$(VVP) sim.vvp

wave: run
	gtkwave traffic_controller.vcd

clean:
	rm -f sim.vvp traffic_controller.vcd
