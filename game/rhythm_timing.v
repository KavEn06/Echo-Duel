`timescale 1ns/1ps
// final: store P1's time between presses and compare P2's intervals.
// Timing feedback is separate from the note score and Simon game-over.
module rhythm_timing #(
    parameter TICK_CYCLES = 500_000, // 10 ms at 50 MHz; clock enable, not a new clock.
    parameter TOLERANCE = 15        // 15 x 10 ms = +/-150 ms, including the boundary.
)(
    input wire clk, reset, clear_round,
    input wire record_enable, match_enable,
    input wire note_press, player,
    input wire [4:0] length, entered,
    input wire [3:0] read_addr,
    output wire [15:0] gap_out,
    output reg [1:0] timing_status // 0 = no interval yet, 1 = on time, 2 = early, 3 = late.
);
    // Slot i has the interval BEFORE note i. Slot zero is always zero.
    reg [15:0] gaps [0:15];
    reg [31:0] ticks;
    reg [15:0] elapsed;
    reg first_played;
    wire record_press = record_enable && note_press && !player && length < 16;
    wire match_press = match_enable && note_press && player && entered < length;

    // Include a 10 ms tick that happens on the same clock as the key press.
    wire [15:0] interval_now = (ticks == TICK_CYCLES - 1 && elapsed < 16'hffff)
                               ? elapsed + 16'd1 : elapsed;
    wire [15:0] expected_gap = gaps[entered[3:0]];

    always @(posedge clk) begin
        if (reset || clear_round) begin
            ticks <= 0;
            elapsed <= 0;
            first_played <= 0;
            timing_status <= 0;
            // Old memory is ignored: new recording overwrites slots up to length.
        end
        else if (!record_enable && !match_enable) begin
            ticks <= 0;
            elapsed <= 0;
            first_played <= 0;
            // Keep the last feedback visible in RESULT.
        end
        else if (record_press || match_press) begin
            ticks <= 0;
            elapsed <= 0;
            first_played <= 1;
            if (record_press) begin
                if (!first_played) gaps[length[3:0]] <= 16'd0;
                else gaps[length[3:0]] <= interval_now;
            end
            else if (!first_played) timing_status <= 0;
            else begin
                // Extend to 32 bits before adding so 65535 + tolerance cannot wrap.
                if ({16'd0, interval_now} + TOLERANCE < {16'd0, expected_gap})
                    timing_status <= 2; // pressed too soon after the previous note.
                else if ({16'd0, interval_now} > {16'd0, expected_gap} + TOLERANCE)
                    timing_status <= 3; // waited too long.
                else timing_status <= 1;
            end
        end
        else if (first_played) begin
            if (ticks == TICK_CYCLES - 1) begin
                ticks <= 0;
                if (elapsed < 16'hffff) elapsed <= elapsed + 1'b1;
            end
            else ticks <= ticks + 1'b1;
        end
    end

    assign gap_out = gaps[read_addr]; // Replay can read the next note's interval.
endmodule
