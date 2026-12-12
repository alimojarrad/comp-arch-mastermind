# ============================================================================
# program_basys3.tcl  -  Load mastermind.bit into a Basys 3 over USB
#   vivado -mode batch -source program_basys3.tcl
# ============================================================================
set here [file dirname [file normalize [info script]]]
open_hw_manager
connect_hw_server
open_hw_target
set dev [lindex [get_hw_devices xc7a35t*] 0]
current_hw_device $dev
set_property PROGRAM.FILE $here/vivado_build/mastermind.bit $dev
program_hw_devices $dev
puts "Basys 3 programmed."
close_hw_manager
