# Run from the ModelSim folder:  do lfsr.do
# Zoomed to the start: watch "LFSR bits" shift left and "note" jump around randomly
vlib work
vlog ../lfsr.v ../tests/tb_lfsr.v
vsim -voptargs="+acc" tb_lfsr
catch {radix define Note {2'd0 "C", 2'd1 "D", 2'd2 "E", 2'd3 "F", -default unsigned}}
configure wave -signalnamewidth 1

add wave -label "test step" -radix ascii -color Orange /tb_lfsr/step
add wave -label "reset"     /tb_lfsr/reset
add wave -label "new bit"   -color Yellow /tb_lfsr/dut/new_bit
add wave -label "LFSR bits" -radix binary /tb_lfsr/value
add wave -label "note"      -radix Note -color Green /tb_lfsr/note

run -all
wave zoom range 0ns 900ns
