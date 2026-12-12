`timescale 1ns/1ps
// ============================================================================
// tb_mastermind.v  -  Self-checking full-game testbench (Member 4 - Necati)
//
// Drives mastermind_top only through its board pins (btnU / btnC / btnD,
// sw[11:0]) so the whole chain is tested: debounce -> edge detect -> FSM <->
// datapath -> LEDs and 7-segment display. Every PDF Section 8 test is run
// and checked automatically:
//
//   Perfect guess, All wrong, Only partial, Mixed, Repeated guess digits,
//   Out of attempts, Win on last attempt, Invalid code rejected, Restart,
//   plus: reset in the middle of a game, buttons ignored in the wrong state,
//   200 random games against a reference model, and a game with the real
//   (not forced) LFSR.
//
// A known code is forced by overriding the LFSR register (bypassing the
// LFSR, as the PDF asks). An independent reference model (the general
// Mastermind formula: sum over values of min(count in code, count in guess))
// computes the expected exact / partial counts.
//
// Every clock the testbench records which arrow of the state diagram was
// taken; at the end it checks all 15 arrows + the reset arrow were covered.
//
// Run with the case FSM:      make            (USE_EQ = 0)
// Run with the equation FSM:  make eq         (USE_EQ = 1)
// ============================================================================
module tb_mastermind;

    parameter integer USE_EQ = 0;

    // small values so the simulation is fast (PDF Section 5 tip)
    localparam integer DB  = 4;   // debounce CNT_MAX
    localparam integer RB  = 4;   // seg7 refresh bits -> 4 clocks per digit
    localparam integer BB  = 8;   // blink bits -> 128 clocks on / 128 off

    localparam [2:0] IDLE = 3'd0, GEN_CODE = 3'd1, INPUT = 3'd2,
                     CHECK_EXACT = 3'd3, CHECK_PARTIAL = 3'd4,
                     SHOW_FEEDBACK = 3'd5, WIN = 3'd6, LOSE = 3'd7;

    // ---------------- DUT ----------------
    reg         clk = 1'b0;
    reg         btnU = 1'b0, btnC = 1'b0, btnD = 1'b0;
    reg  [11:0] sw = 12'o0000;
    wire [15:0] led;
    wire [6:0]  seg;
    wire        dp;
    wire [3:0]  an;

    mastermind_top #(
        .DEBOUNCE_CNT (DB),
        .REFRESH_BITS (RB),
        .BLINK_BITS   (BB),
        .USE_EQ_FSM   (USE_EQ)
    ) dut (
        .clk(clk), .btnU(btnU), .btnC(btnC), .btnD(btnD),
        .sw(sw), .led(led), .seg(seg), .dp(dp), .an(an)
    );

    always #5 clk = ~clk;   // 100 MHz

    wire [2:0] state = dut.state;

    // ---------------- bookkeeping ----------------
    integer errors   = 0;
    integer checks   = 0;
    integer tests_ok = 0;
    integer cycle    = 0;
    always @(posedge clk) cycle = cycle + 1;

    function [8*14-1:0] sname;
        input [2:0] s;
        case (s)
            IDLE:          sname = "IDLE";
            GEN_CODE:      sname = "GEN_CODE";
            INPUT:         sname = "INPUT";
            CHECK_EXACT:   sname = "CHECK_EXACT";
            CHECK_PARTIAL: sname = "CHECK_PARTIAL";
            SHOW_FEEDBACK: sname = "SHOW_FEEDBACK";
            WIN:           sname = "WIN";
            default:       sname = "LOSE";
        endcase
    endfunction

    task check;
        input        cond;
        input [8*80-1:0] msg;
        begin
            checks = checks + 1;
            if (!cond) begin
                errors = errors + 1;
                $display("  FAIL @cycle %0d: %0s (state=%0s)", cycle, msg, sname(state));
            end
        end
    endtask

    task test_done;
        input [8*64-1:0] name;
        input integer    err_before;
        begin
            if (errors == err_before) begin
                tests_ok = tests_ok + 1;
                $display("PASS  %0s", name);
            end else begin
                $display("FAIL  %0s (%0d errors)", name, errors - err_before);
            end
        end
    endtask

    // ======================================================================
    // Arrow coverage of the state diagram
    // ======================================================================
    // 0 IDLE->IDLE        1 IDLE->GEN_CODE      2 GEN_CODE->GEN_CODE
    // 3 GEN_CODE->INPUT   4 INPUT->INPUT        5 INPUT->CHECK_EXACT
    // 6 CHECK_EXACT->CHECK_PARTIAL              7 CHECK_PARTIAL->SHOW_FEEDBACK
    // 8 SHOW_FEEDBACK->WIN   9 SHOW_FEEDBACK->LOSE  10 SHOW_FEEDBACK->INPUT
    // 11 WIN->WIN   12 WIN->GEN_CODE   13 LOSE->LOSE   14 LOSE->GEN_CODE
    // 15 reset: any state != IDLE -> IDLE
    reg [15:0] arc_hit = 16'd0;
    integer    illegal_arcs = 0;

    function integer arc_id;
        input [2:0] from, to;
        begin
            arc_id = -1;
            case ({from, to})
                {IDLE, IDLE}:                   arc_id = 0;
                {IDLE, GEN_CODE}:               arc_id = 1;
                {GEN_CODE, GEN_CODE}:           arc_id = 2;
                {GEN_CODE, INPUT}:              arc_id = 3;
                {INPUT, INPUT}:                 arc_id = 4;
                {INPUT, CHECK_EXACT}:           arc_id = 5;
                {CHECK_EXACT, CHECK_PARTIAL}:   arc_id = 6;
                {CHECK_PARTIAL, SHOW_FEEDBACK}: arc_id = 7;
                {SHOW_FEEDBACK, WIN}:           arc_id = 8;
                {SHOW_FEEDBACK, LOSE}:          arc_id = 9;
                {SHOW_FEEDBACK, INPUT}:         arc_id = 10;
                {WIN, WIN}:                     arc_id = 11;
                {WIN, GEN_CODE}:                arc_id = 12;
                {LOSE, LOSE}:                   arc_id = 13;
                {LOSE, GEN_CODE}:               arc_id = 14;
                default:                        arc_id = -1;
            endcase
        end
    endfunction

    reg [2:0] s_before;
    reg       rst_before;
    integer   id;
    always @(posedge clk) begin
        s_before   = state;       // value before this edge
        rst_before = dut.rst;
        #1;                        // let the edge update the state
        if (rst_before) begin
            if (s_before != IDLE && state == IDLE) arc_hit[15] = 1'b1;
            if (state != IDLE) begin
                illegal_arcs = illegal_arcs + 1;
                $display("  FAIL @cycle %0d: reset did not go to IDLE", cycle);
            end
        end else begin
            id = arc_id(s_before, state);
            if (id < 0) begin
                illegal_arcs = illegal_arcs + 1;
                $display("  FAIL @cycle %0d: illegal arrow %0s -> %0s",
                         cycle, sname(s_before), sname(state));
            end else begin
                arc_hit[id] = 1'b1;
            end
        end
    end

    // ======================================================================
    // Reference model (independent of match_logic's "common - exact" idea)
    // ======================================================================
    function [2:0] ref_exact;
        input [11:0] c, g;
        integer i;
        begin
            ref_exact = 0;
            for (i = 0; i < 4; i = i + 1)
                if (c[3*i +: 3] == g[3*i +: 3]) ref_exact = ref_exact + 1;
        end
    endfunction

    function [2:0] ref_partial;
        input [11:0] c, g;
        integer v, i, nc, ng, common;
        begin
            common = 0;
            for (v = 0; v < 8; v = v + 1) begin
                nc = 0; ng = 0;
                for (i = 0; i < 4; i = i + 1) begin
                    if (c[3*i +: 3] == v) nc = nc + 1;
                    if (g[3*i +: 3] == v) ng = ng + 1;
                end
                common = common + ((nc < ng) ? nc : ng);
            end
            ref_partial = common - ref_exact(c, g);
        end
    endfunction

    function [3:0] bar4;
        input [2:0] n;
        bar4 = (n >= 4) ? 4'b1111 : ((4'b0001 << n) - 4'b0001);
    endfunction

    function [7:0] bar8;
        input [3:0] n;
        bar8 = (n >= 8) ? 8'hFF : ((8'h01 << n) - 8'h01);
    endfunction

    function distinct;
        input [11:0] c;
        distinct = (c[11:9] != c[8:6]) && (c[11:9] != c[5:3]) && (c[11:9] != c[2:0]) &&
                   (c[8:6]  != c[5:3]) && (c[8:6]  != c[2:0]) && (c[5:3]  != c[2:0]);
    endfunction

    // ======================================================================
    // Board-level helper tasks
    // ======================================================================
    localparam integer HOLD = DB + 8;   // long enough for debounce + FSM

    task wait_clocks;
        input integer n;
        begin
            repeat (n) @(posedge clk);
            #2;
        end
    endtask

    task wait_state;
        input [2:0]      target;
        input integer    timeout;
        input [8*40-1:0] what;
        integer k;
        begin
            k = 0;
            while (state != target && k < timeout) begin
                @(posedge clk); #2;
                k = k + 1;
            end
            check(state == target, what);
        end
    endtask

    // bouncy press: a few short glitches, then a clean hold, then release
    task press_start;
        begin
            @(negedge clk); btnU = 1'b1; @(negedge clk); btnU = 1'b0;
            @(negedge clk); btnU = 1'b1;
            repeat (HOLD) @(negedge clk);
            btnU = 1'b0;
            repeat (HOLD) @(negedge clk);
            #2;
        end
    endtask

    task press_submit_raw;   // press + release, no checking
        begin
            @(negedge clk); btnC = 1'b1; @(negedge clk); btnC = 1'b0;
            @(negedge clk); btnC = 1'b1;
            repeat (HOLD) @(negedge clk);
            btnC = 1'b0;
            repeat (HOLD) @(negedge clk);
            #2;
        end
    endtask

    task press_reset;
        begin
            @(negedge clk); btnD = 1'b1;
            repeat (4) @(negedge clk);
            btnD = 1'b0;
            repeat (4) @(negedge clk);
            #2;
        end
    endtask

    // Force the next code by overriding the LFSR register (bypass)
    task force_code;
        input [11:0] c;
        begin
            force dut.u_dp.u_lfsr.lfsr_out = {4'hA, c};
        end
    endtask

    task release_code;
        begin
            release dut.u_dp.u_lfsr.lfsr_out;
        end
    endtask

    // Start a new game with a known valid code (from IDLE, WIN or LOSE)
    reg [11:0] cur_code;
    integer    cur_attempts;

    task new_game;
        input [11:0] c;
        begin
            force_code(c);
            press_start;
            wait_state(INPUT, 50, "new game reaches INPUT");
            release_code;
            cur_code     = c;
            cur_attempts = 0;
            check(dut.u_dp.code == c,      "code register holds the forced code");
            check(dut.u_dp.attempt == 4'd0, "attempt counter cleared");
            check(led == 16'h0000,         "feedback LEDs cleared");
        end
    endtask

    // Submit one guess and check exact, partial, LEDs, attempts, next state
    task do_guess;
        input [11:0] g;
        reg   [2:0]  ex, pa;
        reg   [2:0]  expect_next;
        integer      k;
        begin
            ex = ref_exact(cur_code, g);
            pa = ref_partial(cur_code, g);
            sw = g;
            @(negedge clk); btnC = 1'b1; @(negedge clk); btnC = 1'b0;
            @(negedge clk); btnC = 1'b1;
            // wait until the FSM is in SHOW_FEEDBACK, then one more clock
            k = 0;
            while (state != SHOW_FEEDBACK && k < 50) begin
                @(posedge clk); #2; k = k + 1;
            end
            check(state == SHOW_FEEDBACK, "guess reaches SHOW_FEEDBACK");
            check(dut.u_dp.guess == g,     "guess register holds SW");
            check(dut.u_dp.exact_reg == ex,   "exact count matches reference");
            check(dut.u_dp.partial_reg == pa, "partial count matches reference");

            cur_attempts = cur_attempts + 1;
            if (ex == 3'd4)             expect_next = WIN;
            else if (cur_attempts >= 8) expect_next = LOSE;
            else                        expect_next = INPUT;

            @(posedge clk); #2;
            check(state == expect_next, "correct state after SHOW_FEEDBACK");
            check(led == {bar8(cur_attempts), bar4(pa), bar4(ex)},
                  "LED pattern = {attempts, partial, exact} bars");
            check(dut.u_dp.attempt == cur_attempts, "attempt counter value");
            repeat (HOLD) @(negedge clk);
            btnC = 1'b0;
            repeat (HOLD) @(negedge clk);
            #2;
            check(state == expect_next, "state holds after release");
            check(led == {bar8(cur_attempts), bar4(pa), bar4(ex)},
                  "LEDs stay visible while the next guess is typed");
        end
    endtask

    // ---------------- 7-segment reader ----------------
    function [3:0] seg2digit;   // returns 8 for "not a 0-7 pattern"
        input [6:0] s;
        case (s)
            7'b100_0000: seg2digit = 0;
            7'b111_1001: seg2digit = 1;
            7'b010_0100: seg2digit = 2;
            7'b011_0000: seg2digit = 3;
            7'b001_1001: seg2digit = 4;
            7'b001_0010: seg2digit = 5;
            7'b000_0010: seg2digit = 6;
            7'b111_1000: seg2digit = 7;
            default:     seg2digit = 8;
        endcase
    endfunction

    reg [11:0] disp_val;
    reg [3:0]  disp_seen;   // which of the 4 digits were lit
    integer    disp_bad;

    // watch one full refresh period (4 digits x 2^(RB-2) clocks, twice)
    task read_display;
        integer k, pos;
        reg [3:0] d;
        begin
            disp_val = 12'd0; disp_seen = 4'b0000; disp_bad = 0;
            for (k = 0; k < (1 << RB) * 2; k = k + 1) begin
                @(negedge clk);
                pos = -1;
                case (an)
                    4'b1110: pos = 0;
                    4'b1101: pos = 1;
                    4'b1011: pos = 2;
                    4'b0111: pos = 3;
                    4'b1111: pos = -1;
                    default: disp_bad = disp_bad + 1;   // two digits at once
                endcase
                if (pos >= 0) begin
                    d = seg2digit(seg);
                    if (d == 8) disp_bad = disp_bad + 1;
                    disp_val[3*pos +: 3] = d[2:0];
                    disp_seen[pos] = 1'b1;
                end
            end
        end
    endtask

    // ======================================================================
    // Test sequence
    // ======================================================================
    integer e0, g, n, r;
    reg [11:0] rc, rg;
    reg [11:0] prev_code;
    integer    saw_blank, saw_code;

    initial begin
        if (USE_EQ) $dumpfile("tb_mastermind_eq.vcd");
        else        $dumpfile("tb_mastermind.vcd");
        $dumpvars(0, tb_mastermind);

        $display("=====================================================");
        if (USE_EQ) $display(" Mastermind full-game testbench  (FSM: equation version)");
        else        $display(" Mastermind full-game testbench  (FSM: case version)");
        $display("=====================================================");

        // ---------- T0: power-on reset, no button pressed ----------
        e0 = errors;
        wait_clocks(30);
        check(state == IDLE,               "power-on: state is IDLE");
        check(dut.ready == 1'b1,           "power-on: ready = 1");
        check(dp == 1'b0,                  "IDLE: decimal points on (ready)");
        check(led == 16'h0000,             "power-on: LEDs off");
        check(dut.u_dp.u_lfsr.lfsr_out != 16'h0000, "power-on reset seeded the LFSR");
        sw = 12'o3561;
        read_display;
        check(disp_seen == 4'b1111 && disp_val == 12'o3561 && disp_bad == 0,
              "IDLE: display shows the switches");
        test_done("T0  power-on reset / IDLE screen", e0);

        // ---------- Game 1: code 1234, PDF test pairs, then out of attempts
        e0 = errors;
        new_game(12'o1234);
        sw = 12'o7065;
        read_display;
        check(disp_seen == 4'b1111 && disp_val == 12'o7065 && disp_bad == 0,
              "INPUT: display shows the guess being typed");
        check(dp == 1'b1, "INPUT: decimal points off");
        test_done("T1  new game: code loaded, attempts 0, guess shown", e0);

        e0 = errors; do_guess(12'o5677);
        check(dut.u_dp.exact_reg == 0 && dut.u_dp.partial_reg == 0, "1234/5677 -> 0,0");
        test_done("T2  All wrong        1234 / 5677 -> exact 0, partial 0", e0);

        e0 = errors; do_guess(12'o4321);
        check(dut.u_dp.exact_reg == 0 && dut.u_dp.partial_reg == 4, "1234/4321 -> 0,4");
        test_done("T3  Only partial     1234 / 4321 -> exact 0, partial 4", e0);

        e0 = errors; do_guess(12'o1326);
        check(dut.u_dp.exact_reg == 1 && dut.u_dp.partial_reg == 2, "1234/1326 -> 1,2");
        test_done("T4  Mixed            1234 / 1326 -> exact 1, partial 2", e0);

        e0 = errors; do_guess(12'o1111);
        check(dut.u_dp.exact_reg == 1 && dut.u_dp.partial_reg == 0, "1234/1111 -> 1,0");
        test_done("T5  Repeated digits  1234 / 1111 -> exact 1, partial 0", e0);

        // start while in INPUT must be ignored
        e0 = errors;
        press_start;
        check(state == INPUT,              "start ignored in INPUT");
        check(dut.u_dp.attempt == 4'd4,    "attempts unchanged by start in INPUT");
        test_done("T6  Start ignored during a game", e0);

        e0 = errors;
        do_guess(12'o0000);
        do_guess(12'o5555);
        do_guess(12'o2143);
        check(state == INPUT && dut.attempt_last, "7 guesses: INPUT, attempt_last = 1");
        do_guess(12'o4312);                        // 8th wrong guess
        check(state == LOSE,               "8 wrong guesses -> LOSE");
        check(dut.lose && dut.show_code,   "lose and show_code active");
        check(led[15:8] == 8'hFF,          "all 8 attempt LEDs on");
        sw = 12'o7777;                     // switches differ from the code
        read_display;
        check(disp_seen == 4'b1111 && disp_val == 12'o1234 && disp_bad == 0,
              "LOSE: display reveals the code 1234");
        test_done("T7  Out of attempts -> LOSE, code shown", e0);

        e0 = errors;
        press_submit_raw;
        check(state == LOSE,               "submit ignored in LOSE");
        check(dut.u_dp.attempt == 4'd8,    "attempt counter saturated at 8");
        wait_clocks(20);
        check(state == LOSE,               "LOSE holds the screen");
        test_done("T8  LOSE holds, submit ignored", e0);

        // ---------- Game 2: restart from LOSE, invalid code rejected, win on 8th
        e0 = errors;
        prev_code = dut.u_dp.code;
        force_code(12'o1123);              // repeated digit -> invalid
        press_start;
        check(state == GEN_CODE,           "invalid code: FSM stays in GEN_CODE");
        check(dut.code_valid == 1'b0,      "code_valid = 0 for 1123");
        force_code(12'o3303);
        wait_clocks(10);
        check(state == GEN_CODE,           "invalid code 3303: still GEN_CODE");
        force_code(12'o4170);              // valid
        wait_state(INPUT, 10, "valid code -> INPUT");
        release_code;
        cur_code = 12'o4170; cur_attempts = 0;
        check(dut.u_dp.code == 12'o4170,   "valid code stored");
        test_done("T9  Invalid code rejected (stays in GEN_CODE)", e0);

        e0 = errors;
        check(dut.u_dp.code != prev_code,  "restart: new code");
        check(dut.u_dp.attempt == 4'd0,    "restart: attempts reset to 0");
        check(led == 16'h0000,             "restart: LEDs cleared");
        test_done("T10 Restart from LOSE", e0);

        e0 = errors;
        do_guess(12'o0000); do_guess(12'o1111); do_guess(12'o2222);
        do_guess(12'o0714); do_guess(12'o7014); do_guess(12'o4107);
        do_guess(12'o4176);
        check(state == INPUT && dut.attempt_last, "7 wrong: INPUT, attempt_last = 1");
        do_guess(12'o4170);                // 8th guess is correct
        check(state == WIN,                "8th guess correct -> WIN (win has priority)");
        check(led == 16'hFF0F,             "LEDs: 8 attempts, 0 partial, 4 exact");
        test_done("T11 Win on last attempt", e0);

        // WIN screen: code blinks
        e0 = errors;
        saw_blank = 0; saw_code = 0;
        sw = 12'o0000;
        // 32-clock windows every 64 clocks over 1.5 blink periods: some
        // windows fall fully in the "on" half, some fully in the "off" half
        for (n = 0; n < 6; n = n + 1) begin
            read_display;
            if (disp_seen == 4'b0000) saw_blank = 1;
            if (disp_seen == 4'b1111 && disp_val == 12'o4170 && disp_bad == 0) saw_code = 1;
            wait_clocks(32);
        end
        check(saw_blank && saw_code,       "WIN: display blinks the code");
        press_submit_raw;
        check(state == WIN,                "submit ignored in WIN");
        test_done("T12 WIN screen blinks, holds", e0);

        // ---------- Game 3: restart from WIN, perfect guess
        e0 = errors;
        new_game(12'o1234);
        check(dut.u_dp.attempt == 4'd0,    "restart from WIN: attempts 0");
        do_guess(12'o1234);
        check(state == WIN,                "1234/1234 -> WIN");
        check(dut.u_dp.exact_reg == 4 && dut.u_dp.partial_reg == 0, "exact 4, partial 0");
        check(led == 16'h010F,             "LEDs: 1 attempt, 4 exact");
        test_done("T13 Perfect guess 1234 / 1234 -> WIN (restart from WIN)", e0);

        // ---------- Reset button in the middle of a game
        e0 = errors;
        new_game(12'o5274);
        do_guess(12'o5247);
        press_reset;
        check(state == IDLE,               "BTND -> IDLE");
        check(led == 16'h0000,             "BTND clears the LEDs");
        check(dut.u_dp.attempt == 4'd0,    "BTND clears the attempt counter");
        test_done("T14 Reset during a game", e0);

        // ---------- Real LFSR (no forcing)
        e0 = errors;
        wait_clocks(37);                   // some random delay
        press_start;
        wait_state(INPUT, 400, "real LFSR: reaches INPUT");
        check(distinct(dut.u_dp.code),     "real LFSR: stored code has distinct digits");
        cur_code = dut.u_dp.code; cur_attempts = 0;
        do_guess(cur_code);
        check(state == WIN,                "guessing the real code wins");
        test_done("T15 Game with the real LFSR code", e0);

        // ---------- Random games vs reference model
        e0 = errors;
        r = 32'h1EAF_2026;
        for (g = 0; g < 200; g = g + 1) begin
            // random valid code
            rc = $random(r);
            while (!distinct(rc)) rc = $random(r);
            new_game(rc);
            n = 0;
            while (state == INPUT) begin
                rg = $random(r);
                if (($random(r) & 15) == 0) rg = rc;   // sometimes guess right
                do_guess(rg);
                n = n + 1;
            end
            check(state == WIN || state == LOSE, "random game ends in WIN or LOSE");
        end
        test_done("T16 200 random games vs reference model", e0);

        // ---------- Arrow coverage
        e0 = errors;
        check(illegal_arcs == 0, "no illegal transitions");
        check(arc_hit == 16'hFFFF, "all 15 arrows + reset taken");
        $display("");
        $display("Arrow coverage (1 = taken at least once):");
        $display("  IDLE->IDLE %b  IDLE->GEN %b  GEN->GEN %b  GEN->INPUT %b",
                 arc_hit[0], arc_hit[1], arc_hit[2], arc_hit[3]);
        $display("  INPUT->INPUT %b  INPUT->CHK_E %b  CHK_E->CHK_P %b  CHK_P->SHOW %b",
                 arc_hit[4], arc_hit[5], arc_hit[6], arc_hit[7]);
        $display("  SHOW->WIN %b  SHOW->LOSE %b  SHOW->INPUT %b",
                 arc_hit[8], arc_hit[9], arc_hit[10]);
        $display("  WIN->WIN %b  WIN->GEN %b  LOSE->LOSE %b  LOSE->GEN %b  reset->IDLE %b",
                 arc_hit[11], arc_hit[12], arc_hit[13], arc_hit[14], arc_hit[15]);
        test_done("T17 Every arrow of the state diagram taken", e0);

        $display("=====================================================");
        $display(" tests passed : %0d / 18", tests_ok);
        $display(" checks       : %0d", checks);
        $display(" errors       : %0d", errors);
        if (errors == 0) $display(" ALL TESTS PASSED");
        else             $display(" TESTS FAILED");
        $display("=====================================================");
        $finish;
    end

    // safety net
    initial begin
        #200_000_000;
        $display("TIMEOUT");
        $finish;
    end

endmodule
