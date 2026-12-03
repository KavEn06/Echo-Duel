`timescale 1ns/1ps
// Melody memory: stores up to 16 notes in order
module seq_memory (
    input wire clk, // 50 MHz clock
    input wire reset, // 1 = reset
    input wire clear, // 1 = empty the memory
    input wire write_en, // 1 = store note_in at the end
    input wire [1:0] note_in, // note to store, 0-3
    input wire [3:0] addr, // which slot to read, 0-15 (replay or matcher picks it)
    output wire [1:0] note_out, // note stored at addr
    output reg [4:0] length, // how many notes stored, 0-16
    output wire full, // 1 = 16 notes stored (storage is full)
    output wire nonempty // 1 = at least one note stored
);
    reg [1:0] memory [0:15]; // 16 slots for full melody [0:15], each holds 2 bit note [1:0]

    always @(posedge clk) begin
        if (reset || clear)
            length <= 0; // forget the melody (old values stay but are never read)
        else if (write_en && !full) begin
            memory[length[3:0]] <= note_in; //store in next empty slot, only 4 bits of length used: length[3:0] = slot 0-15
            length <= length + 1; // one more note stored add to length
        end
    end

	 // read anytime, no clock needed
    assign note_out = memory[addr]; //note_out is given through slot addr in memory
    assign full = (length == 16);
    assign nonempty = (length != 0);
endmodule
