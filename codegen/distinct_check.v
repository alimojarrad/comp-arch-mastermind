`timescale 1ns/1ps
// ============================================================================
// distinct_check.v  -  Distinct-digit checker (Member 2 - Sena)
//
// Combinational check: code_valid = 1 when all 4 digits (3 bits each)
// of the 12-bit code are pairwise distinct (6 comparators).
// ============================================================================
module distinct_check (
    input  wire [11:0] code,
    output wire        code_valid
);

    wire [2:0] d3 = code[11:9];
    wire [2:0] d2 = code[8:6];
    wire [2:0] d1 = code[5:3];
    wire [2:0] d0 = code[2:0];

    assign code_valid = (d3 != d2) && (d3 != d1) && (d3 != d0) &&
                        (d2 != d1) && (d2 != d0) &&
                        (d1 != d0);

endmodule
