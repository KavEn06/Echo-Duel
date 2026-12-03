`timescale 1ns/1ps

// Right/Wrong pulse produces short ding/buzz
module feedback_tone #(
    parameter CLK_HZ = 50_000_000 // clock speed
)(
    input wire clk, // 50 MHz clock
    input wire reset, // 1 = reset
    input wire correct, // from note_matcher: P2 note right
    input wire wrong, // from note_matcher: P2 note wrong
    output reg active, // 1 if feedback sound playing
    output reg [31:0] sample // sound value sent to the speaker
);
    localparam DING_TICKS = (CLK_HZ / 20) * 3; // ding length of 0.15 s
    localparam BUZZ_TICKS = (CLK_HZ / 10) * 3; // buzz length of 0.3 s

    reg is_wrong; // 1 = buzz (wrong key), 0 = ding (correct key)

    // half = clock speed / (2 x frequency), same as tone_gen
    reg [31:0] half; //half of period (Sound = 0.5 x High + 0.5 x low)
	 
    always @(*) begin
    if (is_wrong) half = CLK_HZ / (2 * 110); // buzz: 110 Hz, low sound = wrong
    else half = CLK_HZ / (2 * 523); // ding: 523 Hz , high pitch = correct
	end

    reg [31:0] timer; // ticks left in the sound
    reg [31:0] count; // counts clock ticks
    reg wave; // 1 = high, 0 = low

    always @(posedge clk) begin
        if (reset) begin
            active <= 0;
            is_wrong <= 0;
            timer <= 0;
            count <= 0;
            wave <= 0;
        end
		  
        else if (correct) begin // start ding
            active <= 1; // sound on
				is_wrong <= 0; // correct
				timer <= DING_TICKS; // duration of ding (0.15s)
				count <= 0; // restart wave counter (for sound)
				wave <= 0; //start wave low

        end
		  
        else if (wrong) begin // start buzz
            active <= 1; //Sound on
				is_wrong <= 1; // incorrect
				timer <= BUZZ_TICKS; //duration of buzz (0.3s)
				count <= 0; // restart wave counter (for sound)
				wave <= 0; // start wave low
        end
		  
        else if (active) begin
         if (timer == 1) active <= 0; // last tick -> stop
			
		timer <= timer - 1; // decrement timer

         if (count >= half - 1) begin
			count <= 0; //reset count to get to next half
			wave  <= ~wave; //flip wave 
			end	
		  
			else count <= count + 1; // increment count
		end
	end

    // Wave -> sound value
    always @(*) begin
        if (active == 0) sample = 0; //no sound
		  else if (wave) sample = 10000000; //high part of wave
		  else sample = -10000000; //low part of wave
    end
endmodule
