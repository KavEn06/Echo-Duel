# Run from the ModelSim folder:  do feedback_tone.do
# Read top line "test step" to see what is happening: idle -> DING -> idle -> BUZZ -> idle -> buzz+reset
vlib work
vlog ../feedback_tone.v ../tests/tb_feedback_tone.v
vsim -voptargs="+acc" tb_feedback_tone
configure wave -signalnamewidth 1

add wave -label "test step" -radix ascii -color Orange /tb_feedback_tone/step
add wave -label "correct pulse" /tb_feedback_tone/correct
add wave -label "wrong pulse"   /tb_feedback_tone/wrong
add wave -label "sound on"      -color Green  /tb_feedback_tone/active
add wave -label "buzz=1 ding=0" -color Yellow /tb_feedback_tone/dut/is_wrong
add wave -label "sound" -radix decimal -format analog-step -height 60 -min -10000000 -max 10000000 /tb_feedback_tone/sample

run -all
wave zoom full
