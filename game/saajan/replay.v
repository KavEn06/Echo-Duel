`timescale 1ns/1ps
// Replay: plays the stored melody, each note for a fixed time with a gap between
module replay #(
    parameter NOTE_TICKS = 25_000_000, // note playing duration: 0.5 s at 50 MHz
    parameter GAP_TICKS = 12_500_000 // silence gap before each note: 0.25 s
)(
    input wire clk, // 50 MHz clock
    input wire reset, // 1 = reset
    input wire replay_enable, // 1 while game is in replay from game FSM
    input wire [4:0] length, // how many notes are stored
    input wire [1:0] mem_note, // note stored at read_addr (from memory)
    output wire [3:0] read_addr, // which slot to read, 0-15
    output wire [1:0] play_note, // note being replayed
    output wire play_on, // 1 = sound the note now
    output wire replay_done // 1 = whole melody played (goes to game FSM)
);
    localparam WAIT = 2'd0, GAP = 2'd1, PLAY = 2'd2, DONE = 2'd3; // state names in decimal
    reg [1:0] state; //which state out of WAIT, GAP, PLAY, and DONE
    reg [31:0] count; // counts ticks in GAP and PLAY (checks if 0.25s has past for GAP and 0.5s for PLAY)
    reg [3:0] index; // which note we are on, 0-15

    always @(posedge clk) begin
        if (reset) begin
            state <= WAIT;
            count <= 0;
            index <= 0;
        end
        else begin
            case (state)
                // Wait for the game to enter REPLAY state
                WAIT: begin
                    count <= 0;
                    index <= 0;
                    if (replay_enable) state <= GAP; //if replay state selected
                end
                // Silence for 0.25s using count, then play the note
                GAP: begin
                    if (count == GAP_TICKS - 1) begin //if gap over
                        count <= 0;
                        state <= PLAY;
                    end
                    else count <= count + 1; //if gap is not over
                end
                // Play the note, then go to next note or finish
                PLAY: begin
                    if (count == NOTE_TICKS - 1) begin //if play is over
                        count <= 0;
                        if (index == length - 1) state <= DONE; // last note played
                        else begin
                            index <= index + 1; // next note
                            state <= GAP; //move to gap state
                        end
                    end // if note not fully played for 0.5s
                    else count <= count + 1;
                end
                // Tell the FSM we are done, wait until it leaves REPLAY
                DONE: if (!replay_enable) state <= WAIT;
            endcase
        end
    end

    assign read_addr = index; //slot in memory for note to be played 
    assign play_note = mem_note; // note in the slot we are reading
    assign play_on = (state == PLAY); // 1 = sound the note (only in PLAY, silent in WAIT/GAP/DONE)
    assign replay_done = (state == DONE); // 1 = all notes played, go to MATCH
endmodule
