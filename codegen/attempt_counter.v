`timescale 1ns/1ps
// ============================================================================
// attempt_counter.v  -  4-bit attempt counter 0..8 (Member 2 - Sena)
//
// Cleared to 0 when attempt_clr = 1 (GEN_CODE).
// Incremented when attempt_inc = 1 (SHOW_FEEDBACK), saturating at 8.
// attempt_last is 1 when attempt >= 7 (the current guess in SHOW_FEEDBACK
// is the 8th attempt, before attempt_inc advances it to 8).
// ============================================================================
module attempt_counter (
    input  wire       clk,
    input  wire       rst,
    input  wire       attempt_clr,
    input  wire       attempt_inc,
    output reg  [3:0] attempt,
    output wire       attempt_last
);

    always @(posedge clk) begin
        if (rst || attempt_clr) begin
            attempt <= 4'd0;
        end else if (attempt_inc && (attempt < 4'd8)) begin
            attempt <= attempt + 4'd1;
        end
    end

    assign attempt_last = (attempt >= 4'd7);

endmodule
