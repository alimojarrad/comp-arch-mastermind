# ============================================================================
# build_vivado.tcl  -  Synthesis, implementation and bitstream for Basys 3
# (Member 4 - Muhammet Necati)
#
#   vivado -mode batch -source build_vivado.tcl
#
# Output in integration/vivado_build/: mastermind.bit, utilization.rpt,
# timing.rpt. Then program the board with program_basys3.tcl or with
# Hardware Manager -> Open Target -> Program Device.
# ============================================================================
set here [file dirname [file normalize [info script]]]
set root [file dirname $here]
set out  $here/vivado_build
file mkdir $out

# Member 3's folder name has a Turkish letter; glob avoids typing it.
set m3 [lindex [glob -directory $root -type d Tar*k] 0]

read_verilog [list \
    $root/fsm/mastermind_fsm.v      $root/fsm/mastermind_fsm_eq.v \
    $root/codegen/lfsr16.v          $root/codegen/distinct_check.v \
    $root/codegen/code_reg.v        $root/codegen/guess_reg.v \
    $root/codegen/attempt_counter.v \
    $m3/match_logic.v $m3/feedback_regs.v $m3/debounce.v \
    $m3/edge_detect.v $m3/seg7_driver.v \
    $here/datapath.v  $here/mastermind_top.v ]
read_xdc $here/basys3.xdc

# Basys 3 = Artix-7 XC7A35T, package CPG236, speed grade -1
synth_design -top mastermind_top -part xc7a35tcpg236-1
opt_design
place_design
route_design

report_utilization    -file $out/utilization.rpt
report_timing_summary -file $out/timing.rpt
write_bitstream -force $out/mastermind.bit
puts "Bitstream written to $out/mastermind.bit"
