// ============================================================================
// tb_fsm_compare.v  -  Runs the case-FSM and the equation-FSM side by side
// with random inputs and checks that state and all outputs always match.
// Also does an exhaustive check: every state x every input combination.
// ============================================================================
`timescale 1ns/1ps
module tb_fsm_compare;
    reg clk = 0;
    always #5 clk = ~clk;

    reg rst = 1, S = 0, Sb = 0, V = 0, E4 = 0, AL = 0;

    wire [2:0]  st_a, st_b;
    wire [11:0] out_a, out_b;

    mastermind_fsm u_case (
        .clk(clk), .rst(rst), .start(S), .submit(Sb), .code_valid(V),
        .exact_four(E4), .attempt_last(AL), .state(st_a),
        .ready(out_a[0]), .code_load(out_a[1]), .attempt_clr(out_a[2]),
        .fb_clr(out_a[3]), .input_en(out_a[4]), .exact_load(out_a[5]),
        .partial_load(out_a[6]), .fb_load(out_a[7]), .attempt_inc(out_a[8]),
        .win(out_a[9]), .lose(out_a[10]), .show_code(out_a[11])
    );

    mastermind_fsm_eq u_eq (
        .clk(clk), .rst(rst), .start(S), .submit(Sb), .code_valid(V),
        .exact_four(E4), .attempt_last(AL), .state(st_b),
        .ready(out_b[0]), .code_load(out_b[1]), .attempt_clr(out_b[2]),
        .fb_clr(out_b[3]), .input_en(out_b[4]), .exact_load(out_b[5]),
        .partial_load(out_b[6]), .fb_load(out_b[7]), .attempt_inc(out_b[8]),
        .win(out_b[9]), .lose(out_b[10]), .show_code(out_b[11])
    );

    integer i, s, in, errors = 0, cycles = 0;
    reg [7:0] visited = 0;

    initial begin
        $dumpfile("tb_fsm_compare.vcd");
        $dumpvars(0, tb_fsm_compare);
    end

    // compare after every clock edge
    always @(negedge clk) begin
        cycles = cycles + 1;
        visited[st_a] = 1'b1;
        if (st_a !== st_b || out_a !== out_b) begin
            errors = errors + 1;
            if (errors < 10)
                $display("[MISMATCH] t=%0t state case=%b eq=%b  out case=%b eq=%b",
                         $time, st_a, st_b, out_a, out_b);
        end
    end

    initial begin
        $display("=== FSM case vs. equation comparison ===");
        @(negedge clk); @(negedge clk);
        rst = 0;

        // ---- random phase -------------------------------------------
        for (i = 0; i < 200000; i = i + 1) begin
            @(negedge clk);
            {S, Sb, V, E4, AL} = $random;
            rst = (($random & 255) == 0);     // occasional reset
        end

        // ---- exhaustive phase: every state x every input -------------
        // load state s directly into both state registers (hierarchical
        // assignment between clock edges), apply input, let one edge happen;
        // the negedge monitor compares the resulting next state.
        for (s = 0; s < 8; s = s + 1)
            for (in = 0; in < 64; in = in + 1) begin
                @(negedge clk); #1;
                u_case.state = s[2:0];
                u_eq.Q2 = s[2]; u_eq.Q1 = s[1]; u_eq.Q0 = s[0];
                {rst, S, Sb, V, E4, AL} = in[5:0];
            end
        @(negedge clk); #1; rst = 0;

        @(negedge clk);
        $display("cycles compared : %0d", cycles);
        $display("states visited  : %b", visited);
        $display("mismatches      : %0d", errors);
        if (errors == 0 && visited == 8'hFF) $display("ALL TESTS PASSED");
        else                                 $display("SOME TESTS FAILED");
        $finish;
    end
endmodule
