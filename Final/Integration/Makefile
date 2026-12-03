IVERILOG ?= iverilog
VVP ?= vvp
BUILD := .build
SAAJAN := ../Saajan/note_decoder.v ../Saajan/tone_gen.v
KAVIN := ../Kavin/game_fsm.v ../Kavin/frame_writer.v ../Kavin/kavin_milestone1.v
VGA := ../Kavin/vga_adapter/vga_adapter.v ../Kavin/vga_adapter/vga_address_translator.v \
       ../Kavin/vga_adapter/vga_controller.v
# Icarus-only models. Quartus uses the real course files instead.
SIM := ../Kavin/tests/sim/vga_pll.v ../Kavin/tests/sim/altsyncram.v tests/sim/course_stubs.v
RTL := echo_duel_m1.v $(SAAJAN) $(KAVIN) $(VGA) $(SIM)
FLAGS := -g2001 -Wall -Wno-timescale

.PHONY: all test clean
all: test

test: | $(BUILD)
	$(IVERILOG) $(FLAGS) -s tb_echo_duel_m1 -o $(BUILD)/tb_echo_duel_m1 $(RTL) tests/tb_echo_duel_m1.v
	$(VVP) -n $(BUILD)/tb_echo_duel_m1 | tee $(BUILD)/tb_echo_duel_m1.log
	! grep -q FAIL $(BUILD)/tb_echo_duel_m1.log

$(BUILD):
	mkdir -p $@

	$(IVERILOG) $(FLAGS) -s tb_ps2_path -o $(BUILD)/tb_ps2_path course_ps2/*.v $(SAAJAN) tests/tb_ps2_path.v
	$(VVP) -n $(BUILD)/tb_ps2_path | tee $(BUILD)/tb_ps2_path.log
	! grep -q FAIL $(BUILD)/tb_ps2_path.log

clean:
	rm -rf $(BUILD)
