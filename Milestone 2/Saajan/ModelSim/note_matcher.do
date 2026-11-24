# Run from the ModelSim folder:  do note_matcher.do
vlib work
vlog ../note_matcher.v ../tests/tb_note_matcher.v
vsim -voptargs="+acc" tb_note_matcher
add wave /tb_note_matcher/clk /tb_note_matcher/match_enable /tb_note_matcher/note_press /tb_note_matcher/player
add wave -radix unsigned /tb_note_matcher/note_id /tb_note_matcher/read_addr /tb_note_matcher/expected /tb_note_matcher/entered /tb_note_matcher/length
add wave /tb_note_matcher/correct /tb_note_matcher/wrong /tb_note_matcher/match_done
run -all
wave zoom full
