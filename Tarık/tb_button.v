`timescale 1ns/1ps
// ============================================================================
// tb_button.v  -  Self-checking testbench for debounce + edge_detect
// ============================================================================
module tb_button;

    reg  clk;
    reg  rst;
    reg  btn_raw;
    wire btn_clean;
    wire btn_pulse;

    integer pulse_count;
    integer errors;

    // 100 MHz clock
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Small CNT_MAX = 5 for fast simulation
    debounce #(.CNT_MAX(5)) u_db (
        .clk     (clk),
        .rst     (rst),
        .btn_in  (btn_raw),
        .btn_out (btn_clean)
    );

    edge_detect u_ed (
        .clk       (clk),
        .rst       (rst),
        .sig_in    (btn_clean),
        .pulse_out (btn_pulse)
    );

    // Count every clock cycle where btn_pulse is high
    always @(posedge clk) begin
        if (!rst && btn_pulse)
            pulse_count = pulse_count + 1;
    end

    initial begin
        errors      = 0;
        pulse_count = 0;
        rst         = 1'b1;
        btn_raw     = 1'b0;

        repeat (3) @(posedge clk);
        @(negedge clk); rst = 1'b0;

        // 1) Short glitch (2 cycles) -> must produce 0 pulses
        @(negedge clk); btn_raw = 1'b1;
        repeat (2) @(posedge clk);
        @(negedge clk); btn_raw = 1'b0;
        repeat (10) @(posedge clk);
        if (pulse_count !== 0) begin
            $display("FAIL [glitch]: expected 0 pulses, got %0d", pulse_count);
            errors = errors + 1;
        end else begin
            $display("PASS [glitch]: 0 pulses");
        end

        // 2) Bouncy press then hold steady -> must produce exactly 1 pulse
        pulse_count = 0;
        @(negedge clk); btn_raw = 1'b1; repeat (2) @(posedge clk);
        @(negedge clk); btn_raw = 1'b0; repeat (1) @(posedge clk);
        @(negedge clk); btn_raw = 1'b1; repeat (3) @(posedge clk);
        @(negedge clk); btn_raw = 1'b0; repeat (1) @(posedge clk);
        @(negedge clk); btn_raw = 1'b1; repeat (20) @(posedge clk); // held down

        if (pulse_count !== 1) begin
            $display("FAIL [bouncy press]: expected 1 pulse, got %0d", pulse_count);
            errors = errors + 1;
        end else begin
            $display("PASS [bouncy press]: exactly 1 pulse");
        end

        // 3) Bouncy release -> must produce 0 new pulses
        pulse_count = 0;
        @(negedge clk); btn_raw = 1'b0; repeat (2) @(posedge clk);
        @(negedge clk); btn_raw = 1'b1; repeat (1) @(posedge clk);
        @(negedge clk); btn_raw = 1'b0; repeat (15) @(posedge clk);

        if (pulse_count !== 0) begin
            $display("FAIL [bouncy release]: expected 0 pulses, got %0d", pulse_count);
            errors = errors + 1;
        end else begin
            $display("PASS [bouncy release]: 0 pulses");
        end

        // 4) Second clean press -> must produce 1 pulse again
        pulse_count = 0;
        @(negedge clk); btn_raw = 1'b1; repeat (12) @(posedge clk);
        @(negedge clk); btn_raw = 1'b0; repeat (12) @(posedge clk);

        if (pulse_count !== 1) begin
            $display("FAIL [second press]: expected 1 pulse, got %0d", pulse_count);
            errors = errors + 1;
        end else begin
            $display("PASS [second press]: exactly 1 pulse");
        end

        $display("=============================================");
        $display("Errors : %0d", errors);
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("TESTS FAILED");
        $display("=============================================");
        $finish;
    end

endmodule