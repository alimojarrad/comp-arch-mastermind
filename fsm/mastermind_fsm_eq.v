`timescale 1ns/1ps
// ============================================================================
// mastermind_fsm_eq.v  -  Same Moore FSM, written with the hand-derived
// D flip-flop equations (D2, D1, D0) and output equations.
// Used to verify the K-map derivation against mastermind_fsm.v
// (see tb_fsm_compare.v and FSM_DESIGN.md).
//
// Inputs: S = start, Sb = submit, V = code_valid, E4 = exact_four,
//         AL = attempt_last
// ============================================================================
module mastermind_fsm_eq (
    input  wire       clk,
    input  wire       rst,
    input  wire       start,
    input  wire       submit,
    input  wire       code_valid,
    input  wire       exact_four,
    input  wire       attempt_last,
    output wire [2:0] state,
    output wire       ready,
    output wire       code_load,
    output wire       attempt_clr,
    output wire       fb_clr,
    output wire       input_en,
    output wire       exact_load,
    output wire       partial_load,
    output wire       fb_load,
    output wire       attempt_inc,
    output wire       win,
    output wire       lose,
    output wire       show_code
);

    reg  Q2, Q1, Q0;
    wire S  = start;
    wire Sb = submit;
    wire V  = code_valid;
    wire E4 = exact_four;
    wire AL = attempt_last;

    // ---------------- next-state equations ----------------
    // Minimized with variable-entered K-maps (see FSM_DESIGN.md).
    //
    // D2 = Q2'Q1Q0 + Q2Q1'Q0' + Q2Q1'E4 + Q2Q1'AL + Q2Q1S'
    wire D2 = (~Q2 &  Q1 &  Q0)
            | ( Q2 & ~Q1 & ~Q0)
            | ( Q2 & ~Q1 &  E4)
            | ( Q2 & ~Q1 &  AL)
            | ( Q2 &  Q1 & ~S);

    // D1 = Q1'Q0V + Q2'Q1Q0' + Q2Q1'Q0 + Q2Q1S'
    wire D1 = (~Q1 &  Q0 &  V)
            | (~Q2 &  Q1 & ~Q0)
            | ( Q2 & ~Q1 &  Q0)
            | ( Q2 &  Q1 & ~S);

    // D0 = Q2Q1'Q0' + Q1'Q0'S + Q2'Q1'Q0V' + Q2'Q1Q0'Sb
    //    + Q2Q0E4'AL + Q2Q1Q0 + Q2Q1S
    wire D0 = ( Q2 & ~Q1 & ~Q0)
            | (~Q1 & ~Q0 &  S)
            | (~Q2 & ~Q1 &  Q0 & ~V)
            | (~Q2 &  Q1 & ~Q0 &  Sb)
            | ( Q2 &  Q0 & ~E4 &  AL)
            | ( Q2 &  Q1 &  Q0)
            | ( Q2 &  Q1 &  S);

    // ---------------- 3 D flip-flops (synchronous reset) ----
    always @(posedge clk) begin
        if (rst) begin
            Q2 <= 1'b0; Q1 <= 1'b0; Q0 <= 1'b0;
        end else begin
            Q2 <= D2;   Q1 <= D1;   Q0 <= D0;
        end
    end

    assign state = {Q2, Q1, Q0};

    // ---------------- output equations (state decode) ------
    assign ready        = ~Q2 & ~Q1 & ~Q0;   // 000
    assign code_load    = ~Q2 & ~Q1 &  Q0;   // 001
    assign attempt_clr  = ~Q2 & ~Q1 &  Q0;   // 001
    assign fb_clr       = ~Q2 & ~Q1 &  Q0;   // 001
    assign input_en     = ~Q2 &  Q1 & ~Q0;   // 010
    assign exact_load   = ~Q2 &  Q1 &  Q0;   // 011
    assign partial_load =  Q2 & ~Q1 & ~Q0;   // 100
    assign fb_load      =  Q2 & ~Q1 &  Q0;   // 101
    assign attempt_inc  =  Q2 & ~Q1 &  Q0;   // 101
    assign win          =  Q2 &  Q1 & ~Q0;   // 110
    assign lose         =  Q2 &  Q1 &  Q0;   // 111
    assign show_code    =  Q2 &  Q1 &  Q0;   // 111

endmodule
