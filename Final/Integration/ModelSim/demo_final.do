# Run from Integration/ModelSim:  do demo_final.do
# One round with Enter: P1 records C D E -> replay -> P2 plays C D F -> ding, ding, buzz
vlib work
vlog ../EchoDuel_final.v ../../Saajan/note_decoder.v ../../Saajan/tone_gen.v ../../Saajan/feedback_tone.v ../../Saajan/lfsr.v ../../Saajan/simon_ctrl.v \
     ../../Saajan/seq_memory.v ../../Saajan/replay.v ../../Saajan/note_matcher.v ../../Saajan/saajan_final.v \
     ../../Kavin/game_fsm.v ../../Kavin/keyboard_commands.v ../../Kavin/frame_writer.v ../../Kavin/kavin_milestone1.v \
     ../../Kavin/vga_adapter/vga_adapter.v ../../Kavin/vga_adapter/vga_address_translator.v \
     ../../Kavin/vga_adapter/vga_controller.v \
     ../../Kavin/tests/sim/vga_pll.v ../../Kavin/tests/sim/altsyncram.v \
     ../tests/sim/course_stubs.v ../tests/tb_demo_final.v
vsim -voptargs="+acc" tb_demo_final

catch {radix define Phase {3'd0 "IDLE", 3'd1 "RECORD", 3'd2 "REPLAY", 3'd3 "MATCH", 3'd4 "RESULT", -default unsigned}}
catch {radix define Note {2'd0 "C", 2'd1 "D", 2'd2 "E", 2'd3 "F", -default unsigned}}

configure wave -signalnamewidth 1
add wave -label "test step" -radix ascii -color Orange /tb_demo_final/step
add wave -label "phase"     -radix Phase -color Yellow /tb_demo_final/dut/game_state
add wave -label "key note"  -radix Note  /tb_demo_final/dut/show_note
add wave -label "correct"   -color Green /tb_demo_final/dut/correct
add wave -label "wrong"     -color Red   /tb_demo_final/dut/wrong
add wave -label "feedback on"   -color Green  /tb_demo_final/dut/fb_active
add wave -label "buzz=1 ding=0" -color Yellow /tb_demo_final/dut/fb/is_wrong
add wave -label "speaker" -radix decimal -format analog-step -height 60 -min -10000000 -max 10000000 /tb_demo_final/dut/out_sample
run -all
wave zoom full
