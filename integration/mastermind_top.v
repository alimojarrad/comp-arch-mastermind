`timescale 1ns/1ps
// ============================================================================
// mastermind_top.v  -  Top module for the Basys 3 board (Member 4 - Necati)
//
//   BTNU (start) ─> debounce ─> edge_detect ─> start  ┐
//   BTNC (submit)─> debounce ─> edge_detect ─> submit ├─> mastermind_fsm
//   BTND (reset) ─> 2-FF sync ─┬─ OR power-on reset ─> rst (everything)
//                                                     │        ↕ control/status
//   SW[11:0] ─────────────────────────────────────────┴─> datapath
//   datapath.leds ─> LED[15:0]
//   display mux  ─> seg7_driver ─> AN[3:0], SEG[6:0], DP
//
// What the 7-segment display shows in each state:
//   IDLE                        : live switches, all 4 decimal points on
//                                 ("ready, press Start")
//   GEN_CODE / INPUT / CHECK_*  : live switches = the guess being typed
//   SHOW_FEEDBACK               : live switches
//   WIN                         : the cracked code, blinking (~1.5 Hz)
//   LOSE                        : the hidden code (show_code)
//
// Parameters: big values for the board, tiny values in the testbench
// (PDF Section 5 tip), e.g. DEBOUNCE_CNT = 4, REFRESH_BITS = 4, BLINK_BITS = 6.
// USE_EQ_FSM = 1 builds the controller from Member 1's D2/D1/D0 equations
// instead of the case version (both must behave identically).
// ============================================================================
module mastermind_top #(
    parameter integer DEBOUNCE_CNT = 1_000_000,  // ~10 ms at 100 MHz
    parameter integer REFRESH_BITS = 18,         // ~1.5 kHz digit refresh
    parameter integer BLINK_BITS   = 26,         // WIN blink: 2^25 clk on / off
    parameter integer USE_EQ_FSM   = 0,          // 0: case FSM, 1: equation FSM
    parameter [15:0]  LFSR_SEED    = 16'hACE1
) (
    input  wire        clk,     // 100 MHz, W5
    input  wire        btnU,    // start
    input  wire        btnC,    // submit
    input  wire        btnD,    // reset
    input  wire [11:0] sw,      // {d3, d2, d1, d0}, 3 bits per digit
    output wire [15:0] led,     // LD3-0 exact, LD7-4 partial, LD15-8 attempts
    output wire [6:0]  seg,     // {g,f,e,d,c,b,a}, active-low
    output wire        dp,      // decimal points, active-low
    output wire [3:0]  an       // digit enables, active-low
);

    // ======================================================================
    // Reset: power-on reset + synchronized BTND
    // ----------------------------------------------------------------------
    // After configuration every flip-flop of the FPGA starts at 0. The LFSR
    // only gets its non-zero seed on rst, and an all-zero LFSR never leaves
    // 0 (candidate 0000 is never valid -> stuck in GEN_CODE). So the design
    // resets itself for 15 clocks after power-up, then BTND resets on demand.
    // ======================================================================
    reg [3:0] por_cnt = 4'd0;
    wire      por_active = ~&por_cnt;

    always @(posedge clk) begin
        if (por_active) por_cnt <= por_cnt + 4'd1;
    end

    reg rst_sync0 = 1'b0, rst_sync1 = 1'b0;   // 2-FF synchronizer for BTND
    always @(posedge clk) begin
        rst_sync0 <= btnD;
        rst_sync1 <= rst_sync0;
    end

    wire rst = por_active | rst_sync1;

    // ======================================================================
    // Buttons: debounce + edge detect -> one-clock pulses (Member 3)
    // ======================================================================
    wire start_level, submit_level;
    wire start, submit;

    debounce #(.CNT_MAX(DEBOUNCE_CNT)) u_db_start (
        .clk(clk), .rst(rst), .btn_in(btnU), .btn_out(start_level)
    );
    edge_detect u_ed_start (
        .clk(clk), .rst(rst), .sig_in(start_level), .pulse_out(start)
    );

    debounce #(.CNT_MAX(DEBOUNCE_CNT)) u_db_submit (
        .clk(clk), .rst(rst), .btn_in(btnC), .btn_out(submit_level)
    );
    edge_detect u_ed_submit (
        .clk(clk), .rst(rst), .sig_in(submit_level), .pulse_out(submit)
    );

    // ======================================================================
    // Controller (Member 1)
    // ======================================================================
    wire [2:0] state;
    wire ready, code_load, attempt_clr, fb_clr, input_en;
    wire exact_load, partial_load, fb_load, attempt_inc;
    wire win, lose, show_code;
    wire code_valid, exact_four, attempt_last;

    generate
        if (USE_EQ_FSM != 0) begin : g_fsm
            mastermind_fsm_eq u_fsm (
                .clk(clk), .rst(rst),
                .start(start), .submit(submit), .code_valid(code_valid),
                .exact_four(exact_four), .attempt_last(attempt_last),
                .state(state),
                .ready(ready), .code_load(code_load), .attempt_clr(attempt_clr),
                .fb_clr(fb_clr), .input_en(input_en), .exact_load(exact_load),
                .partial_load(partial_load), .fb_load(fb_load),
                .attempt_inc(attempt_inc), .win(win), .lose(lose),
                .show_code(show_code)
            );
        end else begin : g_fsm
            mastermind_fsm u_fsm (
                .clk(clk), .rst(rst),
                .start(start), .submit(submit), .code_valid(code_valid),
                .exact_four(exact_four), .attempt_last(attempt_last),
                .state(state),
                .ready(ready), .code_load(code_load), .attempt_clr(attempt_clr),
                .fb_clr(fb_clr), .input_en(input_en), .exact_load(exact_load),
                .partial_load(partial_load), .fb_load(fb_load),
                .attempt_inc(attempt_inc), .win(win), .lose(lose),
                .show_code(show_code)
            );
        end
    endgenerate

    // ======================================================================
    // Datapath (Members 2 + 3, joined in datapath.v)
    // ======================================================================
    wire [11:0] candidate_code, code, guess;
    wire [3:0]  attempt;
    wire [2:0]  exact_reg, partial_reg;

    datapath #(.LFSR_SEED(LFSR_SEED)) u_dp (
        .clk            (clk),
        .rst            (rst),
        .sw_guess       (sw),
        .submit         (submit),
        .code_load      (code_load),
        .attempt_clr    (attempt_clr),
        .fb_clr         (fb_clr),
        .input_en       (input_en),
        .exact_load     (exact_load),
        .partial_load   (partial_load),
        .fb_load        (fb_load),
        .attempt_inc    (attempt_inc),
        .code_valid     (code_valid),
        .exact_four     (exact_four),
        .attempt_last   (attempt_last),
        .candidate_code (candidate_code),
        .code           (code),
        .guess          (guess),
        .attempt        (attempt),
        .exact_reg      (exact_reg),
        .partial_reg    (partial_reg),
        .leds           (led)
    );

    // ======================================================================
    // Display mux + 7-segment driver (Member 3)
    // ======================================================================
    reg [BLINK_BITS-1:0] blink_cnt;
    always @(posedge clk) begin
        if (rst) blink_cnt <= {BLINK_BITS{1'b0}};
        else     blink_cnt <= blink_cnt + 1'b1;
    end
    wire blink_off = blink_cnt[BLINK_BITS-1];

    wire [11:0] disp_digits = (show_code | win) ? code : sw;
    wire        disp_blank  = win & blink_off;

    seg7_driver #(.REFRESH_BITS(REFRESH_BITS)) u_seg7 (
        .clk    (clk),
        .rst    (rst),
        .digits (disp_digits),
        .blank  (disp_blank),
        .an     (an),
        .seg    (seg)
    );

    assign dp = ~ready;   // all decimal points on while waiting in IDLE

endmodule
