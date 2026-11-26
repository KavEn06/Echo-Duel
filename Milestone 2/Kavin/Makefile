IVERILOG ?= /opt/homebrew/bin/iverilog
VVP ?= /opt/homebrew/bin/vvp
BUILD := .build
FLAGS := -g2001 -Wall -Wno-timescale

.PHONY: all compile test
all: test

$(BUILD):
	mkdir -p $(BUILD)

compile: | $(BUILD)
	$(IVERILOG) $(FLAGS) -s game_control -o $(BUILD)/game_control rtl/game_control.v

test: | $(BUILD)
	$(IVERILOG) $(FLAGS) -s tb_game_control -o $(BUILD)/tb_game_control rtl/game_control.v tests/tb_game_control.v
	$(VVP) -n $(BUILD)/tb_game_control
