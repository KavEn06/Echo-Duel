# Run from Integration/ModelSim:  do simon_final.do
# Simon mode: melody grows each round -> wrong note = GAME OVER -> Enter = new game -> 16 rounds = WIN
# Opens zoomed on rounds 1-3 + GAME OVER. For the WIN, type:  wave zoom full
vlib work
vlog ../EchoDuel_final.v ../../Saajan/note_decoder.v ../../Saajan/tone_gen.v ../../Saajan/feedback_tone.v \
     ../../Saajan/lfsr.v ../../Saajan/simon_ctrl.v \
     ../../Saajan/seq_memory.v ../../Saajan/replay.v ../../Saajan/note_matcher.v ../../Saajan/saajan_final.v \
     ../../Kavin/game_fsm.v ../../Kavin/keyboard_commands.v ../../Kavin/frame_writer.v ../../Kavin/kavin_milestone1.v \
     ../../Kavin/vga_adapter/vga_adapter.v ../../Kavin/vga_adapter/vga_address_translator.v \
     ../../Kavin/vga_adapter/vga_controller.v \
     ../../Kavin/tests/sim/vga_pll.v ../../Kavin/tests/sim/altsyncram.v \
     ../tests/sim/course_stubs.v ../tests/tb_simon_final.v
vsim -voptargs="+acc" tb_simon_final

catch {radix define Phase {3'd0 "IDLE", 3'd1 "RECORD", 3'd2 "REPLAY", 3'd3 "MATCH", 3'd4 "RESULT", -default unsigned}}

configure wave -signalnamewidth 1
add wave -label "test step"     -radix ascii -color Orange /tb_simon_final/step
add wave -label "Simon mode"    /tb_simon_final/dut/simon_mode
add wave -label "phase"         -radix Phase -color Yellow /tb_simon_final/dut/game_state
add wave -label "notes (round)" -radix unsigned /tb_simon_final/dut/length
add wave -label "wrong"         -color Red /tb_simon_final/dut/wrong
add wave -label "GAME OVER"     -color Red /tb_simon_final/dut/game_over
add wave -label "WIN"           -color Yellow /tb_simon_final/dut/win
run -all
wave zoom range 0ns 13000ns
