`timescale 1ns/1ps
// ============================================================================
// guess_reg.v  -  12-bit player guess register (Member 2 - Sena)
//
// Captures SW[11:0] when guess_load = 1 (typically input_en & submit).
// ============================================================================
module guess_reg (
    input  wire        clk,
    input  wire        rst,
    input  wire        guess_load,
    input  wire [11:0] sw_guess,
    output reg  [11:0] guess
);

    always @(posedge clk) begin
        if (rst)             guess <= 12'd0;
        else if (guess_load) guess <= sw_guess;
    end

endmodule
