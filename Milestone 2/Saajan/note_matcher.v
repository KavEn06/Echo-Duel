`timescale 1ns/1ps
// Matcher: checks each Player 2 note against the next stored note
module note_matcher (
    input wire clk, // 50 MHz clock
    input wire reset, // 1 = reset
    input wire match_enable, // 1 while game is in MATCH from game FSM
    input wire note_press, // 1 for a new key press 
    input wire player, // 0 = player 1, 1 = player 2
    input wire [1:0] note_id, // note that was pressed (00, 01, 10, 11)
    input wire [4:0] length, // how many notes are stored
    input wire [1:0] expected, // stored note at read_addr from memory
    output wire [3:0] read_addr, // which slot to compare with, 0-15
    output reg [4:0] entered, // how many notes Player 2 has played (progress)
    output reg correct, // 1 for note was right
    output reg wrong, // 1 for note was wrong
    output reg match_done // 1 for Player 2 played all notes
);
    always @(posedge clk) begin
        correct <= 0; //default 
        wrong <= 0;
        match_done <= 0;

        if (reset || !match_enable)
            entered <= 0; // start from the first note every time MATCH begins
        else if (note_press && player == 1 && entered < length) begin // when note pressed, player 2 is active and progress is not at end
            if (note_id == expected) correct <= 1; //correct note played
            else wrong <= 1; // wrong note played
            entered <= entered + 1; // move to the next stored note
            if (entered == length - 1) match_done <= 1; // last note
        end
    end

    assign read_addr = entered[3:0]; // compare with player 1's stored repective slot 
endmodule
