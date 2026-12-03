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
    // final: mode, Simon result and independent rhythm feedback.
    input wire simon_mode, game_over, win,
    input wire [1:0] timing_status,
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
    localparam RESULT     = 3'd4, READY = 3'd5;
    // Hold one snapshot of the scene for a complete screen drawing.
    reg [2:0] saved_state;
    reg saved_simon, saved_game_over, saved_win;
    reg [1:0] saved_timing;
    reg [14:0] text_pixels;
    wire [6:0] prompt_y = (saved_state == READY) ? 7'd54 : 7'd62;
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

    // final: same small pixel font as the existing key labels.
    function [14:0] text_label;
        input [7:0] character;
        begin
            case (character)
                "A": text_label = 15'b010_101_111_101_101;
                "C": text_label = 15'b111_100_100_100_111;
                "H": text_label = 15'b101_101_111_101_101;
                "K": text_label = 15'b101_101_110_101_101;
                ":": text_label = 15'b000_010_000_010_000;
                "D": text_label = 15'b110_101_101_101_110;
                "E": text_label = 15'b111_100_111_100_111;
                "G": text_label = 15'b111_100_101_101_111;
                "I": text_label = 15'b111_010_010_010_111;
                "L": text_label = 15'b100_100_100_100_111;
                "M": text_label = 15'b101_111_111_101_101;
                "N": text_label = 15'b101_111_111_111_101;
                "O": text_label = 15'b111_101_101_101_111;
                "P": text_label = 15'b110_101_110_100_100;
                "R": text_label = 15'b110_101_110_101_101;
                "S": text_label = 15'b111_100_111_001_111;
                "T": text_label = 15'b111_010_010_010_010;
                "U": text_label = 15'b101_101_101_101_111;
                "V": text_label = 15'b101_101_101_101_010;
                "W": text_label = 15'b101_101_111_111_101;
                "Y": text_label = 15'b101_101_010_010_010;
                default: text_label = 15'd0; // space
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
        text_pixels = 15'd0;
        // The rectangle near the top changes colour with the game phase.
        if (x >= 4 && x < 156 && y >= 6 && y < 16) begin
            case (saved_state)
                0: color = 9'b010_011_110; // IDLE: blue
                1: color = 9'b110_010_010; // RECORD: red
                2: color = 9'b111_101_010; // REPLAY: yellow
                3: color = GREEN;         // MATCH: green
                5: color = 9'b010_110_110; // READY: cyan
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
        // ENTER is centred at READY and on the finished result screen.
        if (saved_state == READY || (saved_state == RESULT &&
            (!saved_simon || saved_game_over || saved_win))) begin
            // Draw E N T E R at prompt_y (54 in READY, 62 in RESULT).
            prompt_pixels = prompt_label(2'd0);
            if (x >= 68 && x < 71 && y >= prompt_y && y < prompt_y + 5) begin
                if (prompt_pixels[14 - (3 * (y - prompt_y) + (x - 68))])
                    color = WHITE;
            end
            // N at x=73.
            prompt_pixels = prompt_label(2'd1);
            if (x >= 73 && x < 76 && y >= prompt_y && y < prompt_y + 5) begin
                if (prompt_pixels[14 - (3 * (y - prompt_y) + (x - 73))])
                    color = WHITE;
            end

            // T at x=78.
            prompt_pixels = prompt_label(2'd2);
            if (x >= 78 && x < 81 && y >= prompt_y && y < prompt_y + 5) begin
                if (prompt_pixels[14 - (3 * (y - prompt_y) + (x - 78))])
                    color = WHITE;
            end

            // Second E at x=83.
            prompt_pixels = prompt_label(2'd0);
            if (x >= 83 && x < 86 && y >= prompt_y && y < prompt_y + 5) begin
                if (prompt_pixels[14 - (3 * (y - prompt_y) + (x - 83))])
                    color = WHITE;
            end

            // R at x=88.
            prompt_pixels = prompt_label(2'd3);
            if (x >= 88 && x < 91 && y >= prompt_y && y < prompt_y + 5) begin
                if (prompt_pixels[14 - (3 * (y - prompt_y) + (x - 88))])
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

        // final: melody length and Player 2 attempts, shown as LEN nn P2 nn.
        if (1'b1 && x >= 56 && x < 103 && y >= 39 && y < 44) begin
            case ((x - 56) / 4)
                0: text_pixels = text_label("L");
                1: text_pixels = text_label("E");
                2: text_pixels = text_label("N");
                4: text_pixels = digit_label(saved_sequence_length / 16'd10);
                5: text_pixels = digit_label(saved_sequence_length % 16'd10);
                7: text_pixels = text_label("P");
                8: text_pixels = digit_label(4'd2);
                10: text_pixels = digit_label(saved_progress / 16'd10);
                11: text_pixels = digit_label(saved_progress % 16'd10);
                default: text_pixels = 15'd0;
            endcase
            if ((x - 56) % 4 < 3) begin
                if (text_pixels[14 - (3 * (y - 39) + (x - 56) % 4)])
                    color = WHITE;
            end
        end

        // final: saved_simon
        if (saved_simon && x >= 64 && x < 95 && y >= 46 && y < 51) begin
            case ((x - 64) / 4)
                0: text_pixels = text_label("R");
                1: text_pixels = text_label("O");
                2: text_pixels = text_label("U");
                3: text_pixels = text_label("N");
                4: text_pixels = text_label("D");
                6: text_pixels = digit_label(saved_sequence_length / 16'd10);
                7: text_pixels = digit_label(saved_sequence_length % 16'd10);
                default: text_pixels = 15'd0;
            endcase
            if ((x - 64) % 4 < 3) begin
                if (text_pixels[14 - (3 * (y - 46) + (x - 64) % 4)])
                    color = WHITE;
            end
        end

        // final: saved_state == READY
        if (saved_state == READY && x >= 70 && x < 89 && y >= 46 && y < 51) begin
            case ((x - 70) / 4)
                0: text_pixels = text_label("R");
                1: text_pixels = text_label("E");
                2: text_pixels = text_label("A");
                3: text_pixels = text_label("D");
                4: text_pixels = text_label("Y");
                default: text_pixels = 15'd0;
            endcase
            if ((x - 70) % 4 < 3) begin
                if (text_pixels[14 - (3 * (y - 46) + (x - 70) % 4)])
                    color = WHITE;
            end
        end

        // final: saved_simon && saved_game_over
        if (saved_simon && saved_game_over && x >= 62 && x < 97 && y >= 54 && y < 59) begin
            case ((x - 62) / 4)
                0: text_pixels = text_label("G");
                1: text_pixels = text_label("A");
                2: text_pixels = text_label("M");
                3: text_pixels = text_label("E");
                5: text_pixels = text_label("O");
                6: text_pixels = text_label("V");
                7: text_pixels = text_label("E");
                8: text_pixels = text_label("R");
                default: text_pixels = 15'd0;
            endcase
            if ((x - 62) % 4 < 3) begin
                if (text_pixels[14 - (3 * (y - 54) + (x - 62) % 4)])
                    color = WHITE;
            end
        end

        // final: saved_simon && saved_win
        if (saved_simon && saved_win && x >= 74 && x < 85 && y >= 54 && y < 59) begin
            case ((x - 74) / 4)
                0: text_pixels = text_label("W");
                1: text_pixels = text_label("I");
                2: text_pixels = text_label("N");
                default: text_pixels = 15'd0;
            endcase
            if ((x - 74) % 4 < 3) begin
                if (text_pixels[14 - (3 * (y - 54) + (x - 74) % 4)])
                    color = WHITE;
            end
        end

        // final: saved_state == RESULT && !saved_simon
        if (saved_state == RESULT && !saved_simon && x >= 68 && x < 91 && y >= 54 && y < 59) begin
            case ((x - 68) / 4)
                0: text_pixels = text_label("R");
                1: text_pixels = text_label("E");
                2: text_pixels = text_label("S");
                3: text_pixels = text_label("U");
                4: text_pixels = text_label("L");
                5: text_pixels = text_label("T");
                default: text_pixels = 15'd0;
            endcase
            if ((x - 68) % 4 < 3) begin
                if (text_pixels[14 - (3 * (y - 54) + (x - 68) % 4)])
                    color = WHITE;
            end
        end

        // final: !saved_simon && (saved_state == 3 || saved_state == RESULT) && saved_timing == 2'd0
        if (!saved_simon && (saved_state == 3 || saved_state == RESULT) && saved_timing == 2'd0 && x >= 64 && x < 95 && y >= 18 && y < 23) begin
            case ((x - 64) / 4)
                0: text_pixels = text_label("T");
                1: text_pixels = text_label("I");
                2: text_pixels = text_label("M");
                3: text_pixels = text_label("I");
                4: text_pixels = text_label("N");
                5: text_pixels = text_label("G");
                7: text_pixels = 15'b000_000_111_000_000;
                default: text_pixels = 15'd0;
            endcase
            if ((x - 64) % 4 < 3) begin
                if (text_pixels[14 - (3 * (y - 18) + (x - 64) % 4)])
                    color = WHITE;
            end
        end

        // final: !saved_simon && (saved_state == 3 || saved_state == RESULT) && saved_timing == 2'd1
        if (!saved_simon && (saved_state == 3 || saved_state == RESULT) && saved_timing == 2'd1 && x >= 66 && x < 93 && y >= 18 && y < 23) begin
            case ((x - 66) / 4)
                0: text_pixels = text_label("O");
                1: text_pixels = text_label("N");
                3: text_pixels = text_label("T");
                4: text_pixels = text_label("I");
                5: text_pixels = text_label("M");
                6: text_pixels = text_label("E");
                default: text_pixels = 15'd0;
            endcase
            if ((x - 66) % 4 < 3) begin
                if (text_pixels[14 - (3 * (y - 18) + (x - 66) % 4)])
                    color = WHITE;
            end
        end

        // final: !saved_simon && (saved_state == 3 || saved_state == RESULT) && saved_timing == 2'd2
        if (!saved_simon && (saved_state == 3 || saved_state == RESULT) && saved_timing == 2'd2 && x >= 70 && x < 89 && y >= 18 && y < 23) begin
            case ((x - 70) / 4)
                0: text_pixels = text_label("E");
                1: text_pixels = text_label("A");
                2: text_pixels = text_label("R");
                3: text_pixels = text_label("L");
                4: text_pixels = text_label("Y");
                default: text_pixels = 15'd0;
            endcase
            if ((x - 70) % 4 < 3) begin
                if (text_pixels[14 - (3 * (y - 18) + (x - 70) % 4)])
                    color = WHITE;
            end
        end

        // final: !saved_simon && (saved_state == 3 || saved_state == RESULT) && saved_timing == 2'd3
        if (!saved_simon && (saved_state == 3 || saved_state == RESULT) && saved_timing == 2'd3 && x >= 72 && x < 87 && y >= 18 && y < 23) begin
            case ((x - 72) / 4)
                0: text_pixels = text_label("L");
                1: text_pixels = text_label("A");
                2: text_pixels = text_label("T");
                3: text_pixels = text_label("E");
                default: text_pixels = 15'd0;
            endcase
            if ((x - 72) % 4 < 3) begin
                if (text_pixels[14 - (3 * (y - 18) + (x - 72) % 4)])
                    color = WHITE;
            end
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
        // final: a text-only menu uses the existing IDLE state and mode buttons.
        // It covers the game HUD/keys until Enter starts a round.
        if (saved_state == 0) begin
            color = BACKGROUND;
            text_pixels = 15'd0;
            if (1'b1 && x >= 45 && x < 115 && y >= 16 && y < 26) begin
                case ((x - 45) / 8)
                    0: text_pixels = text_label("E");
                    1: text_pixels = text_label("C");
                    2: text_pixels = text_label("H");
                    3: text_pixels = text_label("O");
                    5: text_pixels = text_label("D");
                    6: text_pixels = text_label("U");
                    7: text_pixels = text_label("E");
                    8: text_pixels = text_label("L");
                    default: text_pixels = 15'd0;
                endcase
                if ((x - 45) % 8 < 6) begin
                    if (text_pixels[14 - (3 * ((y - 16) / 2) + ((x - 45) % 8) / 2)])
                        color = GREEN;
                end
            end
            if (1'b1 && x >= 30 && x < 129 && y >= 44 && y < 49) begin
                case ((x - 30) / 4)
                    0: text_pixels = text_label("K");
                    1: text_pixels = text_label("E");
                    2: text_pixels = text_label("Y");
                    3: text_pixels = digit_label(4'd1);
                    4: text_pixels = text_label(":");
                    6: text_pixels = text_label("S");
                    7: text_pixels = text_label("I");
                    8: text_pixels = text_label("M");
                    9: text_pixels = text_label("O");
                    10: text_pixels = text_label("N");
                    13: text_pixels = text_label("K");
                    14: text_pixels = text_label("E");
                    15: text_pixels = text_label("Y");
                    16: text_pixels = digit_label(4'd2);
                    17: text_pixels = text_label(":");
                    19: text_pixels = text_label("N");
                    20: text_pixels = text_label("O");
                    21: text_pixels = text_label("R");
                    22: text_pixels = text_label("M");
                    23: text_pixels = text_label("A");
                    24: text_pixels = text_label("L");
                    default: text_pixels = 15'd0;
                endcase
                if ((x - 30) % 4 < 3) begin
                    if (text_pixels[14 - (3 * ((y - 44) / 1) + ((x - 30) % 4) / 1)])
                        color = WHITE;
                end
            end
            if (!saved_simon && x >= 56 && x < 103 && y >= 62 && y < 67) begin
                case ((x - 56) / 4)
                    0: text_pixels = text_label("M");
                    1: text_pixels = text_label("O");
                    2: text_pixels = text_label("D");
                    3: text_pixels = text_label("E");
                    4: text_pixels = text_label(":");
                    6: text_pixels = text_label("N");
                    7: text_pixels = text_label("O");
                    8: text_pixels = text_label("R");
                    9: text_pixels = text_label("M");
                    10: text_pixels = text_label("A");
                    11: text_pixels = text_label("L");
                    default: text_pixels = 15'd0;
                endcase
                if ((x - 56) % 4 < 3) begin
                    if (text_pixels[14 - (3 * ((y - 62) / 1) + ((x - 56) % 4) / 1)])
                        color = GREEN;
                end
            end
            if (saved_simon && x >= 58 && x < 101 && y >= 62 && y < 67) begin
                case ((x - 58) / 4)
                    0: text_pixels = text_label("M");
                    1: text_pixels = text_label("O");
                    2: text_pixels = text_label("D");
                    3: text_pixels = text_label("E");
                    4: text_pixels = text_label(":");
                    6: text_pixels = text_label("S");
                    7: text_pixels = text_label("I");
                    8: text_pixels = text_label("M");
                    9: text_pixels = text_label("O");
                    10: text_pixels = text_label("N");
                    default: text_pixels = 15'd0;
                endcase
                if ((x - 58) % 4 < 3) begin
                    if (text_pixels[14 - (3 * ((y - 62) / 1) + ((x - 58) % 4) / 1)])
                        color = GREEN;
                end
            end
            if (1'b1 && x >= 52 && x < 107 && y >= 82 && y < 87) begin
                case ((x - 52) / 4)
                    0: text_pixels = text_label("E");
                    1: text_pixels = text_label("N");
                    2: text_pixels = text_label("T");
                    3: text_pixels = text_label("E");
                    4: text_pixels = text_label("R");
                    6: text_pixels = text_label("T");
                    7: text_pixels = text_label("O");
                    9: text_pixels = text_label("S");
                    10: text_pixels = text_label("T");
                    11: text_pixels = text_label("A");
                    12: text_pixels = text_label("R");
                    13: text_pixels = text_label("T");
                    default: text_pixels = 15'd0;
                endcase
                if ((x - 52) % 4 < 3) begin
                    if (text_pixels[14 - (3 * ((y - 82) / 1) + ((x - 52) % 4) / 1)])
                        color = WHITE;
                end
            end
            if (1'b1 && x >= 58 && x < 101 && y >= 98 && y < 103) begin
                case ((x - 58) / 4)
                    0: text_pixels = text_label("K");
                    1: text_pixels = text_label("E");
                    2: text_pixels = text_label("Y");
                    3: text_pixels = digit_label(4'd0);
                    4: text_pixels = text_label(":");
                    6: text_pixels = text_label("R");
                    7: text_pixels = text_label("E");
                    8: text_pixels = text_label("S");
                    9: text_pixels = text_label("E");
                    10: text_pixels = text_label("T");
                    default: text_pixels = 15'd0;
                endcase
                if ((x - 58) % 4 < 3) begin
                    if (text_pixels[14 - (3 * ((y - 98) / 1) + ((x - 58) % 4) / 1)])
                        color = WHITE;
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
            saved_simon <= 0;
            saved_game_over <= 0;
            saved_win <= 0;
            saved_timing <= 0;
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
            saved_simon <= simon_mode;
            saved_game_over <= game_over;
            saved_win <= win;
            saved_timing <= timing_status;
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
