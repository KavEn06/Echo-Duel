`timescale 1ns/1ps
// Simulation support only. Drives the real game top, supplying the outputs
// that Saajan's modules will eventually produce. Never add this to Quartus.
module tb_kavin_m2;
    reg CLOCK_50 = 0;
    reg [0:0] KEY = 0;
    wire PS2_CLK, PS2_DAT, AUD_BCLK, AUD_ADCLRCK, AUD_DACLRCK, FPGA_I2C_SDAT;
    wire AUD_XCK, AUD_DACDAT, FPGA_I2C_SCLK;
    wire [9:0] LEDR;
    wire [7:0] VGA_R, VGA_G, VGA_B;
    wire VGA_CLK, VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N;
    reg melody_nonempty = 0, replay_finished = 0, match_finished = 0;
    reg result_valid = 0, correct = 0;
    reg [15:0] melody_length = 0;
    integer checks = 0, enter_pulses = 0, clear_pulses = 0;
    reg previous_enter = 0, previous_clear = 0;
    localparam BG = 9'b000_000_001, WHITE = 9'b111_111_111,
               GREEN = 9'b001_110_011;

    echo_duel_m1 dut (
        .CLOCK_50(CLOCK_50), .KEY(KEY), .PS2_CLK(PS2_CLK), .PS2_DAT(PS2_DAT),
        .AUD_ADCDAT(1'b0), .AUD_BCLK(AUD_BCLK), .AUD_ADCLRCK(AUD_ADCLRCK),
        .AUD_DACLRCK(AUD_DACLRCK), .AUD_XCK(AUD_XCK), .AUD_DACDAT(AUD_DACDAT),
        .FPGA_I2C_SCLK(FPGA_I2C_SCLK), .FPGA_I2C_SDAT(FPGA_I2C_SDAT),
        .LEDR(LEDR), .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B),
        .VGA_CLK(VGA_CLK), .VGA_HS(VGA_HS), .VGA_VS(VGA_VS),
        .VGA_BLANK_N(VGA_BLANK_N), .VGA_SYNC_N(VGA_SYNC_N)
    );
    always #10 CLOCK_50 = ~CLOCK_50;

    task check;
        input condition;
        input [8*110-1:0] message;
        begin
            if (condition !== 1'b1) $fatal(1, "FAIL: %0s", message);
            checks = checks + 1;
            $display("PASS: %0s", message);
        end
    endtask

    task settle; begin repeat (3) @(negedge CLOCK_50); end endtask
    task release_enter;
        begin dut.ps2.send(8'hF0); dut.ps2.send(8'h5A); settle; end
    endtask
    task enter;
        begin dut.ps2.send(8'h5A); settle; release_enter; end
    endtask
    task reset_game;
        begin
            KEY = 0; melody_nonempty = 0; melody_length = 0;
            replay_finished = 0; match_finished = 0; result_valid = 0; correct = 0;
            settle; KEY = 1; settle;
            check(dut.game_state === 0 && dut.progress === 0 && dut.score === 0,
                  "reset returns to IDLE and clears score/progress");
        end
    endtask
    task compare_note;
        input is_correct;
        begin
            @(negedge CLOCK_50); correct = is_correct; result_valid = 1;
            @(negedge CLOCK_50); result_valid = 0; correct = 0;
            settle;
        end
    endtask
    task finish_replay;
        begin
            @(negedge CLOCK_50); replay_finished = 1;
            @(negedge CLOCK_50); replay_finished = 0; settle;
        end
    endtask

    // Wait for an entire fresh pixel-writing sweep to reach the RAM model.
    task complete_frame;
        begin
            @(negedge CLOCK_50);
            while (dut.kavin.write !== 0) @(negedge CLOCK_50);
            @(negedge CLOCK_50);
            while (dut.kavin.write !== 0) @(negedge CLOCK_50);
        end
    endtask
    task save_frame;
        input [8*120-1:0] filename;
        integer fd, address;
        begin
            fd = $fopen(filename, "w");
            if (!fd) $fatal(1, "Cannot save frame %0s", filename);
            // These loops are testbench file output, not student game RTL.
            for (address = 0; address < 19200; address = address + 1)
                $fdisplay(fd, "%03h", dut.kavin.VGA.VideoMemory.mem[address]);
            $fclose(fd);
        end
    endtask
    task check_pixel;
        input integer x, y;
        input [8:0] expected;
        begin
            if (dut.kavin.VGA.VideoMemory.mem[160*y+x] !== expected)
                $fatal(1, "FAIL pixel (%0d,%0d): expected %03h, got %03h", x,y,
                    expected,dut.kavin.VGA.VideoMemory.mem[160*y+x]);
        end
    endtask
    task check_glyph;
        input integer left, top;
        input [14:0] pattern;
        input [8:0] background;
        integer row, col;
        begin
            for (row = 0; row < 5; row = row + 1)
                for (col = 0; col < 3; col = col + 1)
                    if (pattern[14-3*row-col]) check_pixel(left+col,top+row,WHITE);
                    else check_pixel(left+col,top+row,background);
        end
    endtask

    // Check pulse length continuously, not only at the scripted checkpoints.
    always @(posedge CLOCK_50) begin
        if (dut.reset) begin previous_enter = 0; previous_clear = 0; end
        else begin
            if (dut.enter_press) begin
                if (previous_enter) $fatal(1, "Enter pulse lasted more than one clock");
                enter_pulses = enter_pulses + 1;
            end
            if (dut.clear_round) begin
                if (previous_clear) $fatal(1, "Clear pulse lasted more than one clock");
                clear_pulses = clear_pulses + 1;
            end
            previous_enter = dut.enter_press;
            previous_clear = dut.clear_round;
        end
    end

    integer before_enter, before_clear;
    initial begin
        force dut.sequence_nonempty = melody_nonempty;
        force dut.sequence_length = melody_length;
        force dut.replay_done = replay_finished;
        force dut.match_done = match_finished;
        force dut.comparison_valid = result_valid;
        force dut.note_correct = correct;
        $dumpfile(".build/kavin_m2.vcd");
        $dumpvars(0, dut.kavin.controller, dut.status, dut.commands);
        $dumpvars(0, dut.clear_round, dut.was_recording, dut.sequence_length);

        reset_game;
        complete_frame; save_frame(".build/m2_idle.hex");
        check(dut.kavin.painter.filled_width === 0, "zero melody length gives an empty bar");
        check_pixel(8,24,WHITE); check_pixel(151,31,WHITE);
        check_glyph(68,9,15'b111_101_101_101_111,9'b010_011_110);
        check_pixel(68,54,BG);
        check(1'b1, "IDLE screen: empty progress, centred zero, no restart prompt");

        dut.ps2.send(8'h1C); dut.ps2.send(8'hF0); dut.ps2.send(8'h1C); settle;
        check(dut.game_state === 0 && enter_pulses === 0, "musical keys do not start the game");
        dut.ps2.send(8'h5A); settle;
        check(dut.game_state === 1 && clear_pulses === 1, "Enter starts RECORD and clears once");
        before_enter = enter_pulses;
        dut.ps2.send(8'h5A); dut.ps2.send(8'h5A); settle;
        check(enter_pulses === before_enter && dut.game_state === 1,
              "holding Enter/autorepeat creates no extra commands");
        release_enter;
        check(enter_pulses === before_enter, "releasing Enter creates no command");
        enter;
        check(dut.game_state === 1, "cannot replay an empty recording");
        complete_frame; save_frame(".build/m2_record.hex");

        melody_nonempty = 1; melody_length = 4;
        enter;
        check(dut.game_state === 2 && dut.replay_enable === 1, "nonempty recording advances to REPLAY");
        compare_note(1'b1);
        check(dut.score === 0 && dut.progress === 0, "comparison events outside MATCH are ignored");
        enter;
        check(dut.game_state === 2, "Enter cannot skip REPLAY");
        finish_replay;
        check(dut.game_state === 3 && dut.match_enable === 1, "replay_done advances to MATCH");
        enter;
        check(dut.game_state === 3, "Enter cannot skip MATCH");
        compare_note(1'b1);
        check(dut.score === 100 && dut.progress === 1, "correct comparison adds 100 and advances progress");
        repeat (10) @(negedge CLOCK_50);
        check(dut.score === 100 && dut.progress === 1, "no comparison means score/progress hold");
        compare_note(1'b0);
        check(dut.score === 100 && dut.progress === 2, "wrong comparison advances progress without points");
        complete_frame; save_frame(".build/m2_match_half.hex");
        check(dut.kavin.painter.filled_width === 72, "2 of 4 notes fills exactly half of the 144-pixel bar");
        check_pixel(79,24,GREEN); check_pixel(80,24,WHITE);
        check_glyph(78,9,15'b010_010_010_010_010,GREEN);
        check(1'b1, "MATCH pixels show the half bar and centred score 00100");

        // Change the round data in the middle of a screen-writing sweep.
        repeat (100) @(negedge CLOCK_50);
        compare_note(1'b1);
        check(dut.progress === 3 && dut.kavin.painter.saved_progress === 2,
              "mid-frame progress update waits for the next scene snapshot");
        complete_frame;
        check(dut.kavin.painter.saved_progress === 3 && dut.kavin.painter.filled_width === 108,
              "next frame picks up the new progress value");

        // The comparator can mark the last note and completion on the same edge.
        @(negedge CLOCK_50); correct = 1; result_valid = 1; match_finished = 1;
        @(negedge CLOCK_50); correct = 0; result_valid = 0; match_finished = 0; settle;
        check(dut.game_state === 4 && dut.score === 300 && dut.progress === 4,
              "last correct comparison is scored even when match_done arrives on the same edge");
        compare_note(1'b1);
        check(dut.score === 300 && dut.progress === 4, "comparison events in RESULT do not change final score");
        complete_frame; save_frame(".build/m2_result.hex");
        check(dut.kavin.painter.filled_width === 144, "completed melody fills the bar");
        check_glyph(78,9,15'b111_001_111_001_111,9'b100_011_110);
        check_glyph(68,54,15'b111_100_111_100_111,BG);
        check_glyph(73,54,15'b101_111_111_111_101,BG);
        check_glyph(78,54,15'b111_010_010_010_010,BG);
        check_glyph(83,54,15'b111_100_111_100_111,BG);
        check_glyph(88,54,15'b110_101_110_101_101,BG);
        check(1'b1, "RESULT pixels contain the centred final score and complete ENTER prompt");

        before_clear = clear_pulses; enter;
        check(dut.game_state === 1 && dut.progress === 0 && dut.score === 0 &&
              clear_pulses === before_clear+1, "Enter restarts and clears the previous round exactly once");
        complete_frame; save_frame(".build/m2_restart.hex");
        check_pixel(68,54,BG);
        check(1'b1, "restart removes the RESULT prompt");

        // Reset can interrupt every active phase.
        reset_game; enter; melody_nonempty = 1; melody_length = 1; enter;
        reset_game; enter; melody_nonempty = 1; melody_length = 1; enter; finish_replay;
        compare_note(1'b1); reset_game;

        // Exercise display arithmetic boundaries without changing score RTL.
        force dut.progress = 16'd5;
        force dut.score = 32'd12345;
        melody_length = 3;
        complete_frame;
        check(dut.kavin.painter.filled_width === 144, "progress beyond length is capped at full width");
        check(dut.kavin.painter.ten_thousands === 1 && dut.kavin.painter.thousands === 2 &&
              dut.kavin.painter.hundreds === 3 && dut.kavin.painter.tens === 4 &&
              dut.kavin.painter.ones === 5, "all five decimal digit positions decode 12345");
        melody_length = 0;
        force dut.score = 32'd100000;
        complete_frame; save_frame(".build/m2_display_limits.hex");
        check(dut.kavin.painter.filled_width === 0, "zero length remains empty even with nonzero progress");
        check(dut.kavin.painter.display_score === 99999 && dut.kavin.painter.ones === 9,
              "display caps scores above 99999");
        release dut.score; release dut.progress;
        $display("PASS: ALL %0d KAVIN MILESTONE 2 CHECKS", checks);
        $finish;
    end
    initial begin #30000000; $fatal(1, "FAIL: simulation timeout"); end
endmodule
