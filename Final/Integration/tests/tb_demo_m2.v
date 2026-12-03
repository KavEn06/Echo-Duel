`timescale 1ns/1ps
// DEMO testbench (easy to read): one short round on the whole board
// Player 1 records C D E -> replay -> Player 2 plays C D F -> 2 right, 1 wrong -> RESULT
module tb_demo_m2;
    reg CLOCK_50 = 0;
    reg [2:0] KEY = 3'b111; // buttons not pressed (1 = up)
    wire [9:0] LEDR;
    wire PS2_CLK, PS2_DAT, AUD_BCLK, AUD_ADCLRCK, AUD_DACLRCK, FPGA_I2C_SDAT;
    wire AUD_XCK, AUD_DACDAT, FPGA_I2C_SCLK;
    wire [7:0] VGA_R, VGA_G, VGA_B;
    wire VGA_CLK, VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N;

    // short replay times so the whole round fits on one screen
    echo_duel_m2 #(.NOTE_TICKS(20), .GAP_TICKS(10)) dut (
        .CLOCK_50(CLOCK_50), .KEY(KEY), .PS2_CLK(PS2_CLK), .PS2_DAT(PS2_DAT),
        .AUD_ADCDAT(1'b0), .AUD_BCLK(AUD_BCLK), .AUD_ADCLRCK(AUD_ADCLRCK), .AUD_DACLRCK(AUD_DACLRCK),
        .AUD_XCK(AUD_XCK), .AUD_DACDAT(AUD_DACDAT), .FPGA_I2C_SCLK(FPGA_I2C_SCLK),
        .FPGA_I2C_SDAT(FPGA_I2C_SDAT), .LEDR(LEDR), .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B),
        .VGA_CLK(VGA_CLK), .VGA_HS(VGA_HS), .VGA_VS(VGA_VS), .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_SYNC_N(VGA_SYNC_N));

    always #10 CLOCK_50 = ~CLOCK_50; // 50 MHz clock

    integer n_right = 0, n_wrong = 0;
    always @(posedge CLOCK_50) begin
        if (dut.correct) n_right = n_right + 1;
        if (dut.wrong) n_wrong = n_wrong + 1;
    end

    integer pass = 0, fail = 0;
    task check(input ok, input [8*40-1:0] name);
        begin
            if (ok) begin pass = pass + 1; $display("PASS: %0s", name); end
            else begin fail = fail + 1; $display("FAIL: %0s", name); end
        end
    endtask

    // tap a key: press, then release (F0 + byte)
    task tap(input [7:0] b);
        begin
            dut.ps2.send(b); repeat (4) @(negedge CLOCK_50);
            dut.ps2.send(8'hF0); dut.ps2.send(b); repeat (4) @(negedge CLOCK_50);
        end
    endtask

    // press and release a board button
    task button(input integer k);
        begin
            @(negedge CLOCK_50) KEY[k] = 0;
            repeat (3) @(negedge CLOCK_50);
            KEY[k] = 1;
            repeat (3) @(negedge CLOCK_50);
        end
    endtask

    initial begin
        KEY[0] = 0; repeat (3) @(negedge CLOCK_50); KEY[0] = 1; // reset
        repeat (3) @(negedge CLOCK_50);
        button(1);                            // start -> RECORD
        tap(8'h1C); tap(8'h1B); tap(8'h23);   // P1: A S D = C D E
        button(2);                            // finish -> REPLAY
        wait (dut.match_enable);              // replay plays C D E, then MATCH
        repeat (3) @(negedge CLOCK_50);
        tap(8'h33); tap(8'h3B); tap(8'h4B);   // P2: H J L = C D F (last one wrong)
        repeat (6) @(negedge CLOCK_50);
        check(dut.game_state == 4, "round ends in RESULT");
        check(n_right == 2 && n_wrong == 1, "2 right, 1 wrong");
        $display("demo_m2: %0d PASS, %0d FAIL", pass, fail);
        $stop;
    end
endmodule
