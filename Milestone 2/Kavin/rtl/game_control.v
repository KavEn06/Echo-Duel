// Your Milestone 2 controller exercise. Game logic is intentionally unfinished.
// Event inputs below are assumed to be synchronous one-clock pulses.

module game_control (
    input wire clk,
    input wire reset,
    input wire start,
    input wire finish_record,
    input wire sequence_nonempty,
    input wire replay_done,
    input wire match_done,
    output reg [2:0] state,
    output wire record_enable,
    output wire replay_enable,
    output wire match_enable
);
    localparam IDLE = 3'd0,
               RECORD = 3'd1,
               REPLAY = 3'd2,
               MATCH = 3'd3,
               RESULT = 3'd4;

    // TODO 1: Write a clocked state register here.
    // First handle synchronous reset to IDLE and start from IDLE to RECORD.
    // Run the reset/start test before adding the other transitions.

    // TODO 2 (later): Add the remaining state transitions.

    // TODO 3 (later): Drive each enable high in its corresponding phase.
endmodule
