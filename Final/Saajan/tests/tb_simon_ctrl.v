`timescale 1ns/1ps
// Test simon_ctrl alone: the testbench pretends to be the game FSM
// round 1 ok -> next round, wrong note -> game over, 16 notes -> win, normal mode -> does nothing
module tb_simon_ctrl;
    reg clk = 0, reset = 1, simon_mode = 1, new_game = 0;
    reg record_enable = 0, result_enable = 0, wrong = 0;
    reg [4:0] length = 0;
    wire simon_write, simon_finish, simon_next, game_over, win;
    reg [8*12-1:0] step = "start"; // what the test is doing, shows as text in ModelSim

    simon_ctrl #(.PAUSE_TICKS(10)) dut (
        .clk(clk), .reset(reset), .simon_mode(simon_mode), .new_game(new_game),
        .record_enable(record_enable), .result_enable(result_enable), .wrong(wrong), .length(length),
        .simon_write(simon_write), .simon_finish(simon_finish), .simon_next(simon_next),
        .game_over(game_over), .win(win)
    );
    always #10 clk = ~clk; // 50 MHz clock

    integer errors = 0;
    task check(input ok, input [8*40-1:0] msg); begin
        if (ok) $display("PASS: %0s", msg);
        else begin $display("FAIL: %0s", msg); errors = errors + 1; end
    end endtask

    // count pulses
    integer writes = 0, finishes = 0, nexts = 0;
    always @(posedge clk) begin
        if (simon_write) writes = writes + 1;
        if (simon_finish) finishes = finishes + 1;
        if (simon_next) nexts = nexts + 1;
    end

    // pretend RECORD: stay until simon_finish (like the real FSM), max 20 ticks
    integer writes_this;
    task do_record; integer t; begin
        writes_this = writes;
        @(negedge clk) record_enable = 1;
        t = 0;
        while (!simon_finish && t < 20) begin @(negedge clk); t = t + 1; end
        @(posedge clk); #1 record_enable = 0; // FSM leaves RECORD on this clock edge
        repeat (3) @(negedge clk); // let the counters see any late pulse
        length = length + (writes - writes_this); // memory got the note(s)
    end endtask

    // pretend RESULT for n ticks
    task do_result(input integer n); integer t; begin
        @(negedge clk) result_enable = 1;
        t = 0;
        while (!simon_next && t < n) begin @(negedge clk); t = t + 1; end
        if (simon_next) begin @(posedge clk); #1; end // FSM leaves RESULT on this clock edge
        result_enable = 0;
        repeat (3) @(negedge clk); // let the counters see any late pulse
    end endtask

    initial begin
        step = "reset";
        repeat (3) @(negedge clk); reset = 0;

        // 1. Round 1 RECORD: exactly 1 write, then 1 finish
        step = "round1 REC";
        do_record;
        check(writes == 1 && finishes == 1, "RECORD: 1 note written, then finish");
        repeat (5) @(negedge clk);

        // 2. Round 1 RESULT, no mistakes: pause, then next round
        step = "round1 RES";
        do_result(30);
        check(nexts == 1 && !game_over && !win, "no mistakes -> 1 next-round pulse");

        // 3. Round 2: a wrong note -> RESULT -> game over, no next round
        step = "round2 REC";
        writes = 0; finishes = 0; nexts = 0;
        do_record;
        check(writes == 1 && finishes == 1, "round 2 adds 1 more note");
        step = "round2 wrong";
        @(negedge clk) wrong = 1; @(negedge clk) wrong = 0;
        step = "round2 RES";
        do_result(30);
        check(game_over == 1 && nexts == 0, "wrong note -> GAME OVER");

        // 4. New game clears game over
        step = "new game";
        @(negedge clk) new_game = 1; @(negedge clk) new_game = 0;
        length = 0;
        check(game_over == 0, "new game clears GAME OVER");

        // 5. 16 notes, no mistakes -> win
        step = "16 notes";
        length = 16;
        do_result(30);
        check(win == 1 && nexts == 0, "16 notes right -> WIN");

        // 6. Normal mode: Simon does nothing
        step = "normal mode";
        simon_mode = 0; writes = 0; finishes = 0;
        @(negedge clk) record_enable = 1; repeat (10) @(negedge clk); record_enable = 0;
        check(writes == 0 && finishes == 0 && win == 0, "normal mode -> Simon stays off");

        step = "done";
        repeat (5) @(negedge clk);
        if (errors == 0) $display("=== ALL simon_ctrl TESTS PASSED ===");
        else             $display("=== %0d simon_ctrl TEST(S) FAILED ===", errors);
        $stop;
    end
endmodule
