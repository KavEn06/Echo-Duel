`timescale 1ns/1ps
// Tests replay with short times (note = 6 ticks, gap = 3 ticks) so the waves are easy to see
module tb_replay;
    reg clk = 0, reset = 1, replay_enable = 0;
    reg [4:0] length = 0;
    reg [1:0] melody [0:15]; // testbench stand-in for the memory
    wire [3:0] read_addr;
    wire [1:0] play_note;
    wire play_on, replay_done;
    integer heard = 0; // notes heard so far
    integer on_ticks = 0; // ticks the current note has been on
    integer wrong_note = 0, wrong_len = 0;
    reg play_on_last = 0;
    integer pass = 0, fail = 0;

    replay #(.NOTE_TICKS(6), .GAP_TICKS(3)) dut (.clk(clk), .reset(reset),
        .replay_enable(replay_enable), .length(length), .mem_note(melody[read_addr]),
        .read_addr(read_addr), .play_note(play_note), .play_on(play_on), .replay_done(replay_done));

    always #10 clk = ~clk; // 50 MHz clock

    // Watch the output: check each note's pitch and that it lasts exactly 6 ticks
    always @(posedge clk) begin
        if (play_on) begin
            if (!play_on_last && play_note != melody[heard]) wrong_note = wrong_note + 1;
            on_ticks = on_ticks + 1;
        end
        if (play_on_last && !play_on) begin // note just ended
            if (on_ticks != 6) wrong_len = wrong_len + 1;
            heard = heard + 1;
            on_ticks = 0;
        end
        play_on_last = play_on;
    end

    task check(input ok, input [8*48-1:0] name);
        begin
            if (ok) begin pass = pass + 1; $display("PASS: %0s", name); end
            else begin fail = fail + 1; $display("FAIL: %0s", name); end
        end
    endtask

    // Run one replay like the FSM does: enable until done, then drop enable
    task run_replay;
        begin
            heard = 0; wrong_note = 0; wrong_len = 0;
            @(negedge clk) replay_enable = 1;
            wait (replay_done);
            @(negedge clk) replay_enable = 0;
            repeat (3) @(negedge clk);
        end
    endtask

    initial begin
        melody[0] = 0; melody[1] = 2; melody[2] = 2; melody[3] = 3; // C E E F (repeated E)
        repeat (2) @(negedge clk); reset = 0;

        repeat (5) @(negedge clk);
        check(!play_on && !replay_done, "silent before REPLAY");

        length = 4; run_replay;
        check(heard == 4, "4 stored notes -> 4 notes played");
        check(wrong_note == 0, "notes played in order C E E F");
        check(wrong_len == 0, "each note lasts NOTE_TICKS");
        check(!play_on && !replay_done, "silent and back to wait after done");

        length = 1; melody[0] = 1; run_replay;
        check(heard == 1 && wrong_note == 0, "1 note melody (D) plays once");

        $display("replay: %0d PASS, %0d FAIL", pass, fail);
        $stop;
    end
endmodule
