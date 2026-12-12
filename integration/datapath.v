`timescale 1ns/1ps
// ============================================================================
// datapath.v  -  Mastermind datapath (Member 4 - Muhammet Necati)
//
// Joins Member 2's and Member 3's modules into one block. The FSM only sends
// load/enable signals; every computation happens here.
//
//   lfsr16 ──candidate_code──┬──> distinct_check ──> code_valid (V)
//                            └──> code_reg (en: code_load) ──> code
//   SW[11:0] ──> guess_reg (en: input_en & submit) ──> guess
//   code, guess ──> match_logic ──> exact, partial
//   exact, partial, attempt ──> feedback_regs ──> exact_four (E4), leds
//   attempt_counter (clr: attempt_clr, inc: attempt_inc) ──> attempt_last (AL)
//
// Timing (one clock per FSM state):
//   GEN_CODE      : code_reg loads every cycle; on the edge where V = 1 the
//                   FSM moves to INPUT and code_reg keeps that valid code.
//   INPUT         : the submit pulse loads guess_reg on the same edge that
//                   the FSM moves to CHECK_EXACT.
//   CHECK_EXACT   : exact_reg <= exact   (match_logic already sees new guess)
//   CHECK_PARTIAL : partial_reg <= partial, exact_four now valid
//   SHOW_FEEDBACK : leds <= bars, attempt <= attempt + 1; FSM reads E4 / AL
// ============================================================================
module datapath #(
    parameter [15:0] LFSR_SEED = 16'hACE1
) (
    input  wire        clk,
    input  wire        rst,
    // player input
    input  wire [11:0] sw_guess,      // SW[11:0] = {d3, d2, d1, d0}
    input  wire        submit,        // 1-clock pulse from the submit button
    // control signals from the FSM (Moore outputs)
    input  wire        code_load,
    input  wire        attempt_clr,
    input  wire        fb_clr,
    input  wire        input_en,
    input  wire        exact_load,
    input  wire        partial_load,
    input  wire        fb_load,
    input  wire        attempt_inc,
    // status signals to the FSM
    output wire        code_valid,    // V
    output wire        exact_four,    // E4
    output wire        attempt_last,  // AL
    // data for the board / display / testbench
    output wire [11:0] candidate_code,
    output wire [11:0] code,
    output wire [11:0] guess,
    output wire [3:0]  attempt,
    output wire [2:0]  exact_reg,
    output wire [2:0]  partial_reg,
    output wire [15:0] leds
);

    // ---------------- Member 2: code generation ----------------------------
    wire [15:0] lfsr_out;

    lfsr16 #(.SEED(LFSR_SEED)) u_lfsr (
        .clk            (clk),
        .rst            (rst),
        .lfsr_out       (lfsr_out),
        .candidate_code (candidate_code)
    );

    // V is computed on the LFSR value itself, so the code that code_reg
    // captures on the GEN_CODE -> INPUT edge is the one that was checked.
    distinct_check u_distinct (
        .code       (candidate_code),
        .code_valid (code_valid)
    );

    code_reg u_code_reg (
        .clk            (clk),
        .rst            (rst),
        .code_load      (code_load),
        .candidate_code (candidate_code),
        .code           (code)
    );

    guess_reg u_guess_reg (
        .clk        (clk),
        .rst        (rst),
        .guess_load (input_en & submit),
        .sw_guess   (sw_guess),
        .guess      (guess)
    );

    attempt_counter u_attempt (
        .clk          (clk),
        .rst          (rst),
        .attempt_clr  (attempt_clr),
        .attempt_inc  (attempt_inc),
        .attempt      (attempt),
        .attempt_last (attempt_last)
    );

    // ---------------- Member 3: match logic + feedback ---------------------
    wire [2:0] exact_now;
    wire [2:0] partial_now;

    match_logic u_match (
        .code    (code),
        .guess   (guess),
        .exact   (exact_now),
        .partial (partial_now)
    );

    feedback_regs u_feedback (
        .clk          (clk),
        .rst          (rst),
        .fb_clr       (fb_clr),
        .exact_load   (exact_load),
        .partial_load (partial_load),
        .fb_load      (fb_load),
        .exact_in     (exact_now),
        .partial_in   (partial_now),
        .attempt_cnt  (attempt),
        .exact_four   (exact_four),
        .exact_reg    (exact_reg),
        .partial_reg  (partial_reg),
        .leds         (leds)
    );

endmodule
