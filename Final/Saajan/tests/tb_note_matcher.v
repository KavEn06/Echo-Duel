`timescale 1ns/1ps
// Tests note_matcher: right/wrong notes, only Player 2 counts, done after last note
module tb_note_matcher;
    reg clk = 0, reset = 1, match_enable = 0;
    reg note_press = 0, player = 0;
    reg [1:0] note_id = 0;
    reg [4:0] length = 3;
    reg [1:0] melody [0:15]; // stand-in memory
    wire [3:0] read_addr;
    wire [4:0] entered;
    wire correct, wrong, match_done;
    integer n_right = 0, n_wrong = 0, n_done = 0; // pulse counters
    integer pass = 0, fail = 0;

    note_matcher dut (.clk(clk), .reset(reset), .match_enable(match_enable),
        .note_press(note_press), .player(player), .note_id(note_id), .length(length),
        .expected(melody[read_addr]), .read_addr(read_addr), .entered(entered),
        .correct(correct), .wrong(wrong), .match_done(match_done));

    always #10 clk = ~clk; // 50 MHz clock
    always @(posedge clk) begin // count pulses
        if (correct) n_right = n_right + 1;
        if (wrong) n_wrong = n_wrong + 1;
        if (match_done) n_done = n_done + 1;
    end

    task press(input p, input [1:0] n); // one key press (note_press for one clock)
        begin
            @(negedge clk) begin player = p; note_id = n; note_press = 1; end
            @(negedge clk) note_press = 0;
            repeat (2) @(negedge clk);
        end
    endtask

    task check(input ok, input [8*48-1:0] name);
        begin
            if (ok) begin pass = pass + 1; $display("PASS: %0s", name); end
            else begin fail = fail + 1; $display("FAIL: %0s", name); end
        end
    endtask

    task clear_counts; begin n_right = 0; n_wrong = 0; n_done = 0; end endtask

    initial begin
        melody[0] = 0; melody[1] = 1; melody[2] = 2; // C D E
        repeat (2) @(negedge clk); reset = 0;

        press(1, 0); // P2 key before MATCH
        check(n_right == 0 && n_wrong == 0 && entered == 0, "ignored outside MATCH");

        // Round 1: all correct
        @(negedge clk) match_enable = 1;
        press(0, 0); // Player 1 key during MATCH
        check(entered == 0 && n_right == 0, "Player 1 keys ignored in MATCH");
        press(1, 0); press(1, 1);
        check(n_right == 2 && entered == 2 && n_done == 0, "2 right, not done yet");
        press(1, 2);
        check(n_right == 3 && n_wrong == 0 && n_done == 1, "3 right -> match_done once");
        press(1, 3); // extra press after done
        check(entered == 3 && n_wrong == 0, "extra notes after done ignored");
        @(negedge clk) match_enable = 0; @(negedge clk);
        check(entered == 0, "leaving MATCH resets progress");

        // Round 2: one wrong note (C D D instead of C D E)
        clear_counts;
        @(negedge clk) match_enable = 1;
        press(1, 0); press(1, 1); press(1, 1);
        check(n_right == 2 && n_wrong == 1 && n_done == 1, "C D D -> 2 right, 1 wrong, done");
        @(negedge clk) match_enable = 0;

        // Round 3: repeated notes in the melody (E E)
        clear_counts; length = 2; melody[0] = 2; melody[1] = 2;
        @(negedge clk) match_enable = 1;
        press(1, 2); press(1, 2);
        check(n_right == 2 && n_done == 1, "repeated notes E E -> 2 right");
        @(negedge clk) match_enable = 0;

        $display("note_matcher: %0d PASS, %0d FAIL", pass, fail);
        $stop;
    end
endmodule
