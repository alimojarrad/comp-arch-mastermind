`timescale 1ns/1ps
// ============================================================================
// tb_seg7_driver.v  -  Self-checking testbench for seg7_driver
// ============================================================================
module tb_seg7_driver;

    reg         clk;
    reg         rst;
    reg  [11:0] digits;
    reg         blank;
    wire [3:0]  an;
    wire [6:0]  seg;

    integer errors;
    integer tests;

    initial clk = 1'b0;
    always #5 clk = ~clk;

    // REFRESH_BITS = 4 -> digit switches every 4 clock cycles
    seg7_driver #(.REFRESH_BITS(4)) uut (
        .clk    (clk),
        .rst    (rst),
        .digits (digits),
        .blank  (blank),
        .an     (an),
        .seg    (seg)
    );

    task check_out;
        input [3:0] exp_an;
        input [6:0] exp_seg;
        input [8*20-1:0] label;
        begin
            #1;
            tests = tests + 1;
            if (an !== exp_an || seg !== exp_seg) begin
                $display("FAIL [%0s]: an=%b (exp %b), seg=%b (exp %b)",
                         label, an, exp_an, seg, exp_seg);
                errors = errors + 1;
            end else begin
                $display("PASS [%0s]: an=%b, seg=%b", label, an, seg);
            end
        end
    endtask

    initial begin
        errors = 0;
        tests  = 0;
        rst    = 1'b1;
        blank  = 1'b0;
        digits = 12'o0123; // d3=0, d2=1, d1=2, d0=3

        repeat (2) @(posedge clk);
        @(negedge clk); rst = 1'b0;

        // With REFRESH_BITS=4, sel=0 for cnt 0..3, sel=1 for 4..7, etc.
        check_out(4'b1110, 7'b011_0000, "d0 = 3"); // sel=0
        repeat (4) @(posedge clk);
        check_out(4'b1101, 7'b010_0100, "d1 = 2"); // sel=1
        repeat (4) @(posedge clk);
        check_out(4'b1011, 7'b111_1001, "d2 = 1"); // sel=2
        repeat (4) @(posedge clk);
        check_out(4'b0111, 7'b100_0000, "d3 = 0"); // sel=3

        // Next group: 4, 5, 6, 7
        repeat (4) @(posedge clk); // wraps back to sel=0
        @(negedge clk);
        digits = 12'o4567; // d3=4, d2=5, d1=6, d0=7

        check_out(4'b1110, 7'b111_1000, "d0 = 7"); // sel=0
        repeat (4) @(posedge clk);
        check_out(4'b1101, 7'b000_0010, "d1 = 6"); // sel=1
        repeat (4) @(posedge clk);
        check_out(4'b1011, 7'b001_0010, "d2 = 5"); // sel=2
        repeat (4) @(posedge clk);
        check_out(4'b0111, 7'b001_1001, "d3 = 4"); // sel=3

        // Blank mode (WIN blink off)
        @(negedge clk);
        blank = 1'b1;
        check_out(4'b1111, 7'b111_1111, "blank ON");

        $display("=============================================");
        $display("Total tests : %0d, Errors : %0d", tests, errors);
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("TESTS FAILED");
        $display("=============================================");
        $finish;
    end

endmodule