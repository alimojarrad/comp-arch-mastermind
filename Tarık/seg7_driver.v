`timescale 1ns/1ps
// ============================================================================
// seg7_driver.v  -  4-digit 7-segment display multiplexer and 0-7 decoder
//
// Basys 3 common-anode display: BOTH an[3:0] and seg[6:0] are ACTIVE-LOW.
//   seg[6:0] = {g, f, e, d, c, b, a}  (0 = ON, 1 = OFF)
//   an[3:0]  = {leftmost .. rightmost} (0 = active digit)
//
// REFRESH_BITS = 18 -> ~1.5 kHz digit rate at 100 MHz (board)
// Override REFRESH_BITS = 4 in simulation for fast testing.
// ============================================================================
module seg7_driver #(
    parameter integer REFRESH_BITS = 18
)(
    input  wire        clk,
    input  wire        rst,
    input  wire [11:0] digits,   // {d3[11:9], d2[8:6], d1[5:3], d0[2:0]}
    input  wire        blank,    // 1 = turn off display (for WIN blink / IDLE)
    output reg  [3:0]  an,       // active-low digit enables
    output reg  [6:0]  seg       // active-low segments {g,f,e,d,c,b,a}
);

    reg [REFRESH_BITS-1:0] refresh_cnt;

    always @(posedge clk) begin
        if (rst) refresh_cnt <= {REFRESH_BITS{1'b0}};
        else     refresh_cnt <= refresh_cnt + 1'b1;
    end

    wire [1:0] sel = refresh_cnt[REFRESH_BITS-1 : REFRESH_BITS-2];
    reg  [2:0] cur_digit;

    // ---------------- Digit multiplexer -------------------------------------
    always @(*) begin
        if (blank) begin
            an        = 4'b1111;
            cur_digit = 3'd0;
        end else begin
            case (sel)
                2'd0: begin an = 4'b1110; cur_digit = digits[2:0];  end // rightmost
                2'd1: begin an = 4'b1101; cur_digit = digits[5:3];  end
                2'd2: begin an = 4'b1011; cur_digit = digits[8:6];  end
                2'd3: begin an = 4'b0111; cur_digit = digits[11:9]; end // leftmost
                default: begin an = 4'b1111; cur_digit = 3'd0; end
            endcase
        end
    end

    // ---------------- 0-7 to 7-segment decoder (active-low) -----------------
    always @(*) begin
        if (blank) begin
            seg = 7'b111_1111;
        end else begin
            case (cur_digit)
                3'd0: seg = 7'b100_0000; // 0
                3'd1: seg = 7'b111_1001; // 1
                3'd2: seg = 7'b010_0100; // 2
                3'd3: seg = 7'b011_0000; // 3
                3'd4: seg = 7'b001_1001; // 4
                3'd5: seg = 7'b001_0010; // 5
                3'd6: seg = 7'b000_0010; // 6
                3'd7: seg = 7'b111_1000; // 7
                default: seg = 7'b111_1111;
            endcase
        end
    end

endmodule