`timescale 1ns/1ps
// Tests note_decoder M2 change's note_press: new presses only, auto-repeat ignored
module tb_note_press;
    reg clk = 0, reset = 1;
    reg [7:0] ps2_byte = 0;
    reg ps2_byte_en = 0;
    wire [1:0] note_id;
    wire player, note_on, note_press;
    integer presses = 0; // counts note_press pulses
    integer pass = 0, fail = 0;

    note_decoder dut (.clk(clk), .reset(reset), .ps2_byte(ps2_byte), .ps2_byte_en(ps2_byte_en),
        .note_id(note_id), .player(player), .note_on(note_on), .note_press(note_press));

    always #10 clk = ~clk; // 50 MHz clock (20 ns period)
    always @(posedge clk) if (note_press) presses = presses + 1; // count every pulse

    // Send one byte like the PS2_Controller does (flag high for one clock)
    task send(input [7:0] b);
        begin
            @(negedge clk) begin ps2_byte = b; ps2_byte_en = 1; end
            @(negedge clk) ps2_byte_en = 0;
            repeat (2) @(negedge clk);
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

        send(8'h1C); // press A
        check(note_on && note_id == 0 && player == 0, "A press -> note 0, player 1");
        check(presses == 1, "A press -> one note_press");
        send(8'h1C); send(8'h1C); // auto-repeat A A
        check(presses == 1, "A auto-repeat -> no extra press");
        send(8'hF0); send(8'h1C); // release A
        check(!note_on, "A release -> note off");
        send(8'h1C); // press A again (repeated note)
        check(presses == 2, "A pressed again -> new press");
        send(8'h1B); // press S while A held
        check(presses == 3 && note_id == 1, "S while A held -> new press, note 1");
        send(8'hF0); send(8'h1C); // release A (not the playing key)
        check(note_on && note_id == 1, "release A keeps S playing");
        send(8'hF0); send(8'h1B); // release S
        send(8'h4B); // press L (player 2)
        check(presses == 4 && note_id == 3 && player == 1, "L press -> note 3, player 2");
        send(8'hF0); send(8'h4B);
        send(8'h29); send(8'h5A); // Space, Enter: not note keys
        check(presses == 4 && !note_on, "other keys ignored");
        send(8'h42); // press K
        reset = 1; @(negedge clk); reset = 0; @(negedge clk);
        check(!note_on && !note_press, "reset clears note");

        $display("note_press: %0d PASS, %0d FAIL", pass, fail);
        $stop;
    end
endmodule
