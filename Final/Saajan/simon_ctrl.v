`timescale 1ns/1ps

// Simon mode program adds 1 random note per round, then presses finish and next round itself
// ends the game on a mistake (game over) or at 16 notes (win)
module simon_ctrl #(
    parameter PAUSE_TICKS = 150_000_000 // pause between rounds (3 s)
)(
    input wire clk, // 50 MHz clock
    input wire reset, // 1 = reset
    input wire simon_mode, // 1 = Simon mode (SW[0])
    input wire new_game, // 1 = start pressed in IDLE/RESULT
    input wire record_enable, // 1 in RECORD
    input wire result_enable, // 1 in RESULT
    input wire wrong, // wrong note pulse
    input wire [4:0] length, // notes in memory
    output reg simon_write, // pulse: write random note
    output reg simon_finish, // pulse: end RECORD
    output reg simon_next, // pulse: start next round
    output reg game_over, // 1 = player lost
    output reg win // 1 = player got all 16
);
    reg wrote; // 1 = note already written this round
    reg had_wrong; // 1 = mistake made
    reg [31:0] pause; // counts the pause before next round to add a break for player

    always @(posedge clk) begin
        simon_write <= 0; // pulses default to 0
        simon_finish <= 0;
        simon_next <= 0;

        if (reset || !simon_mode || new_game) begin // clear everything
            wrote <= 0;
            had_wrong <= 0;
            game_over <= 0;
            win <= 0;
            pause <= 0;
        end
        else begin
            if (wrong) had_wrong <= 1; // player input is wrong

            // RECORD: write 1 note, then finish
            if (record_enable) begin
                if (!wrote) begin
                    simon_write <= 1; // write the random note
                    wrote <= 1; // wrote already (flag raised)
                end
                else if (!simon_finish) simon_finish <= 1; // end RECORD
            end
            else wrote <= 0; // ready for next round

            // RESULT: game over, win, or next round
            if (result_enable && !game_over && !win) begin
                if (had_wrong) game_over <= 1; // lost
                else if (length == 16) win <= 1; // all notes right
                else if (pause == PAUSE_TICKS - 1) begin // pause done (if no win or lose wait before next round)
                    simon_next <= 1; // next round
                    pause <= 0;
                end
                else pause <= pause + 1; // keep waiting
            end
            else if (!result_enable) pause <= 0;
        end
    end
endmodule
