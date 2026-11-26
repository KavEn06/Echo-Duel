// Milestone 2: progress and score registers for the game/display.
// Builds on the existing Milestone 1 FSM, keyboard, sound and VGA modules.
// Connected to the game top; comparator inputs remain placeholders until integration.
module round_status (
    input wire clk,
    input wire reset,
    input wire clear_round,       // One clock at the start of a new round.
    input wire match_enable,      // From the existing game_fsm.
    input wire comparison_valid,  // One clock per compared Player 2 note.
    input wire note_correct,      // Valid with comparison_valid.
    output reg [15:0] progress,   // Number of notes compared this round.
    output reg [31:0] score       // 100 per correct note; 0 per incorrect note.
);

    always @(posedge clk) begin
        if (reset || clear_round) begin
            progress <= 16'd0;
            score <= 32'd0;
        end
        else begin
            if (match_enable && comparison_valid) begin
                progress <= progress + 1'b1;
                if (note_correct) begin
                    score <= score + 32'd100;
                end
            end
        end
    end
endmodule
