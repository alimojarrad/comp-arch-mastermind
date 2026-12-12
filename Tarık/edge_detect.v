`timescale 1ns/1ps
// ============================================================================
// edge_detect.v  -  Rising-edge detector (one-clock pulse per press)
//
// sig_in is the debounced (already synchronous) button level.
// pulse_out = sig_in & ~sig_d  ->  high for exactly one clock on 0->1.
// ============================================================================
module edge_detect (
    input  wire clk,
    input  wire rst,
    input  wire sig_in,
    output wire pulse_out
);

    reg sig_d;

    always @(posedge clk) begin
        if (rst) sig_d <= 1'b0;
        else     sig_d <= sig_in;
    end

    assign pulse_out = sig_in & ~sig_d;

endmodule
