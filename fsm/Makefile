# FSM simulation with Icarus Verilog
#   make        -> compare the case FSM with the equation FSM
#   make wave   -> open the waveform in GTKWave

compare:
	iverilog -g2012 -Wall -o tb_fsm_compare.vvp mastermind_fsm.v mastermind_fsm_eq.v tb_fsm_compare.v
	vvp -n tb_fsm_compare.vvp

wave: compare
	gtkwave tb_fsm_compare.vcd &

clean:
	rm -f tb_fsm_compare.vvp tb_fsm_compare.vcd

.PHONY: compare wave clean
