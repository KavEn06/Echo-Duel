`timescale 1ns/1ps
// Test lfsr: starts at seed, never gets stuck at 0, all 4 notes come out evenly
module tb_lfsr;
    reg clk = 0, reset = 1;
    wire [15:0] value;
    wire [1:0] note;
    reg [8*12-1:0] step = "start"; // what the test is doing, shows as text in ModelSim

    lfsr dut (.clk(clk), .reset(reset), .value(value), .note(note));
    always #10 clk = ~clk; // 50 MHz clock

    integer errors = 0;
    task check(input ok, input [8*40-1:0] msg); begin
        if (ok) $display("PASS: %0s", msg);
        else begin $display("FAIL: %0s", msg); errors = errors + 1; end
    end endtask

    integer i, steps, zero_seen;
    integer count [0:3]; // how many times each note came out

    initial begin
        // 1. Reset -> starts at the seed
        step = "reset";
        repeat (2) @(negedge clk);
        check(value == 16'hACE1, "starts at seed ACE1");
        reset = 0;

        // 2. First few notes (zoom here in the waveform)
        step = "first notes";
        repeat (40) @(negedge clk);

        // 3. Run until it comes back to the seed: should take 65,535 steps, never 0
        step = "full cycle";
        reset = 1; @(negedge clk); reset = 0;
        steps = 0; zero_seen = 0;
        for (i = 0; i < 4; i = i + 1) count[i] = 0;
        @(negedge clk); steps = 1; count[note] = count[note] + 1;
        while (value != 16'hACE1 && steps < 70000) begin
            if (value == 0) zero_seen = 1;
            @(negedge clk); steps = steps + 1;
            count[note] = count[note] + 1;
        end
        check(zero_seen == 0, "never stuck at 0");
        check(steps == 65535, "repeats after 65,535 steps");

        // 4. Each note about 1/4 of the time (16,384 each)
        check(count[0] > 16000 && count[0] < 16800, "note C about 1/4 of the time");
        check(count[1] > 16000 && count[1] < 16800, "note D about 1/4 of the time");
        check(count[2] > 16000 && count[2] < 16800, "note E about 1/4 of the time");
        check(count[3] > 16000 && count[3] < 16800, "note F about 1/4 of the time");
        $display("counts: C=%0d D=%0d E=%0d F=%0d", count[0], count[1], count[2], count[3]);

        step = "done";
        if (errors == 0) $display("=== ALL lfsr TESTS PASSED ===");
        else             $display("=== %0d lfsr TEST(S) FAILED ===", errors);
        $stop;
    end
endmodule
