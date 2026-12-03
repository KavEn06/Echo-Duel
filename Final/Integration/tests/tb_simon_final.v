`timescale 1ns/1ps
// Whole board, Simon mode (KEY[1]): melody grows 1 note per round,
// wrong note -> GAME OVER right away, Enter -> new game, 16 rounds -> WIN
module tb_simon_final;
    reg CLOCK_50 = 0;
    reg [2:0] KEY = 3'b111; // buttons not pressed (1 = up)
    wire [6:0] HEX0; // mode display
    wire [9:0] LEDR;
    wire PS2_CLK, PS2_DAT, AUD_BCLK, AUD_ADCLRCK, AUD_DACLRCK, FPGA_I2C_SDAT;
    wire AUD_XCK, AUD_DACDAT, FPGA_I2C_SCLK;
    wire [7:0] VGA_R, VGA_G, VGA_B;
    wire VGA_CLK, VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N;
    reg [8*12-1:0] step = "start"; // what the test is doing, shows as text in ModelSim

    // short times so many rounds fit
    EchoDuel_final #(.NOTE_TICKS(20), .GAP_TICKS(10), .FB_CLK_HZ(10_000), .SIMON_PAUSE(50)) dut (
        .CLOCK_50(CLOCK_50), .KEY(KEY), .HEX0(HEX0), .PS2_CLK(PS2_CLK), .PS2_DAT(PS2_DAT),
        .AUD_ADCDAT(1'b0), .AUD_BCLK(AUD_BCLK), .AUD_ADCLRCK(AUD_ADCLRCK), .AUD_DACLRCK(AUD_DACLRCK),
        .AUD_XCK(AUD_XCK), .AUD_DACDAT(AUD_DACDAT), .FPGA_I2C_SCLK(FPGA_I2C_SCLK),
        .FPGA_I2C_SDAT(FPGA_I2C_SDAT), .LEDR(LEDR), .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B),
        .VGA_CLK(VGA_CLK), .VGA_HS(VGA_HS), .VGA_VS(VGA_VS), .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_SYNC_N(VGA_SYNC_N));

    always #10 CLOCK_50 = ~CLOCK_50; // 50 MHz clock

    integer errors = 0;
    task check(input ok, input [8*40-1:0] msg); begin
        if (ok) $display("PASS: %0s", msg);
        else begin $display("FAIL: %0s", msg); errors = errors + 1; end
    end endtask

    // tap a key: press, then release (F0 + byte)
    task tap(input [7:0] b); begin
        dut.ps2.send(b); repeat (4) @(negedge CLOCK_50);
        dut.ps2.send(8'hF0); dut.ps2.send(b); repeat (4) @(negedge CLOCK_50);
    end endtask

    // Player key (H J K L) for a note (C D E F)
    function [7:0] key_for(input [1:0] n);
        key_for = (n == 0) ? 8'h33 : (n == 1) ? 8'h3B : (n == 2) ? 8'h42 : 8'h4B;
    endfunction

    // Wait for MATCH, then play every stored note correctly
    integer i;
    task play_all_right; begin
        wait (dut.match_enable); repeat (3) @(negedge CLOCK_50);
        for (i = 0; i < dut.length; i = i + 1)
            tap(key_for(dut.saajan.memory.memory[i]));
    end endtask

    integer r;
    initial begin
        step = "reset";
        KEY[0] = 0; repeat (3) @(negedge CLOCK_50); KEY[0] = 1;
        repeat (3) @(negedge CLOCK_50);

        // 1. Enter starts Simon: 1 random note, replayed, then MATCH
        // 0. KEY[1] -> Simon mode, HEX0 shows S
        step = "KEY1 Simon";
        check(HEX0 == 7'b0101011, "starts in normal mode (HEX0 = n)");
        @(negedge CLOCK_50) KEY[1] = 0; repeat (3) @(negedge CLOCK_50); KEY[1] = 1;
        repeat (3) @(negedge CLOCK_50);
        check(dut.simon_mode == 1 && HEX0 == 7'b0010010, "KEY1 -> Simon mode (HEX0 = S)");

        step = "Enter start";
        tap(8'h5A);
        wait (dut.match_enable);
        check(dut.length == 1, "round 1: Simon added 1 note");

        // KEY[2] in the middle of a round -> ignored
        @(negedge CLOCK_50) KEY[2] = 0; repeat (3) @(negedge CLOCK_50); KEY[2] = 1;
        check(dut.simon_mode == 1, "KEY2 mid-round ignored (stays Simon)");

        // 2. Play round 1 right -> round 2 has 2 notes
        step = "round 1";
        play_all_right;
        wait (dut.match_enable);
        check(dut.length == 2, "round 2: melody grew to 2 notes");

        // 3. Play round 2 right -> round 3 has 3 notes
        step = "round 2";
        play_all_right;
        wait (dut.match_enable);
        check(dut.length == 3, "round 3: melody grew to 3 notes");

        // 4. Round 3: first note wrong -> game over right away
        step = "round 3 wrong";
        repeat (3) @(negedge CLOCK_50);
        tap(key_for(dut.saajan.memory.memory[0] + 2'd1)); // a wrong note
        repeat (10) @(negedge CLOCK_50);
        check(dut.game_state == 4, "wrong note -> RESULT right away");
        check(dut.game_over == 1 && LEDR[9] == 1, "GAME OVER (LEDR9 on)");
        check(dut.fb_active == 1 && dut.fb.is_wrong == 1, "buzz plays");
        repeat (200) @(negedge CLOCK_50);
        check(dut.game_state == 4, "stays in GAME OVER (no next round)");

        // 5. Enter -> new game from 1 note
        step = "new game";
        tap(8'h5A);
        wait (dut.match_enable);
        check(dut.length == 1 && dut.game_over == 0, "Enter -> new game, 1 note");

        // 6. Play all 16 rounds right -> WIN
        step = "to 16 (win)";
        for (r = 1; r <= 16; r = r + 1) play_all_right;
        repeat (200) @(negedge CLOCK_50);
        check(dut.win == 1 && dut.length == 16, "16 rounds right -> WIN");

        // 7. KEY[2] in RESULT -> back to normal mode, HEX0 shows n
        step = "KEY2 normal";
        @(negedge CLOCK_50) KEY[2] = 0; repeat (3) @(negedge CLOCK_50); KEY[2] = 1;
        repeat (3) @(negedge CLOCK_50);
        check(dut.simon_mode == 0 && HEX0 == 7'b0101011, "KEY2 -> normal mode (HEX0 = n)");

        step = "done";
        if (errors == 0) $display("=== ALL simon_final TESTS PASSED ===");
        else             $display("=== %0d simon_final TEST(S) FAILED ===", errors);
        $stop;
    end

    initial begin #20_000_000; $display("FAIL: timeout"); $stop; end // safety stop
endmodule
