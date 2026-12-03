`timescale 1ns/1ps
// Tests seq_memory: store, read back, full at 16, clear
module tb_seq_memory;
    reg clk = 0, reset = 1, clear = 0, write_en = 0;
    reg [1:0] note_in = 0;
    reg [3:0] addr = 0;
    wire [1:0] note_out;
    wire [4:0] length;
    wire full, nonempty;
    integer i, ok_all;
    integer pass = 0, fail = 0;

    seq_memory dut (.clk(clk), .reset(reset), .clear(clear), .write_en(write_en), .note_in(note_in),
        .addr(addr), .note_out(note_out),
        .length(length), .full(full), .nonempty(nonempty));

    always #10 clk = ~clk; // 50 MHz clock

    task store(input [1:0] n); // write one note (write_en high for one clock)
        begin
            @(negedge clk) begin note_in = n; write_en = 1; end
            @(negedge clk) write_en = 0;
        end
    endtask

    task check(input ok, input [8*48-1:0] name);
        begin
            if (ok) begin pass = pass + 1; $display("PASS: %0s", name); end
            else begin fail = fail + 1; $display("FAIL: %0s", name); end
        end
    endtask

    initial begin
        repeat (2) @(negedge clk); reset = 0;
        check(length == 0 && !nonempty && !full, "starts empty");

        store(2); store(0); store(3); // melody E C F
        check(length == 3 && nonempty, "3 notes -> length 3");
        addr = 0; #1;
        check(note_out == 2, "slot 0 = E");
        addr = 1; #1;
        check(note_out == 0, "slot 1 = C");
        addr = 2; #1;
        check(note_out == 3, "slot 2 = F");

        @(negedge clk) clear = 1; @(negedge clk) clear = 0;
        check(length == 0 && !nonempty, "clear -> empty");

        for (i = 0; i < 16; i = i + 1) store(i % 4); // fill: 0 1 2 3 0 1 2 3 ...
        check(length == 16 && full, "16 notes -> full");
        store(3); // 17th note should be ignored
        check(length == 16, "17th note ignored when full");
        ok_all = 1;
        for (i = 0; i < 16; i = i + 1) begin
            addr = i; #1;
            if (note_out != i % 4) ok_all = 0;
        end
        check(ok_all, "all 16 slots read back in order");

        @(negedge clk) reset = 1; // line up with the clock first
        @(negedge clk) reset = 0;
        check(length == 0, "reset -> empty");

        $display("seq_memory: %0d PASS, %0d FAIL", pass, fail);
        $stop;
    end
endmodule
