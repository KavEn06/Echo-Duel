# Run from the ModelSim folder:  do note_press.do
vlib work
vlog ../note_decoder.v ../tests/tb_note_press.v
vsim -voptargs="+acc" tb_note_press
add wave -radix hex /tb_note_press/ps2_byte
add wave /tb_note_press/ps2_byte_en
add wave -radix unsigned /tb_note_press/note_id
add wave /tb_note_press/player /tb_note_press/note_on /tb_note_press/note_press
run -all
wave zoom full
