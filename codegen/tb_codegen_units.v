`timescale 1ns/1ps
// ============================================================================
// tb_codegen_units.v  -  Unit tests for distinct_check, code_reg, guess_reg,
//                        and attempt_counter (Member 2 - Sena)
// ============================================================================
module tb_codegen_units;

    reg         clk;
    reg         rst;

    // distinct_check
    reg  [11:0] chk_code;
    wire        code_valid;

    // code_reg
    reg         code_load;
    reg  [11:0] candidate_code;
    wire [11:0] code;

    // guess_reg
    reg         guess_load;
    reg  [11:0] sw_guess;
    wire [11:0] guess;

    // attempt_counter
    reg         attempt_clr;
    reg         attempt_inc;
    wire [3:0]  attempt;
    wire        attempt_last;

    distinct_check u_chk (
        .code       (chk_code),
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
        .guess_load (guess_load),
        .sw_guess   (sw_guess),
        .guess      (guess)
    );

    attempt_counter u_cnt (
        .clk          (clk),
        .rst          (rst),
        .attempt_clr  (attempt_clr),
        .attempt_inc  (attempt_inc),
        .attempt      (attempt),
        .attempt_last (attempt_last)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    integer errors;
    integer i;

    task check_valid;
        input [11:0] test_code;
        input        expected;
        begin
            chk_code = test_code;
            #1;
            if (code_valid !== expected) begin
                $display("FAIL distinct_check: code=%o,%o,%o,%o expected=%b got=%b",
                         test_code[11:9], test_code[8:6], test_code[5:3], test_code[2:0],
                         expected, code_valid);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $dumpfile("tb_codegen_units.vcd");
        $dumpvars(0, tb_codegen_units);

        errors         = 0;
        rst            = 1'b1;
        chk_code       = 12'd0;
        code_load      = 1'b0;
        candidate_code = 12'd0;
        guess_load     = 1'b0;
        sw_guess       = 12'd0;
        attempt_clr    = 1'b0;
        attempt_inc    = 1'b0;

        @(posedge clk); #1;
        if (code !== 12'd0 || guess !== 12'd0 || attempt !== 4'd0 || attempt_last !== 1'b0) begin
            $display("FAIL: reset values incorrect");
            errors = errors + 1;
        end
        rst = 1'b0;

        // 1. Test distinct_check (valid + all 6 duplicate pairs)
        check_valid({3'd1, 3'd2, 3'd3, 3'd4}, 1'b1);
        check_valid({3'd0, 3'd7, 3'd6, 3'd5}, 1'b1);
        check_valid({3'd1, 3'd1, 3'd3, 3'd4}, 1'b0); // d3 == d2
        check_valid({3'd1, 3'd2, 3'd1, 3'd4}, 1'b0); // d3 == d1
        check_valid({3'd1, 3'd2, 3'd3, 3'd1}, 1'b0); // d3 == d0
        check_valid({3'd1, 3'd2, 3'd2, 3'd4}, 1'b0); // d2 == d1
        check_valid({3'd1, 3'd2, 3'd3, 3'd2}, 1'b0); // d2 == d0
        check_valid({3'd1, 3'd2, 3'd3, 3'd3}, 1'b0); // d1 == d0
        check_valid({3'd0, 3'd0, 3'd0, 3'd0}, 1'b0);

        // 2. Test code_reg hold & load
        candidate_code = {3'd2, 3'd5, 3'd7, 3'd1};
        code_load      = 1'b0;
        @(posedge clk); #1;
        if (code !== 12'd0) begin
            $display("FAIL code_reg: loaded when code_load=0");
            errors = errors + 1;
        end

        code_load = 1'b1;
        @(posedge clk); #1;
        if (code !== {3'd2, 3'd5, 3'd7, 3'd1}) begin
            $display("FAIL code_reg: did not load when code_load=1");
            errors = errors + 1;
        end

        code_load      = 1'b0;
        candidate_code = {3'd0, 3'd0, 3'd0, 3'd0};
        @(posedge clk); #1;
        if (code !== {3'd2, 3'd5, 3'd7, 3'd1}) begin
            $display("FAIL code_reg: did not hold value");
            errors = errors + 1;
        end

        // 3. Test guess_reg hold & load
        sw_guess   = {3'd4, 3'd4, 3'd1, 3'd6};
        guess_load = 1'b0;
        @(posedge clk); #1;
        if (guess !== 12'd0) begin
            $display("FAIL guess_reg: loaded when guess_load=0");
            errors = errors + 1;
        end

        guess_load = 1'b1;
        @(posedge clk); #1;
        if (guess !== {3'd4, 3'd4, 3'd1, 3'd6}) begin
            $display("FAIL guess_reg: did not load when guess_load=1");
            errors = errors + 1;
        end
        guess_load = 1'b0;

        // 4. Test attempt_counter: 0..8 and attempt_last at 7 (8th guess)
        for (i = 0; i < 8; i = i + 1) begin
            if (attempt !== i[3:0]) begin
                $display("FAIL attempt_counter: expected %0d got %0d", i, attempt);
                errors = errors + 1;
            end
            if (attempt_last !== (i >= 7)) begin
                $display("FAIL attempt_last at attempt=%0d: got %b", i, attempt_last);
                errors = errors + 1;
            end
            attempt_inc = 1'b1;
            @(posedge clk); #1;
        end

        // After 8th increment, attempt should saturate at 8
        if (attempt !== 4'd8 || attempt_last !== 1'b1) begin
            $display("FAIL attempt_counter: expected 8 and attempt_last=1, got %0d", attempt);
            errors = errors + 1;
        end

        // Extra increment must not overflow past 8
        @(posedge clk); #1;
        if (attempt !== 4'd8) begin
            $display("FAIL attempt_counter: overflowed past 8 to %0d", attempt);
            errors = errors + 1;
        end
        attempt_inc = 1'b0;

        // Clear back to 0
        attempt_clr = 1'b1;
        @(posedge clk); #1;
        attempt_clr = 1'b0;
        if (attempt !== 4'd0 || attempt_last !== 1'b0) begin
            $display("FAIL attempt_counter: attempt_clr did not reset to 0");
            errors = errors + 1;
        end

        $display("Unit test errors: %0d", errors);
        if (errors == 0)
            $display("ALL UNIT TESTS PASSED");
        else
            $display("TESTS FAILED");

        $finish;
    end

endmodule
