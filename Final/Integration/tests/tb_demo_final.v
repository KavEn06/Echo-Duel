`timescale 1ns/1ps
// Whole board, one round using Enter: P1 records C D E -> replay -> P2 plays C D F
// Checks the speaker gets a DING after each right note and a BUZZ after the wrong one
module tb_demo_final;
    reg CLOCK_50 = 0;
    reg [2:0] KEY = 3'b111; // buttons not pressed (1 = up)
    wire [6:0] HEX0; // mode display
    wire [9:0] LEDR;
    wire PS2_CLK, PS2_DAT, AUD_BCLK, AUD_ADCLRCK, AUD_DACLRCK, FPGA_I2C_SDAT;
    wire AUD_XCK, AUD_DACDAT, FPGA_I2C_SCLK;
    wire [7:0] VGA_R, VGA_G, VGA_B;
    wire VGA_CLK, VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N;
    reg [8*12-1:0] step = "start"; // what the test is doing, shows as text in ModelSim

    // short times so the whole round fits on one screen
    EchoDuel_final #(.NOTE_TICKS(20), .GAP_TICKS(10), .FB_CLK_HZ(10_000)) dut (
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

    // press and release Enter (5A)
    task enter; begin tap(8'h5A); end endtask

    initial begin
        step = "reset";
        KEY[0] = 0; repeat (3) @(negedge CLOCK_50); KEY[0] = 1;
        repeat (3) @(negedge CLOCK_50);

        check(dut.simon_mode == 0 && HEX0 == 7'b0101011, "normal mode after reset (HEX0 = n)");

        step = "Enter start";
        enter;                              // Enter -> RECORD
        check(dut.game_state == 1, "Enter starts recording");
        enter;                              // Enter with no notes -> stays in RECORD
        check(dut.game_state == 1, "empty recording can't finish");

        step = "P1 records";
        tap(8'h1C); tap(8'h1B); tap(8'h23); // P1: A S D = C D E
        step = "Enter finish";
        enter;                              // Enter -> REPLAY

        step = "replay";
        wait (dut.match_enable);            // replay plays C D E, then MATCH
        repeat (3) @(negedge CLOCK_50);

        // Right note -> ding, and the speaker plays the ding (not the key tone)
        step = "P2 right C";
        tap(8'h33);                         // H = C (right)
        check(dut.fb_active == 1 && dut.fb.is_wrong == 0, "ding after right note");
        check(dut.out_sample == dut.fb_sample, "speaker plays the ding");
        wait (!dut.fb_active); repeat (20) @(negedge CLOCK_50);

        step = "P2 right D";
        tap(8'h3B);                         // J = D (right)
        check(dut.fb_active == 1 && dut.fb.is_wrong == 0, "ding after 2nd right note");
        wait (!dut.fb_active); repeat (20) @(negedge CLOCK_50);

        // Wrong note -> buzz
        step = "P2 wrong F";
        tap(8'h4B);                         // L = F (wrong, should be E)
        check(dut.fb_active == 1 && dut.fb.is_wrong == 1, "buzz after wrong note");
        wait (!dut.fb_active); repeat (20) @(negedge CLOCK_50);

        // Sound done -> speaker back to the normal key tone
        step = "result";
        check(dut.out_sample == dut.sample, "speaker back to key tone");
        check(dut.game_state == 4, "round ends in RESULT");

        // Enter in RESULT -> new round, old melody cleared
        step = "Enter restart";
        enter;
        check(dut.game_state == 1 && dut.length == 0, "Enter restarts with empty memory");

        if (errors == 0) $display("=== ALL demo_final TESTS PASSED ===");
        else             $display("=== %0d demo_final TEST(S) FAILED ===", errors);
        $stop;
    end
endmodule
