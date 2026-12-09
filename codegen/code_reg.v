`timescale 1ns/1ps
// ============================================================================
// code_reg.v  -  12-bit secret code register (Member 2 - Sena)
//
// Captures the 4-digit candidate code from the LFSR when code_load = 1
// (active during GEN_CODE).
// ============================================================================
module code_reg (
    input  wire        clk,
    input  wire        rst,
    input  wire        code_load,
    input  wire [11:0] candidate_code,
    output reg  [11:0] code
);

    always @(posedge clk) begin
        if (rst)            code <= 12'd0;
        else if (code_load) code <= candidate_code;
    end

endmodule
