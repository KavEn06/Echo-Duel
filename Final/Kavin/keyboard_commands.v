// (Kavin, from KavEn06/echo-duel Milestone 2/Kavin/rtl)
// Turn an Enter key press into one clock pulse for the game FSM.
// Inputs come from the existing course PS2_Controller.
// Not connected to the game top until the logic is written and simulated.
module keyboard_commands (
    input wire clk,
    input wire reset,
    input wire [7:0] ps2_byte,
    input wire ps2_byte_en,
    output reg enter_press
);
    reg got_f0;       // The next byte names a released key.
    reg enter_held;   // Ignore repeated Enter bytes until Enter is released.

    always @(posedge clk) begin
        if (reset) begin
            got_f0 <= 1'b0;
            enter_held <= 1'b0;
            enter_press <= 1'b0;
        end
        else begin
            // A pulse lasts only one clock unless new logic raises it again.
            enter_press <= 1'b0;

            if (ps2_byte_en) begin
                if (ps2_byte == 8'hF0) begin
                    got_f0 <= 1'b1;
            end
            else if (got_f0) begin
                got_f0 <= 1'b0;
                if (ps2_byte == 8'h5A) begin
                    enter_held <= 1'b0;
                    end
            end
            else if ((ps2_byte == 8'h5A) && !enter_held) begin
                enter_held <= 1'b1;
                enter_press <= 1'b1;
            end
            end

        end
    end
endmodule
