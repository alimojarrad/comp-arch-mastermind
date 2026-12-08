`timescale 1ns/1ps
// ============================================================================
// feedback_regs.v  -  Exact, partial and 16-bit LED feedback registers
//
// Driven by Moore FSM control signals:
//   fb_clr       (GEN_CODE)      : clears exact/partial/feedback registers
//   exact_load   (CHECK_EXACT)   : stores exact match count
//   partial_load (CHECK_PARTIAL) : stores partial match count
//   fb_load      (SHOW_FEEDBACK) : updates the 16-bit LED pattern
//
// LED mapping (Basys 3):
//   leds[3:0]  = LD3-LD0  (exact bar, 0-4 lit)
//   leds[7:4]  = LD7-LD4  (partial bar, 0-4 lit)
//   leds[15:8] = LD15-LD8 (attempt bar, 0-8 lit)
// ============================================================================
module feedback_regs (
    input  wire        clk,
    input  wire        rst,
    // FSM control signals
    input  wire        fb_clr,
    input  wire        exact_load,
    input  wire        partial_load,
    input  wire        fb_load,
    // Data inputs from match_logic and attempt counter
    input  wire [2:0]  exact_in,
    input  wire [2:0]  partial_in,
    input  wire [3:0]  attempt_cnt,   // current count before increment (0..7)
    // Status output to FSM
    output wire        exact_four,
    // Outputs to board / debug
    output reg  [2:0]  exact_reg,
    output reg  [2:0]  partial_reg,
    output reg  [15:0] leds
);

    // ---------------- exact_four status to FSM ------------------------------
    assign exact_four = (exact_reg == 3'd4);

    // ---------------- Thermometer (bar) decoders ----------------------------
    reg [3:0] exact_bar;
    reg [3:0] partial_bar;
    reg [7:0] attempt_bar;

    wire [3:0] attempt_after = (attempt_cnt < 4'd8) ? (attempt_cnt + 4'd1) : 4'd8;

    always @(*) begin
        case (exact_reg)
            3'd0:    exact_bar = 4'b0000;
            3'd1:    exact_bar = 4'b0001;
            3'd2:    exact_bar = 4'b0011;
            3'd3:    exact_bar = 4'b0111;
            3'd4:    exact_bar = 4'b1111;
            default: exact_bar = 4'b0000;
        endcase
    end

    always @(*) begin
        case (partial_reg)
            3'd0:    partial_bar = 4'b0000;
            3'd1:    partial_bar = 4'b0001;
            3'd2:    partial_bar = 4'b0011;
            3'd3:    partial_bar = 4'b0111;
            3'd4:    partial_bar = 4'b1111;
            default: partial_bar = 4'b0000;
        endcase
    end

    always @(*) begin
        case (attempt_after)
            4'd0:    attempt_bar = 8'b0000_0000;
            4'd1:    attempt_bar = 8'b0000_0001;
            4'd2:    attempt_bar = 8'b0000_0011;
            4'd3:    attempt_bar = 8'b0000_0111;
            4'd4:    attempt_bar = 8'b0000_1111;
            4'd5:    attempt_bar = 8'b0001_1111;
            4'd6:    attempt_bar = 8'b0011_1111;
            4'd7:    attempt_bar = 8'b0111_1111;
            4'd8:    attempt_bar = 8'b1111_1111;
            default: attempt_bar = 8'b0000_0000;
        endcase
    end

    // ---------------- Registers (synchronous reset) -------------------------
    always @(posedge clk) begin
        if (rst || fb_clr) begin
            exact_reg   <= 3'd0;
            partial_reg <= 3'd0;
            leds        <= 16'd0;
        end else begin
            if (exact_load)   exact_reg   <= exact_in;
            if (partial_load) partial_reg <= partial_in;
            if (fb_load)      leds        <= {attempt_bar, partial_bar, exact_bar};
        end
    end

endmodule