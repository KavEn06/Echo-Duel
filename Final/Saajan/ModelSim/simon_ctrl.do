# Run from the ModelSim folder:  do simon_ctrl.do
# The testbench pretends to be the game FSM. Read "test step" at the top.
# round1: write + finish, pause, next | round2: wrong -> GAME OVER | 16 notes -> WIN | normal mode -> off
vlib work
vlog ../simon_ctrl.v ../tests/tb_simon_ctrl.v
vsim -voptargs="+acc" tb_simon_ctrl
configure wave -signalnamewidth 1

add wave -label "test step"     -radix ascii -color Orange /tb_simon_ctrl/step
add wave -label "Simon mode"    /tb_simon_ctrl/simon_mode
add wave -label "in RECORD"     /tb_simon_ctrl/record_enable
add wave -label "in RESULT"     /tb_simon_ctrl/result_enable
add wave -label "notes (round)" -radix unsigned /tb_simon_ctrl/length
add wave -label "write note"    -color Cyan   /tb_simon_ctrl/simon_write
add wave -label "finish"        -color Cyan   /tb_simon_ctrl/simon_finish
add wave -label "next round"    -color Green  /tb_simon_ctrl/simon_next
add wave -label "wrong pulse"   -color Red    /tb_simon_ctrl/wrong
add wave -label "GAME OVER"     -color Red    /tb_simon_ctrl/game_over
add wave -label "WIN"           -color Yellow /tb_simon_ctrl/win

run -all
wave zoom full
