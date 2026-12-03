`timescale 1ns/1ps
// Test feedback_tone: ding, then buzz, then reset
// 1 MHz clock: 1 tick = 1 us
module tb_feedback_tone;
    reg clk = 0, reset = 1, correct = 0, wrong = 0;
    wire active;
    wire [31:0] sample;
    reg [8*12-1:0] step = "start"; // what the test is doing, shows as text in ModelSim

    feedback_tone #(.CLK_HZ(1_000_000)) dut (
        .clk(clk), .reset(reset), .correct(correct), .wrong(wrong),
        .active(active), .sample(sample)
    );
    always #500 clk = ~clk; // 1 MHz clock

    wire high = (sample == 32'd10_000_000); // 1 = high part of wave
    integer errors = 0;
    integer ticks;      // how long the sound lasted
    integer high_ticks; // how long its first high part lasted
    integer part;       // 0 = before first high, 1 = in first high, 2 = after

    task check(input ok, input [8*40-1:0] msg); begin
        if (ok) $display("PASS: %0s", msg);
        else begin $display("FAIL: %0s", msg); errors = errors + 1; end
    end endtask

    task wait_ticks(input integer n); begin repeat (n) @(negedge clk); end endtask

    // Count sound length and first high part, until the sound stops
    task measure; begin
        ticks = 0; high_ticks = 0; part = 0;
        while (active) begin
            ticks = ticks + 1;
            if (high && part < 2) begin part = 1; high_ticks = high_ticks + 1; end
            else if (!high && part == 1) part = 2;
            @(negedge clk);
        end
    end endtask

    initial begin
        // 1. Reset, then nothing pressed -> silent
        step = "reset";
        wait_ticks(3); reset = 0;
        step = "idle";
        wait_ticks(20_000);
        check(active == 0 && sample == 0, "silent when idle");

        // 2. Right note -> ding: 0.15 s at 523 Hz
        step = "DING";
        @(negedge clk) correct = 1; @(negedge clk) correct = 0;
        measure;
        check(ticks == 150_000, "ding lasts 0.15 s (150,000 ticks)");
        check(high_ticks == 956, "ding is 523 Hz (956 ticks high)");

        step = "idle";
        wait_ticks(50_000);
        check(sample == 0, "silent after ding");

        // 3. Wrong note -> buzz: 0.3 s at 110 Hz
        step = "BUZZ";
        @(negedge clk) wrong = 1; @(negedge clk) wrong = 0;
        measure;
        check(ticks == 300_000, "buzz lasts 0.3 s (300,000 ticks)");
        check(high_ticks == 4545, "buzz is 110 Hz (4545 ticks high)");

        step = "idle";
        wait_ticks(50_000);

        // 4. Reset during a buzz -> stops at once
        step = "buzz+reset";
        @(negedge clk) wrong = 1; @(negedge clk) wrong = 0;
        wait_ticks(30_000);
        reset = 1; wait_ticks(1); reset = 0; wait_ticks(1);
        check(active == 0 && sample == 0, "reset stops the sound");

        step = "done";
        wait_ticks(20_000);
        if (errors == 0) $display("=== ALL feedback_tone TESTS PASSED ===");
        else             $display("=== %0d feedback_tone TEST(S) FAILED ===", errors);
        $stop;
    end
endmodule
