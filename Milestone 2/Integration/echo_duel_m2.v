`timescale 1ns/1ps //simulation time units for ModelSim)

// Milestone 1: Connect keyboard to speaker and screen: key press -> sound + screen
// Milestone 2: full round: record (P1) -> replay -> match (P2) -> result
module echo_duel_m2 #(
    parameter NOTE_TICKS = 25_000_000, //  replay note length (0.5 s)
    parameter GAP_TICKS = 12_500_000 // replay gap (0.25 s)
)(
    input wire CLOCK_50, //50 MHz clock
    input wire [2:0] KEY, // KEY[0] = reset button, KEY[1] = start, KEY[2] = finish recording
    inout wire PS2_CLK, PS2_DAT, // keyboard wires (clock + data)
    input wire AUD_ADCDAT, // audio chip: mic data in (not used)
    inout wire AUD_BCLK, AUD_ADCLRCK, AUD_DACLRCK, // audio chip: timing wires
    output wire AUD_XCK, AUD_DACDAT, // audio chip: its clock + sound data out
    output wire FPGA_I2C_SCLK, // audio chip setup: clock
    inout wire FPGA_I2C_SDAT, // audio chip setup: data
    output wire [9:0] LEDR, // LEDs
    output wire [7:0] VGA_R, VGA_G, VGA_B, // monitor: red, green, blue colour 8 bit colour
    output wire VGA_CLK, VGA_HS, VGA_VS, VGA_BLANK_N, VGA_SYNC_N // monitor: timing wires
);
    wire reset = ~KEY[0]; // reset = 1 when pressed
    wire start = ~KEY[1]; // start = 1 when pressed
    wire finish_button = ~KEY[2]; // finish = 1 when pressed

    // Keyboard bits -> one byte (Provided by Course)
    wire [7:0] ps2_byte; // byte from keyboard
    wire ps2_byte_en; // (1->new entry, 0->no new entry)
    PS2_Controller ps2 (
        .CLOCK_50(CLOCK_50), .reset(reset), // clock + reset
        .the_command(8'h00), .send_command(1'b0), // never send to keyboard (so kept at 0)
        .PS2_CLK(PS2_CLK), .PS2_DAT(PS2_DAT), // keyboard wires
        .command_was_sent(), .error_communication_timed_out(), // only used when sending to keyboard not needed
        .received_data(ps2_byte), .received_data_en(ps2_byte_en) //key byte + flag->new byte just arrived
    );

    // Byte -> note (decodes what note the byte from keyboard is) (Saajan)
    wire [1:0] note_id; // which note (0: A=H, 1: S=J, 2: D=K, 3: F=L)
    wire player; // 0 = ASDF, 1 = HJKL
    wire note_on; // 1 while a note key is held (which key = note_id)
    wire note_press; // 1 for a new key press

    // instantiation of decoder to get: keyboard byte -> note, player, note_on
    note_decoder decoder (
        .clk(CLOCK_50), .reset(reset), // clock + reset
        .ps2_byte(ps2_byte), .ps2_byte_en(ps2_byte_en), // in: byte from keyboard
        .note_id(note_id), .player(player), .note_on(note_on), // out: note info
        .note_press(note_press) // out: new press pulse
    );

    // Game state wires
    wire [2:0] game_state; // 0 IDLE, 1 RECORD, 2 REPLAY, 3 MATCH, 4 RESULT
    wire record_enable, replay_enable, match_enable; // 1 in that phase (from FSM)
    wire full, sequence_nonempty, replay_done, match_done;

    // Record / replay / match (Saajan)
    wire [1:0] play_note; // note being replayed
    wire play_on; // 1 = replay note sounding
    wire [4:0] length, entered; // notes recorded, notes P2 has played
    wire correct, wrong; // 1-tick pulses -> Kavin's score counter
	 
	 //instantation of saajan_milestone 2 for record->replay->match sequence
    saajan_milestone2 #(.NOTE_TICKS(NOTE_TICKS), .GAP_TICKS(GAP_TICKS)) saajan (
        .clk(CLOCK_50), .reset(reset), .start(start), // clock, reset, start button
        .record_enable(record_enable), .replay_enable(replay_enable), .match_enable(match_enable), // from FSM
        .note_press(note_press), .player(player), .note_id(note_id), // key presses
        .full(full), .sequence_nonempty(sequence_nonempty), // to FSM
        .replay_done(replay_done), .match_done(match_done), // to FSM
        .play_note(play_note), .play_on(play_on), // replay sound
        .length(length), .entered(entered), .correct(correct), .wrong(wrong) // to score/display
    );

    //Mux: in REPLAY the stored melody drives sound + screen as Player 1, otherwise live keys
    wire [1:0] show_note = replay_enable ? play_note : note_id; // which note
    wire show_player = replay_enable ? 1'b0 : player; // which player
    wire show_on = replay_enable ? play_on : note_on; // sound on/off

    // Note -> sound (Saajan)
    wire [31:0] sample; // sound value goes up and down = sound wave
    tone_gen tone (
        .clk(CLOCK_50), .reset(reset), // clock + reset
        //show_note/show_on instead of note_id/note_on, so replay can play too
        .note_id(show_note), .note_on(show_on), // note_id->which note, note_on->play or not
        .sample(sample) // output number -> sound value
    );

    // Sound output value -> speaker (Provided by Course)
    wire audio_out_allowed; //1 = controller has room for another sound value
    Audio_Controller audio (
        .CLOCK_50(CLOCK_50), .reset(reset), // clock + reset
        .clear_audio_in_memory(1'b0), .read_audio_in(1'b0), // no mic needed
        .clear_audio_out_memory(1'b0), // never clear
        .left_channel_audio_out(sample), .right_channel_audio_out(sample), //output same sound in both speakers
        .write_audio_out(audio_out_allowed), // write sound value when allowed
        .AUD_ADCDAT(AUD_ADCDAT), .AUD_BCLK(AUD_BCLK), // audio chip wires
        .AUD_ADCLRCK(AUD_ADCLRCK), .AUD_DACLRCK(AUD_DACLRCK), // audio chip wires
        .audio_in_available(), .left_channel_audio_in(), .right_channel_audio_in(), // mic outputs not needed
        .audio_out_allowed(audio_out_allowed), // out: 1 = room for another sound value
        .AUD_XCK(AUD_XCK), .AUD_DACDAT(AUD_DACDAT) // audio chip wires
    );

    // Audio chip setup, turns the audio chip on at start (Provided by Course)
    avconf #(.USE_MIC_INPUT(1)) avc (
        .FPGA_I2C_SCLK(FPGA_I2C_SCLK), .FPGA_I2C_SDAT(FPGA_I2C_SDAT), // setup wires to audio chip
        .CLOCK_50(CLOCK_50), .reset(reset) // clock + reset
    );

    // Screen: 2 groups of 4 keys (ASDF, HJKL), held key turns green (Kavin)
    kavin_milestone1 kavin (
        .CLOCK_50(CLOCK_50), .reset(reset), // clock + reset
        .start(start), .finish_record(finish_button || full), // (new) start button; finish button or memory full ends recording
        .sequence_nonempty(sequence_nonempty), .replay_done(replay_done), .match_done(match_done), // (new) from Saajan's part
        .note_id(show_note), .active_player(show_player), .note_active(show_on), // which key, which player, held ((new) from mux)
        .game_state(game_state), .record_enable(record_enable), .replay_enable(replay_enable), .match_enable(match_enable), // (new) phase out
        .VGA_R(VGA_R), .VGA_G(VGA_G), .VGA_B(VGA_B), // monitor colour
        .VGA_CLK(VGA_CLK), .VGA_HS(VGA_HS), .VGA_VS(VGA_VS), // monitor timing
        .VGA_BLANK_N(VGA_BLANK_N), .VGA_SYNC_N(VGA_SYNC_N) // monitor timing
    );

    // LEDs used to test without a monitor
    // (new) show_on/show_note so LEDs also light during replay
    assign LEDR[0] = show_on && show_note == 0; // A or H held
    assign LEDR[1] = show_on && show_note == 1; // S or J held
    assign LEDR[2] = show_on && show_note == 2; // D or K held
    assign LEDR[3] = show_on && show_note == 3; // F or L held
    assign LEDR[8:4] = match_enable ? entered : length; // (new) progress: notes recorded, then notes P2 played
    assign LEDR[9] = show_player; //0=player 1, 1 = player 2
endmodule
