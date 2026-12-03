`timescale 1ns/1ps

// Random note generator -> 16-bit LFSR, shifts every clock, note is output as one random note is generated every tick
module lfsr (
    input wire clk, // 50 MHz clock
    input wire reset, // 1 = reset
    output reg [15:0] value, // current LFSR bits
    output wire [1:0] note // random note 0-3 (C, D, E, F)
);
    wire new_bit = value[15] ^ value[13] ^ value[12] ^ value[10]; // XOR the 4 tap bits -> the bit that gets added next

    always @(posedge clk) begin
        if (reset) value <= 16'hACE1; // reset: load a non zero start value
        else value <= {value[14:0], new_bit}; // every tick shift left by 1, put the new bit in on the right
    end

    assign note = value[1:0]; // bottom 2 bits of the LFSR = random note 0-3 (C, D, E, F)

endmodule
