IVERILOG ?= iverilog
VVP ?= vvp
BUILD := .build
RTL := note_decoder.v tone_gen.v feedback_tone.v lfsr.v simon_ctrl.v seq_memory.v replay.v note_matcher.v saajan_milestone2.v saajan_final.v
TESTS := note_decoder tone_gen feedback_tone lfsr simon_ctrl note_press seq_memory replay note_matcher
FLAGS := -g2001 -Wall -Wno-timescale

.PHONY: all test clean
all: test

test: $(TESTS:%=$(BUILD)/tb_%.ok)

$(BUILD):
	mkdir -p $@

$(BUILD)/tb_%.ok: tests/tb_%.v $(RTL) | $(BUILD)
	$(IVERILOG) $(FLAGS) -s tb_$* -o $(BUILD)/tb_$* $(RTL) $<
	$(VVP) -n $(BUILD)/tb_$* | tee $(BUILD)/tb_$*.log
	! grep -q FAIL $(BUILD)/tb_$*.log
	touch $@

clean:
	rm -rf $(BUILD)
