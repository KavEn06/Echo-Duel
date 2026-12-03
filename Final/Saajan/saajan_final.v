`timescale 1ns/1ps
// Milestone 2 Saajan: record -> memory -> replay -> match
// Final: (final) Simon mode can write the memory instead of Player 1
module saajan_final #(
    parameter NOTE_TICKS = 25_000_000, // replay note length (0.5 s)
    parameter GAP_TICKS = 12_500_000 // replay gap (0.25 s)
)(
    input wire clk, // 50 MHz clock
    input wire reset, // 1 = reset
    input wire start, // 1 = start button held (KEY[1])
    input wire record_enable, // 1 in RECORD
    input wire replay_enable, // 1 in REPLAY
    input wire match_enable, // 1 in MATCH
    input wire note_press, // 1 for a new key press
    input wire player, // 0 = player 1, 1 = player 2
    input wire [1:0] note_id, // note pressed
    input wire simon_mode, // (final) 1 = Simon mode: Simon writes the memory, not Player 1
    input wire simon_write, // (final) pulse from simon_ctrl: write 1 note
    input wire [1:0] simon_note, // (final) random note from lfsr
    output wire full, // 1 = 16 notes stored end recording
    output wire sequence_nonempty, // 1 = at least one note stored
    output wire replay_done, // 1 = melody finished replaying
    output wire match_done, // 1 = Player 2 played every note
    output wire [1:0] play_note, // note being replayed
    output wire play_on, // 1 = replay note is sounding
    output wire [4:0] length, // notes recorded so far
    output wire [4:0] entered, // notes Player 2 has played so far
    output wire correct, // 1 for one clock: right note
    output wire wrong // 1 for one clock: wrong note
);
    // Record: store Player 1 press while in RECORD state
    // Simon mode: Simon's write pulse and random note instead
	 // USing mux to decide who writes to memory
    wire write_en = simon_mode ? simon_write : (record_enable && note_press && (player == 0)); //if simon mode on, simon writes a melody, if normal mode on, player 1 writes melody
    wire [1:0] write_note = simon_mode ? simon_note : note_id; // which note is stored: simon mode->simon generated note, normal mode-> player 1 input

	 
    // Clear memory when start is pressed in IDLE or RESULT states (new round)
    wire clear = start && !record_enable && !replay_enable && !match_enable;

    wire [3:0] replay_addr, match_addr; // slot each part wants to read
    wire [1:0] mem_note; // note read from memory (shared by replay and matcher)

    // Mux to pick replay or match mode: if replay_enable = 1 selects replay_addr, if not match_addr
    wire [3:0] read_addr = replay_enable ? replay_addr : match_addr;

	 //instantiation of seq memory to record player 1
    seq_memory memory (
        .clk(clk), .reset(reset), .clear(clear), // clock, reset, empty memory
        .write_en(write_en), .note_in(write_note), // store pressed note
        .addr(read_addr), .note_out(mem_note), // read: slot picked by the mux
        .length(length), .full(full), .nonempty(sequence_nonempty) // how full
    );
	
	 //instantiation of replay: replays player 1 melody
    replay #(.NOTE_TICKS(NOTE_TICKS), .GAP_TICKS(GAP_TICKS)) player_back (
        .clk(clk), .reset(reset), .replay_enable(replay_enable), // clock, reset, start
        .length(length), .mem_note(mem_note), .read_addr(replay_addr), // memory
        .play_note(play_note), .play_on(play_on), .replay_done(replay_done) // out
    );
	 
	 //instantiation of note matcher: player 2 enters a melody to match player 1
    note_matcher matcher (
        .clk(clk), .reset(reset), .match_enable(match_enable), // clock, reset, start
        .note_press(note_press), .player(player), .note_id(note_id), // P2 key press
        .length(length), .expected(mem_note), .read_addr(match_addr), // memory
        .entered(entered), .correct(correct), .wrong(wrong), .match_done(match_done) // out
    );
endmodule
