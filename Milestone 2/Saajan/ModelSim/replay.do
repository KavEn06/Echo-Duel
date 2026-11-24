# Run from the ModelSim folder:  do replay.do
vlib work
vlog ../replay.v ../tests/tb_replay.v
vsim -voptargs="+acc" tb_replay
add wave /tb_replay/clk /tb_replay/replay_enable
add wave -radix unsigned /tb_replay/length /tb_replay/dut/state /tb_replay/dut/count /tb_replay/read_addr
add wave -radix unsigned /tb_replay/play_note
add wave /tb_replay/play_on /tb_replay/replay_done
run -all
wave zoom full
