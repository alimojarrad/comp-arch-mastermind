`timescale 1ns/1ps
// ============================================================================
// tb_lfsr.v  -  Testbench for lfsr16 + distinct_check (Member 2 - Sena)
//
// 1. Verifies the 16-bit LFSR has maximal period (65535) and never hits 0.
// 2. Counts how many of the 65535 states produce a valid 4-distinct-digit code.
// ============================================================================
module tb_lfsr;

    localparam [15:0] SEED = 16'hACE1;

    reg         clk;
    reg         rst;
    wire [15:0] lfsr_out;
    wire [11:0] candidate_code;
    wire        code_valid;

    lfsr16 #(.SEED(SEED)) uut_lfsr (
        .clk            (clk),
        .rst            (rst),
        .lfsr_out       (lfsr_out),
        .candidate_code (candidate_code)
    );

    distinct_check uut_chk (
        .code       (candidate_code),
        .code_valid (code_valid)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    integer cycle;
    integer valid_count;
    integer errors;
    integer first_repeat_cycle;

    initial begin
        $dumpfile("tb_lfsr.vcd");
        $dumpvars(0, tb_lfsr);

        errors             = 0;
        valid_count        = 0;
        first_repeat_cycle = 0;

        // Synchronous reset to SEED
        rst = 1'b1;
        @(posedge clk); #1;
        if (lfsr_out !== SEED) begin
            $display("FAIL: reset did not load SEED (got %h)", lfsr_out);
            errors = errors + 1;
        end
        rst = 1'b0;

        // Step through 65535 cycles
        for (cycle = 1; cycle <= 65535; cycle = cycle + 1) begin
            if (lfsr_out == 16'h0000) begin
                $display("FAIL: LFSR hit 0x0000 at cycle %0d", cycle - 1);
                errors = errors + 1;
            end

            if (code_valid)
                valid_count = valid_count + 1;

            @(posedge clk); #1;

            if (lfsr_out == SEED && first_repeat_cycle == 0)
                first_repeat_cycle = cycle;
        end

        if (first_repeat_cycle != 65535) begin
            $display("FAIL: expected period 65535, repeated at cycle %0d", first_repeat_cycle);
            errors = errors + 1;
        end

        $display("LFSR period        : %0d", first_repeat_cycle);
        $display("Valid codes        : %0d / 65535 (%.2f%%)",
                 valid_count, (valid_count * 100.0) / 65535.0);
        $display("Errors             : %0d", errors);

        if (errors == 0)
            $display("ALL LFSR TESTS PASSED");
        else
            $display("TESTS FAILED");

        $finish;
    end

endmodule
