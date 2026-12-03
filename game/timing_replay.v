`timescale 1ns/1ps
// final: normal-mode replay follows P1's time between note onsets.
// Simon keeps Saajan's original fixed-duration replay module.
module timing_replay #(
    parameter NOTE_TICKS = 25_000_000,
    parameter GAP_TICKS = 12_500_000,
    parameter TICK_CYCLES = 500_000
)(
    input wire clk, reset, enable,
    input wire [4:0] length,
    input wire [1:0] mem_note,
    input wire [15:0] next_gap, // interval BEFORE the next note, in 10 ms units.
    output wire [3:0] read_addr, gap_addr,
    output wire [1:0] play_note,
    output wire play_on, done
);
    localparam WAIT=2'd0, INTRO=2'd1, PLAY=2'd2, DONE=2'd3;
    reg [1:0] state;
    reg [3:0] index;
    reg [31:0] count, ticks;
    reg [15:0] elapsed;
    wire last_note = ({1'b0, index} == length - 1'b1);
    // Leave a little sound and silence even for two presses less than 20 ms apart.
    wire [15:0] interval_length = (next_gap < 2) ? 16'd2 : next_gap;
    wire [15:0] half_interval = interval_length / 16'd2;
    wire [15:0] interval_now = (ticks == TICK_CYCLES - 1 && elapsed < 16'hffff)
                               ? elapsed + 16'd1 : elapsed;

    always @(posedge clk) begin
        if (reset || !enable) begin
            state <= WAIT;
            index <= 0;
            count <= 0;
            ticks <= 0;
            elapsed <= 0;
        end
        else begin
            case (state)
                WAIT: begin
                    if (length == 0) state <= DONE;
                    else state <= INTRO;
                end
                INTRO: begin
                    if (count == GAP_TICKS - 1) begin
                        count <= 0;
                        state <= PLAY;
                    end
                    else count <= count + 1'b1;
                end
                PLAY: begin
                    // Tone lasts at most 0.5 s; the timer keeps counting any silence.
                    if (count < NOTE_TICKS) count <= count + 1'b1;
                    if (ticks == TICK_CYCLES - 1) begin
                        ticks <= 0;
                        if (elapsed < 16'hffff) elapsed <= elapsed + 1'b1;
                    end
                    else ticks <= ticks + 1'b1;

                    if (last_note) begin
                        if (count == NOTE_TICKS - 1) state <= DONE;
                    end
                    else if (interval_now >= interval_length) begin
                        index <= index + 1'b1;
                        count <= 0;
                        ticks <= 0;
                        elapsed <= 0;
                    end
                end
                DONE: state <= DONE; // The outer FSM leaves replay, clearing enable.
            endcase
        end
    end

    assign read_addr = index;
    assign gap_addr = (index == 15) ? 4'd15 : index + 1'b1;
    assign play_note = mem_note;
    // A silent second half makes repeated notes sound like separate presses.
    assign play_on = (state == PLAY) && (count < NOTE_TICKS) &&
                     (last_note || elapsed < half_interval);
    assign done = (state == DONE);
endmodule
