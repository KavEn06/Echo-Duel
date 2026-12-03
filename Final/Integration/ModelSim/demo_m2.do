# EASY-TO-READ DEMO: one round. Run from Integration/ModelSim:  do demo_m2.do
# P1 records C D E -> replay -> P2 plays C D F -> 2 right, 1 wrong -> RESULT
vlib work
vlog ../echo_duel_m2.v ../../Saajan/note_decoder.v ../../Saajan/tone_gen.v \
     ../../Saajan/seq_memory.v ../../Saajan/replay.v ../../Saajan/note_matcher.v ../../Saajan/saajan_milestone2.v \
     ../../Kavin/game_fsm.v ../../Kavin/frame_writer.v ../../Kavin/kavin_milestone1.v \
     ../../Kavin/vga_adapter/vga_adapter.v ../../Kavin/vga_adapter/vga_address_translator.v \
     ../../Kavin/vga_adapter/vga_controller.v \
     ../../Kavin/tests/sim/vga_pll.v ../../Kavin/tests/sim/altsyncram.v \
     ../tests/sim/course_stubs.v ../tests/tb_demo_m2.v
vsim -voptargs="+acc" tb_demo_m2

# show names instead of numbers
catch {radix define Phase {3'd0 "IDLE", 3'd1 "RECORD", 3'd2 "REPLAY", 3'd3 "MATCH", 3'd4 "RESULT", -default unsigned}}
catch {radix define Note {2'd0 "C", 2'd1 "D", 2'd2 "E", 2'd3 "F", -default unsigned}}
catch {radix define Step {2'd0 "WAIT", 2'd1 "GAP", 2'd2 "PLAY", 2'd3 "DONE", -default unsigned}}

configure wave -signalnamewidth 1
add wave -divider "BUTTONS"
add wave -label "start (KEY1)"  /tb_demo_m2/dut/start
add wave -label "finish (KEY2)" /tb_demo_m2/dut/finish_button
add wave -divider "GAME PHASE"
add wave -label "phase" -radix Phase -color Yellow /tb_demo_m2/dut/game_state
add wave -divider "KEYBOARD"
add wave -label "key note"      -radix Note /tb_demo_m2/dut/note_id
add wave -label "player (0=P1)" /tb_demo_m2/dut/player
add wave -label "new press"     /tb_demo_m2/dut/note_press
add wave -divider "RECORD (P1)"
add wave -label "notes stored"  -radix unsigned /tb_demo_m2/dut/length
add wave -divider "REPLAY"
add wave -label "replay step"   -radix Step /tb_demo_m2/dut/saajan/player_back/state
add wave -label "replay done"   /tb_demo_m2/dut/replay_done
add wave -divider "MATCH (P2)"
add wave -label "notes played"  -radix unsigned /tb_demo_m2/dut/entered
add wave -label "correct" -color Green /tb_demo_m2/dut/correct
add wave -label "wrong"   -color Red   /tb_demo_m2/dut/wrong
add wave -label "match done"    /tb_demo_m2/dut/match_done
add wave -divider "SPEAKER"
add wave -label "note sounding" -radix Note /tb_demo_m2/dut/show_note
add wave -label "sound on"      /tb_demo_m2/dut/show_on
run -all
wave zoom full
