`timescale 1ns/1ps
// Simulation-only support. This first exercise tests reset and start only.
module tb_game_control;
    reg clk;
    reg reset;
    reg start;
    wire [2:0] state;
    wire record_enable, replay_enable, match_enable;

    game_control dut (
        .clk(clk), .reset(reset), .start(start),
        .finish_record(1'b0), .sequence_nonempty(1'b0),
        .replay_done(1'b0), .match_done(1'b0),
        .state(state), .record_enable(record_enable),
        .replay_enable(replay_enable), .match_enable(match_enable)
    );

    initial clk = 1'b0;
    always #10 clk = ~clk;

    initial begin
        $dumpfile(".build/game_control.vcd");
        $dumpvars(0, tb_game_control);
        reset = 1'b1;
        start = 1'b0;
        @(posedge clk); #1;
        if (state !== 3'd0)
            $fatal(1, "FAIL: reset must put state in IDLE (0); got %b", state);

        @(negedge clk); reset = 1'b0;
        @(posedge clk); #1;
        if (state !== 3'd0)
            $fatal(1, "FAIL: wait in IDLE until start");

        @(negedge clk); start = 1'b1;
        @(posedge clk); #1;
        if (state !== 3'd1)
            $fatal(1, "FAIL: start must move IDLE to RECORD (1)");

        @(negedge clk); start = 1'b0;
        @(posedge clk); #1;
        if (state !== 3'd1)
            $fatal(1, "FAIL: stay in RECORD while finish_record is low");

        @(negedge clk); reset = 1'b1; start = 1'b1;
        @(posedge clk); #1;
        if (state !== 3'd0)
            $fatal(1, "FAIL: reset must take priority over start");

        $display("PASS: first exercise — reset, wait, start and reset priority");
        $finish;
    end
endmodule
