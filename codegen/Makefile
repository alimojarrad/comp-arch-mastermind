# Codegen simulation with Icarus Verilog (Member 2 - Sena)
#   make        -> run both LFSR and unit tests
#   make lfsr   -> run LFSR period & valid-code testbench
#   make units  -> run distinct_check, code_reg, guess_reg, attempt_counter tests

all: lfsr units

lfsr:
	iverilog -g2012 -Wall -o tb_lfsr.vvp lfsr16.v distinct_check.v tb_lfsr.v
	vvp -n tb_lfsr.vvp

units:
	iverilog -g2012 -Wall -o tb_codegen_units.vvp distinct_check.v code_reg.v guess_reg.v attempt_counter.v tb_codegen_units.v
	vvp -n tb_codegen_units.vvp

wave_lfsr: lfsr
	gtkwave tb_lfsr.vcd &

wave_units: units
	gtkwave tb_codegen_units.vcd &

clean:
	rm -f tb_lfsr.vvp tb_lfsr.vcd tb_codegen_units.vvp tb_codegen_units.vcd

.PHONY: all lfsr units wave_lfsr wave_units clean
