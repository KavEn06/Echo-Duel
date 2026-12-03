# Run from the ModelSim folder:  do replay.do
# Easy to read: first replay of C E E F (gap, note, gap, note ...), then replay done
vlib work
vlog ../replay.v ../tests/tb_replay.v
vsim -voptargs="+acc" tb_replay

catch {radix define Note {2'd0 "C", 2'd1 "D", 2'd2 "E", 2'd3 "F", -default unsigned}}
catch {radix define Step {2'd0 "WAIT", 2'd1 "GAP", 2'd2 "PLAY", 2'd3 "DONE", -default unsigned}}

configure wave -signalnamewidth 1
add wave -label "replay on (from FSM)" /tb_replay/replay_enable
add wave -label "notes stored" -radix unsigned /tb_replay/length
add wave -label "replay step"  -radix Step -color Yellow /tb_replay/dut/state
add wave -label "memory slot"  -radix unsigned /tb_replay/read_addr
add wave -label "note"         -radix Note /tb_replay/play_note
add wave -label "sound on"     -color Green /tb_replay/play_on
add wave -label "replay done"  /tb_replay/replay_done
run -all
wave zoom range 120ns 950ns
