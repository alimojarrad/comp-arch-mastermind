`timescale 1ns/1ps
// ============================================================================
// lfsr16.v  -  16-bit maximal-length Fibonacci LFSR (Member 2 - Sena)
//
// Runs every clock cycle. Lower 12 bits form the 4-digit candidate code
// (4 digits x 3 bits each, values 0..7).
// Polynomial: x^16 + x^14 + x^13 + x^11 + 1 (period = 65535)
// ============================================================================
module lfsr16 #(
    parameter [15:0] SEED = 16'hACE1
) (
    input  wire        clk,
    input  wire        rst,
    output reg  [15:0] lfsr_out,
    output wire [11:0] candidate_code
);

    wire feedback;
    assign feedback = lfsr_out[15] ^ lfsr_out[13] ^ lfsr_out[12] ^ lfsr_out[10];

    always @(posedge clk) begin
        if (rst) begin
            // Guard against all-zero lockup if SEED is accidentally 0
            lfsr_out <= (SEED == 16'h0000) ? 16'hACE1 : SEED;
        end else begin
            lfsr_out <= {lfsr_out[14:0], feedback};
        end
    end

    assign candidate_code = lfsr_out[11:0];

endmodule
