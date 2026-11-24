# Run from the ModelSim folder:  do seq_memory.do
vlib work
vlog ../seq_memory.v ../tests/tb_seq_memory.v
vsim -voptargs="+acc" tb_seq_memory
add wave /tb_seq_memory/clk /tb_seq_memory/reset /tb_seq_memory/clear /tb_seq_memory/write_en
add wave -radix unsigned /tb_seq_memory/note_in /tb_seq_memory/length
add wave /tb_seq_memory/full /tb_seq_memory/nonempty
add wave -radix unsigned /tb_seq_memory/addr /tb_seq_memory/note_out
add wave -radix unsigned /tb_seq_memory/dut/memory
run -all
wave zoom full
