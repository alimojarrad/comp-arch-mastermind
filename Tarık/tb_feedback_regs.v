`timescale 1ns/1ps
// ============================================================================
// tb_feedback_regs.v  -  Self-checking testbench for feedback_regs
// ============================================================================
module tb_feedback_regs;

    reg         clk;
    reg         rst;
    reg         fb_clr;
    reg         exact_load;
    reg         partial_load;
    reg         fb_load;
    reg  [2:0]  exact_in;
    reg  [2:0]  partial_in;
    reg  [3:0]  attempt_cnt;

    wire        exact_four;
    wire [2:0]  exact_reg;
    wire [2:0]  partial_reg;
    wire [15:0] leds;

    integer errors;
    integer tests;

    // ---------------- 100 MHz clock (10 ns period) --------------------------
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // ---------------- Unit Under Test ---------------------------------------
    feedback_regs uut (
        .clk          (clk),
        .rst          (rst),
        .fb_clr       (fb_clr),
        .exact_load   (exact_load),
        .partial_load (partial_load),
        .fb_load      (fb_load),
        .exact_in     (exact_in),
        .partial_in   (partial_in),
        .attempt_cnt  (attempt_cnt),
        .exact_four   (exact_four),
        .exact_reg    (exact_reg),
        .partial_reg  (partial_reg),
        .leds         (leds)
    );

    // ---------------- Helper: check expected values -------------------------
    task expect_state;
        input [15:0] exp_leds;
        input        exp_e4;
        input [8*24-1:0] label;
        begin
            tests = tests + 1;
            if (leds !== exp_leds || exact_four !== exp_e4) begin
                $display("FAIL [%0s]: leds=%b (exp %b), exact_four=%b (exp %b)",
                         label, leds, exp_leds, exact_four, exp_e4);
                errors = errors + 1;
            end else begin
                $display("PASS [%0s]: leds=%b, exact_four=%b",
                         label, leds, exact_four);
            end
        end
    endtask

    // ---------------- Helper: run one FSM evaluate sequence -----------------
    task run_guess;
        input [2:0] e_val;
        input [2:0] p_val;
        input [3:0] att_val;
        begin
            // CHECK_EXACT
            @(negedge clk);
            exact_in     = e_val;
            partial_in   = p_val;
            attempt_cnt  = att_val;
            exact_load   = 1'b1;
            partial_load = 1'b0;
            fb_load      = 1'b0;
            @(posedge clk); #1;

            // CHECK_PARTIAL
            @(negedge clk);
            exact_load   = 1'b0;
            partial_load = 1'b1;
            @(posedge clk); #1;

            // SHOW_FEEDBACK
            @(negedge clk);
            partial_load = 1'b0;
            fb_load      = 1'b1;
            @(posedge clk); #1;

            // Back to INPUT / WIN / LOSE
            @(negedge clk);
            fb_load      = 1'b0;
            @(posedge clk); #1;
        end
    endtask

    // ---------------- Main test sequence ------------------------------------
    initial begin
        errors       = 0;
        tests        = 0;
        rst          = 1'b1;
        fb_clr       = 1'b0;
        exact_load   = 1'b0;
        partial_load = 1'b0;
        fb_load      = 1'b0;
        exact_in     = 3'd0;
        partial_in   = 3'd0;
        attempt_cnt  = 4'd0;

        // 1) Synchronous reset
        repeat (2) @(posedge clk); #1;
        expect_state(16'b0000_0000_0000_0000, 1'b0, "After reset");

        @(negedge clk); rst = 1'b0;

        // 2) Attempt 1 (attempt_cnt=0 -> 1 LED): exact=1, partial=2
        run_guess(3'd1, 3'd2, 4'd0);
        expect_state(16'b0000_0001_0011_0001, 1'b0, "Attempt 1: E=1 P=2");

        // 3) While in INPUT, inputs change but load=0 -> LEDs must hold!
        @(negedge clk);
        exact_in   = 3'd4;
        partial_in = 3'd0;
        repeat (3) @(posedge clk); #1;
        expect_state(16'b0000_0001_0011_0001, 1'b0, "Hold during INPUT");

        // 4) Attempt 4 (attempt_cnt=3 -> 4 LEDs): exact=0, partial=4
        run_guess(3'd0, 3'd4, 4'd3);
        expect_state(16'b0000_1111_1111_0000, 1'b0, "Attempt 4: E=0 P=4");

        // 5) Attempt 8 (attempt_cnt=7 -> 8 LEDs): exact=4, partial=0 (WIN!)
        run_guess(3'd4, 3'd0, 4'd7);
        expect_state(16'b1111_1111_0000_1111, 1'b1, "Attempt 8: WIN");

        // 6) GEN_CODE (fb_clr=1) clears everything for new game
        @(negedge clk);
        fb_clr = 1'b1;
        @(posedge clk); #1;
        @(negedge clk);
        fb_clr = 1'b0;
        expect_state(16'b0000_0000_0000_0000, 1'b0, "After fb_clr");

        $display("=============================================");
        $display("Total tests : %0d, Errors : %0d", tests, errors);
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("TESTS FAILED");
        $display("=============================================");
        $finish;
    end

endmodule