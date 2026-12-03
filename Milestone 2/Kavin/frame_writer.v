`timescale 1ns/1ps
// milestone two
// Draw the screen into the course VGA adapter, one pixel per clock.
// Coordinates are directly in the adapter's 160x120 resolution.
module frame_writer (
    // Scene inputs: phase, note, player, and whether a note is sounding.
    input wire clk, reset,
    input wire [2:0] state,
    input wire [1:0] note_id, // 0=C, 1=D, 2=E, 3=F
    input wire active_player, // 0 = Player 1 (ASDF), 1 = Player 2 (HJKL)
    input wire note_active,
    // milestone two
    input wire [15:0] progress,
    input wire [15:0] sequence_length, // Number of notes in the recorded melody.
    input wire [31:0] score,
    // Pixel data sent to the VGA adapter; x=0..159, y=0..119.
    output reg [7:0] x,
    output reg [6:0] y,
    output reg [8:0] color,
    output reg write // High: store this pixel at the next rising clock edge.
);
    // Each group of three bits is one colour channel: RRR_GGG_BBB.
    localparam BACKGROUND = 9'b000_000_001;
    localparam WHITE      = 9'b111_111_111;
    localparam GREEN      = 9'b001_110_011;
    localparam RESULT     = 3'd4;
    // Hold one snapshot of the scene for a complete screen drawing.
    reg [2:0] saved_state;
    // milestone two
    reg [15:0] saved_progress;
    reg [15:0] saved_sequence_length;
    reg [31:0] saved_score;
    reg [3:0] ten_thousands, thousands, hundreds, tens, ones;
    reg [31:0] display_score;
    reg [7:0] filled_width; // Number of green columns in the 144-column bar.
    reg [1:0] saved_note;
    reg saved_player;
    reg saved_active;
    // Loop helpers describe repeated drawing logic, not extra clock cycles.
    integer player, key, left;
    reg [14:0] letter; // Fifteen pixels: three columns by five rows.
    reg [14:0] digit_pixels; // Pixel pattern for the score digit being drawn.
    reg [14:0] prompt_pixels; // Pixel pattern for the restart prompt letter.

    // Tiny 3x5 labels. Each group of three bits is one row, top to bottom.
    // A 1 lights a letter pixel; a 0 leaves the background visible.
    function [14:0] key_label;
        input integer number;
        begin
            case (number)
                0: key_label = 15'b010_101_111_101_101; // A
                1: key_label = 15'b111_100_111_001_111; // S
                2: key_label = 15'b110_101_101_101_110; // D
                3: key_label = 15'b111_100_110_100_100; // F
                4: key_label = 15'b101_101_111_101_101; // H
                5: key_label = 15'b001_001_001_101_010; // J
                6: key_label = 15'b101_101_110_101_101; // K
                7: key_label = 15'b100_100_100_100_111; // L
                default: key_label = 0;
            endcase
        end
    endfunction

    // milestone two
    // Decimal digits as five rows of three pixels.
    function [14:0] digit_label;
        input [3:0] number;
        begin
            case (number)
                4'd0: digit_label = 15'b111_101_101_101_111; // 0
                4'd1: digit_label = 15'b010_010_010_010_010; // 1
                4'd2: digit_label = 15'b111_001_111_100_111; // 2
                4'd3: digit_label = 15'b111_001_111_001_111; // 3
                4'd4: digit_label = 15'b101_101_111_001_001; // 4
                4'd5: digit_label = 15'b111_100_111_001_111; // 5
                4'd6: digit_label = 15'b111_100_111_101_111; // 6
                4'd7: digit_label = 15'b111_001_010_010_010; // 7
                4'd8: digit_label = 15'b111_101_111_101_111; // 8
                4'd9: digit_label = 15'b111_101_111_001_001; // 9
                default: digit_label = 15'b000_000_000_000_000;
            endcase
        end
    endfunction

    // milestone two
    // Letter patterns for the result screen's ENTER restart prompt.
    // Select E twice when drawing E, N, T, E, R.
    function [14:0] prompt_label;
        input [1:0] letter_id;
        begin
            case (letter_id)
                2'd0: prompt_label = 15'b111_100_111_100_111; // E
                2'd1: prompt_label = 15'b101_111_111_111_101; // N
                2'd2: prompt_label = 15'b111_010_010_010_010; // T
                2'd3: prompt_label = 15'b110_101_110_101_101; // R
                default: prompt_label = 15'd0;
            endcase
        end
    endfunction

    // milestone two
    // Move each decimal digit to the ones position, then keep it with % 10.
    always @(*) begin
        // Five digits fit 0..99999. Only the display is capped.
        if (saved_score > 32'd99999)
            display_score = 32'd99999;
        else
            display_score = saved_score;

        ten_thousands = (display_score / 32'd10000) % 32'd10;
        thousands     = (display_score / 32'd1000)  % 32'd10;
        hundreds      = (display_score / 32'd100)   % 32'd10;
        tens          = (display_score / 32'd10)    % 32'd10;
        ones          = display_score % 32'd10;
    end

    // milestone two
    // Fill the progress bar based on notes attempted out of the melody length.
    always @(*) begin
        if (saved_sequence_length == 16'd0) begin
            filled_width = 8'd0;
        end
        else if (saved_progress >= saved_sequence_length) begin
            filled_width = 8'd144;
        end
        else begin
            filled_width = (saved_progress * 32'd144) / saved_sequence_length;
        end
    end

    // 1. Choose the colour of the pixel at (x, y).
    always @(*) begin
        // Start with the background, then draw shapes over it.
        color = BACKGROUND;
        prompt_pixels = 15'd0;
        // The rectangle near the top changes colour with the game phase.
        if (x >= 4 && x < 156 && y >= 6 && y < 16) begin
            case (saved_state)
                0: color = 9'b010_011_110; // IDLE: blue
                1: color = 9'b110_010_010; // RECORD: red
                2: color = 9'b111_101_010; // REPLAY: yellow
                3: color = GREEN;         // MATCH: green
                4: color = 9'b100_011_110; // RESULT: purple
                default: color = 9'b010_010_010;
            endcase
        end

        // milestone two
        if (x >= 8 && x < 152 && y >= 24 && y < 32) begin
            color = WHITE;

            if ((x - 8) < filled_width)
                color = GREEN;
        end

        // milestone two
        // Centre the 23-pixel-wide ENTER prompt at x=68..90 in RESULT.
        if (saved_state == RESULT) begin
            // Draw the first E at (68, 54).
            prompt_pixels = prompt_label(2'd0);
            if (x >= 68 && x < 71 && y >= 54 && y < 59) begin
                if (prompt_pixels[14 - (3 * (y - 54) + (x - 68))])
                    color = WHITE;
            end
            // N at (73, 54).
            prompt_pixels = prompt_label(2'd1);
            if (x >= 73 && x < 76 && y >= 54 && y < 59) begin
                if (prompt_pixels[14 - (3 * (y - 54) + (x - 73))])
                    color = WHITE;
            end

            // T at (78, 54).
            prompt_pixels = prompt_label(2'd2);
            if (x >= 78 && x < 81 && y >= 54 && y < 59) begin
                if (prompt_pixels[14 - (3 * (y - 54) + (x - 78))])
                    color = WHITE;
            end

            // Second E at (83, 54).
            prompt_pixels = prompt_label(2'd0);
            if (x >= 83 && x < 86 && y >= 54 && y < 59) begin
                if (prompt_pixels[14 - (3 * (y - 54) + (x - 83))])
                    color = WHITE;
            end

            // R at (88, 54).
            prompt_pixels = prompt_label(2'd3);
            if (x >= 88 && x < 91 && y >= 54 && y < 59) begin
                if (prompt_pixels[14 - (3 * (y - 54) + (x - 88))])
                    color = WHITE;
            end
        end

        // milestone two
        // Centre the score in the top phase rectangle, at x=68..90 and y=9..13.
        // Ten-thousands: x=68..70.
        digit_pixels = digit_label(ten_thousands);
        if (x >= 68 && x < 71 && y >= 9 && y < 14) begin
            // Convert screen coordinates to the digit's row and column.
            // The top-left pixel is bit 14; the bottom-right is bit 0.
            if (digit_pixels[14 - (3 * (y - 9) + (x - 68))])
                color = WHITE;
        end

        // Thousands: x=73..75.
        digit_pixels = digit_label(thousands);
        if (x >= 73 && x < 76 && y >= 9 && y < 14) begin
            if (digit_pixels[14 - (3 * (y - 9) + (x - 73))])
                color = WHITE;
        end

        // Hundreds: x=78..80.
        digit_pixels = digit_label(hundreds);
        if (x >= 78 && x < 81 && y >= 9 && y < 14) begin
            if (digit_pixels[14 - (3 * (y - 9) + (x - 78))])
                color = WHITE;
        end

        // Tens: x=83..85.
        digit_pixels = digit_label(tens);
        if (x >= 83 && x < 86 && y >= 9 && y < 14) begin
            if (digit_pixels[14 - (3 * (y - 9) + (x - 83))])
                color = WHITE;
        end

        // Ones: x=88..90.
        digit_pixels = digit_label(ones);
        if (x >= 88 && x < 91 && y >= 9 && y < 14) begin
            if (digit_pixels[14 - (3 * (y - 9) + (x - 88))])
                color = WHITE;
        end

        // Two groups of four keys, with a larger gap between players.
        // Both groups play C, D, E, F in left-to-right order.
        // Defaults keep these combinational helpers fully assigned.
        left = 0;
        letter = 0;
        for (player = 0; player < 2; player = player + 1) begin
            for (key = 0; key < 4; key = key + 1) begin
                // Second player starts 80 pixels over; keys are 16 pixels apart.
                left = 8 + 80*player + 16*key;
                // A key is a 14-by-30 rectangle.
                if (x >= left && x < left+14 && y >= 70 && y < 100) begin
                    color = WHITE;
                    // Only the selected player's selected note becomes green.
                    if (saved_active && saved_player == player && saved_note == key)
                        color = GREEN;
                end
                // Letter centred below this key, three pixels wide and five high.
                // Letter numbers 0..3 are ASDF; 4..7 are HJKL.
                letter = key_label(4*player + key);
                if (x >= left+5 && x < left+8 && y >= 104 && y < 109) begin
                    // Convert the letter's row/column into a bit position.
                    if (letter[14 - (3*(y-104) + x-(left+5))]) color = WHITE;
                end
            end
        end
    end

    // 2. Walk left to right, then move down to the next row.
    always @(posedge clk) begin
        if (reset) begin
            // Return to the top-left and stop writes during reset.
            x <= 0;
            y <= 0;
            write <= 0;
            saved_state <= 0;
            // milestone two
            saved_progress <= 16'd0;
            saved_sequence_length <= 16'd0;
            saved_score <= 32'd0;
            saved_note <= 0;
            saved_player <= 0;
            saved_active <= 0;
        end else if (!write) begin
            // Save inputs once so the scene stays consistent for this sweep.
            saved_state <= state;
            // milestone two
            saved_progress <= progress;
            saved_sequence_length <= sequence_length;
            saved_score <= score;
            saved_note <= note_id;
            saved_player <= active_player;
            saved_active <= note_active;
            write <= 1; // Start writing the new screen on the next clock.
        end else if (x < 159) begin
            // Move right by one pixel.
            x <= x + 1'b1;
        end else begin
            // End of row: return left, then advance down.
            x <= 0;
            if (y < 119) y <= y + 1'b1;
            else begin
                // Bottom-right reached: prepare another full-screen sweep.
                y <= 0;
                write <= 0; // Screen complete; save fresh inputs next clock.
            end
        end
    end
endmodule
