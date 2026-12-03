# Run from Integration/ModelSim:  do echo_duel_m2.do
# Whole board, 2 full rounds. Uses the same stand-ins as echo_duel_m1.do (no Intel libraries needed).
vlib work
vlog ../echo_duel_m2.v ../../Saajan/note_decoder.v ../../Saajan/tone_gen.v \
     ../../Saajan/seq_memory.v ../../Saajan/replay.v ../../Saajan/note_matcher.v ../../Saajan/saajan_milestone2.v \
     ../../Kavin/game_fsm.v ../../Kavin/frame_writer.v ../../Kavin/kavin_milestone1.v \
     ../../Kavin/vga_adapter/vga_adapter.v ../../Kavin/vga_adapter/vga_address_translator.v \
     ../../Kavin/vga_adapter/vga_controller.v \
     ../../Kavin/tests/sim/vga_pll.v ../../Kavin/tests/sim/altsyncram.v \
     ../tests/sim/course_stubs.v ../tests/tb_echo_duel_m2.v
vsim -voptargs="+acc" tb_echo_duel_m2
configure wave -signalnamewidth 1
add wave -radix binary   /tb_echo_duel_m2/KEY
add wave -radix hex      /tb_echo_duel_m2/dut/ps2_byte
add wave                 /tb_echo_duel_m2/dut/note_press
add wave -radix unsigned /tb_echo_duel_m2/state
add wave                 /tb_echo_duel_m2/dut/record_enable /tb_echo_duel_m2/dut/replay_enable /tb_echo_duel_m2/dut/match_enable
add wave -radix unsigned /tb_echo_duel_m2/dut/length /tb_echo_duel_m2/dut/entered
add wave -radix unsigned /tb_echo_duel_m2/dut/show_note
add wave                 /tb_echo_duel_m2/dut/show_on /tb_echo_duel_m2/dut/replay_done
add wave                 /tb_echo_duel_m2/dut/correct /tb_echo_duel_m2/dut/wrong /tb_echo_duel_m2/dut/match_done
add wave -radix decimal -format analog-step -height 80 -min -10000000 -max 10000000 /tb_echo_duel_m2/dut/sample
run -all
wave zoom full
