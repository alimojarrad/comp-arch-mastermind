`timescale 1ns/1ps
// ============================================================================
// match_logic.v  -  Exact and partial match calculator (combinational)
//
// Inputs : 4-digit code (distinct digits 0-7) and 4-digit guess (may repeat),
//          3 bits per digit (12 bits total).
// Outputs: exact   (0..4) - right digit in the right position
//          partial (0..4) - right digit in the wrong position
// ============================================================================
module match_logic (
    input  wire [11:0] code,
    input  wire [11:0] guess,
    output wire [2:0]  exact,
    output wire [2:0]  partial
);

    // ---------------- split 12-bit buses into 4 x 3-bit digits --------------
    wire [2:0] c3 = code[11:9];
    wire [2:0] c2 = code[8:6];
    wire [2:0] c1 = code[5:3];
    wire [2:0] c0 = code[2:0];

    wire [2:0] g3 = guess[11:9];
    wire [2:0] g2 = guess[8:6];
    wire [2:0] g1 = guess[5:3];
    wire [2:0] g0 = guess[2:0];
 
    wire e3 = (c3 == g3);
    wire e2 = (c2 == g2);
    wire e1 = (c1 == g1);
    wire e0 = (c0 == g0);

    assign exact = {2'b00, e3} + {2'b00, e2} + {2'b00, e1} + {2'b00, e0};

    wire m3 = e3 | (c3 == g2) | (c3 == g1) | (c3 == g0);
    wire m2 = (c2 == g3) | e2 | (c2 == g1) | (c2 == g0);
    wire m1 = (c1 == g3) | (c1 == g2) | e1 | (c1 == g0);
    wire m0 = (c0 == g3) | (c0 == g2) | (c0 == g1) | e0;

    wire [2:0] common = {2'b00, m3} + {2'b00, m2} + {2'b00, m1} + {2'b00, m0};

    assign partial = common - exact;

endmodule