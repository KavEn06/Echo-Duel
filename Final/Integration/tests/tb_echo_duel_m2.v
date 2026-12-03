`timescale 1ns/1ps
// Whole board: full game round with the real FSM, uses tests/sim/course_stubs.v + Kavin's sim models for course modules
// Short replay times (note 20 ticks, gap 10) so the whole round fits in a small waveform
module tb_echo_duel_m2;
    reg CLOCK_50 = 0;
    reg [2:0] KEY = 3'b111; // buttons not pressed (1 = up)
    wire [9:0] LEDR;
    wire PS2_CLK, PS2_DAT, AUD_BCLK, AUD_ADCLRCK, AUD_DACLRCK, FPGA_I2C_SDAT; // unused in sim
    wire AUD_XCK, AUD_DACDAT, FPGA_I2C_SCLK;
    wire [7:0] VGA_R, VGA_G, VGA_B;
    wire VGA_CLK, VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N;

    echo_duel_m2 #(.NOTE_TICKS(20), .GAP_TICKS(10)) dut (
        .CLOCK_50(CLOCK_50), .KEY(KEY), .PS2_CLK(PS2_CLK), .PS2_DAT(PS2_DAT),
        .AUD_ADCDAT(1'b0), .AUD_BCLK(AUD_BCLK), .AUD_ADCLRCK(AUD_ADCLRCK), .AUD_DACLRCK(AUD_DACLRCK),
        .AUD_XCK(AUD_XCK), .AUD_DACDAT(AUD_DACDAT), .FPGA_I2C_SCLK(FPGA_I2C_SCLK),
        .FPGA_I2C_SDAT(FPGA_I2C_SDAT), .LEDR(LEDR), .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B),
        .VGA_CLK(VGA_CLK), .VGA_HS(VGA_HS), .VGA_VS(VGA_VS), .VGA_BLANK_N(VGA_BLANK_N),
        .VGA_SYNC_N(VGA_SYNC_N));

    always #10 CLOCK_50 = ~CLOCK_50; // 50 MHz clock

    localparam IDLE = 0, RECORD = 1, REPLAY = 2, MATCH = 3, RESULT = 4;
    wire [2:0] state = dut.game_state; // game phase from Kavin's FSM

    // Count score pulses (what Kavin's score counter will add up) and replayed notes
    integer n_right = 0, n_wrong = 0;
    integer replayed = 0; // notes heard in REPLAY
    reg [1:0] heard [0:15]; // which notes were heard
    reg on_last = 0;
    always @(posedge CLOCK_50) begin
        if (dut.correct) n_right = n_right + 1;
        if (dut.wrong) n_wrong = n_wrong + 1;
        if (dut.replay_enable && dut.play_on && !on_last) begin // a replay note started
            heard[replayed] = dut.play_note;
            replayed = replayed + 1;
        end
        on_last = dut.play_on;
    end

    integer pass = 0, fail = 0;
    task check(input ok, input [8*48-1:0] name);
        begin
            if (ok) begin pass = pass + 1; $display("PASS: %0s", name); end
            else begin fail = fail + 1; $display("FAIL: %0s", name); end
        end
    endtask

    // Tap a key on the keyboard: press byte, then release (F0 + byte)
    task tap(input [7:0] b);
        begin
            dut.ps2.send(b); repeat (3) @(negedge CLOCK_50);
            dut.ps2.send(8'hF0); dut.ps2.send(b); repeat (3) @(negedge CLOCK_50);
        end
    endtask

    // Press and release a board button, ex: button(1) = start
    task button(input integer k);
        begin
            @(negedge CLOCK_50) KEY[k] = 0;
            repeat (3) @(negedge CLOCK_50);
            KEY[k] = 1;
            repeat (3) @(negedge CLOCK_50);
        end
    endtask

    integer i;
    initial begin
        KEY[0] = 0; repeat (3) @(negedge CLOCK_50); KEY[0] = 1; // reset
        check(state == IDLE, "after reset: IDLE");

        // --- Round 1 ---
        button(1); // start
        check(state == RECORD && LEDR[8:4] == 0, "start -> RECORD, 0 notes");
        button(2); // finish with nothing recorded
        check(state == RECORD, "finish with empty melody -> stay RECORD");

        tap(8'h1C); tap(8'h1B); tap(8'h1B); tap(8'h23); // P1: A S S D -> C D D E
        tap(8'h33); // P2 key H during RECORD: not stored
        check(LEDR[8:4] == 4, "recorded 4 notes (P2 key ignored)");

        button(2); // finish recording
        check(state == REPLAY, "finish -> REPLAY");
        wait (state == MATCH);
        check(replayed == 4, "replay played 4 notes");
        check(heard[0] == 0 && heard[1] == 1 && heard[2] == 1 && heard[3] == 2, "replay order C D D E");

        tap(8'h33); tap(8'h3B); tap(8'h4B); // P2: H J L -> C D F (3rd wrong)
        check(state == MATCH && LEDR[8:4] == 3, "3 of 4 entered -> still MATCH");
        tap(8'h42); // P2: K -> E
        check(state == RESULT, "4th note -> RESULT");
        check(n_right == 3 && n_wrong == 1, "score pulses: 3 right, 1 wrong");
        check(LEDR[8:4] == 4, "RESULT still knows melody length 4");

        // --- Round 2: fill memory, recording ends by itself ---
        n_right = 0; n_wrong = 0; replayed = 0;
        button(1); // start again from RESULT
        check(state == RECORD && LEDR[8:4] == 0, "start from RESULT -> RECORD, memory cleared");
        for (i = 0; i < 16; i = i + 1) tap(8'h2B); // F x16
        check(state == REPLAY, "16th note -> REPLAY without finish button");
        wait (state == MATCH);
        check(replayed == 16, "replay played all 16 notes");
        for (i = 0; i < 16; i = i + 1) tap(8'h4B); // L x16
        check(state == RESULT && n_right == 16 && n_wrong == 0, "16 right -> RESULT");

        $display("echo_duel_m2: %0d PASS, %0d FAIL", pass, fail);
        $stop;
    end
endmodule
