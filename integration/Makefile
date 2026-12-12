# Full-game simulation with Icarus Verilog (Member 4 - Muhammet Necati)
#   make          -> full-game testbench with the case FSM
#   make eq       -> same testbench with the equation FSM (D2/D1/D0)
#   make all      -> every testbench of the project (all members) + both runs
#   make synth    -> quick synthesis check with Yosys (optional)
#   make wave     -> open the waveform in GTKWave

M1  = ../fsm
M2  = ../codegen
M3  = ../Tarık

RTL = $(M1)/mastermind_fsm.v $(M1)/mastermind_fsm_eq.v \
      $(M2)/lfsr16.v $(M2)/distinct_check.v $(M2)/code_reg.v \
      $(M2)/guess_reg.v $(M2)/attempt_counter.v \
      $(M3)/match_logic.v $(M3)/feedback_regs.v $(M3)/debounce.v \
      $(M3)/edge_detect.v $(M3)/seg7_driver.v \
      datapath.v mastermind_top.v

IV  = iverilog -g2012 -Wall -Wno-timescale

full: $(RTL) tb_mastermind.v
	$(IV) -o tb_mastermind.vvp $(RTL) tb_mastermind.v
	vvp -n tb_mastermind.vvp

eq: $(RTL) tb_mastermind.v
	$(IV) -P tb_mastermind.USE_EQ=1 -o tb_mastermind_eq.vvp $(RTL) tb_mastermind.v
	vvp -n tb_mastermind_eq.vvp

units:
	$(MAKE) -C $(M1)
	$(MAKE) -C $(M2)
	cd $(M3) && $(IV) -o /tmp/tb_button.vvp debounce.v edge_detect.v tb_button.v && vvp -n /tmp/tb_button.vvp
	cd $(M3) && $(IV) -o /tmp/tb_feedback.vvp feedback_regs.v tb_feedback_regs.v && vvp -n /tmp/tb_feedback.vvp
	cd $(M3) && $(IV) -o /tmp/tb_seg7.vvp seg7_driver.v tb_seg7_driver.v && vvp -n /tmp/tb_seg7.vvp

all: units full eq

synth:
	yosys -q -p "read_verilog $(RTL); synth_xilinx -top mastermind_top -family xc7; stat" | tail -40

wave: full
	gtkwave tb_mastermind.vcd tb_mastermind.gtkw &

clean:
	rm -f *.vvp *.vcd

.PHONY: full eq units all synth wave clean
