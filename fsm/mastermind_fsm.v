`timescale 1ns/1ps
// ============================================================================
// mastermind_fsm.v  -  Moore FSM controller (behavioural "case" version)
//
// 8 states, 3 D flip-flops (Q2 Q1 Q0), all 8 codes used.
// Outputs depend ONLY on the current state (Moore machine).
// ============================================================================
module mastermind_fsm (
    input  wire       clk,
    input  wire       rst,          // synchronous reset -> IDLE
    // status inputs from the datapath
    input  wire       start,        // S  : 1-clock pulse
    input  wire       submit,       // Sb : 1-clock pulse
    input  wire       code_valid,   // V  : LFSR value has 4 distinct digits
    input  wire       exact_four,   // E4 : exact count == 4
    input  wire       attempt_last, // AL : current guess is the 8th
    // state (for debug / display)
    output reg  [2:0] state,
    // Moore control outputs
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

    localparam IDLE          = 3'b000,
               GEN_CODE      = 3'b001,
               INPUT         = 3'b010,
               CHECK_EXACT   = 3'b011,
               CHECK_PARTIAL = 3'b100,
               SHOW_FEEDBACK = 3'b101,
               WIN           = 3'b110,
               LOSE          = 3'b111;

    reg [2:0] next_state;

    // ---------------- state register ----------------
    always @(posedge clk) begin
        if (rst) state <= IDLE;
        else     state <= next_state;
    end

    // ---------------- next-state logic --------------
    always @(*) begin
        next_state = state;
        case (state)
            IDLE:          next_state = start      ? GEN_CODE    : IDLE;
            GEN_CODE:      next_state = code_valid ? INPUT       : GEN_CODE;
            INPUT:         next_state = submit     ? CHECK_EXACT : INPUT;
            CHECK_EXACT:   next_state = CHECK_PARTIAL;
            CHECK_PARTIAL: next_state = SHOW_FEEDBACK;
            SHOW_FEEDBACK: begin
                if (exact_four)        next_state = WIN;   // win has priority
                else if (attempt_last) next_state = LOSE;
                else                   next_state = INPUT;
            end
            WIN:           next_state = start ? GEN_CODE : WIN;
            LOSE:          next_state = start ? GEN_CODE : LOSE;
            default:       next_state = IDLE;
        endcase
    end

    // ---------------- Moore output logic ------------
    assign ready        = (state == IDLE);
    assign code_load    = (state == GEN_CODE);
    assign attempt_clr  = (state == GEN_CODE);
    assign fb_clr       = (state == GEN_CODE);
    assign input_en     = (state == INPUT);
    assign exact_load   = (state == CHECK_EXACT);
    assign partial_load = (state == CHECK_PARTIAL);
    assign fb_load      = (state == SHOW_FEEDBACK);
    assign attempt_inc  = (state == SHOW_FEEDBACK);
    assign win          = (state == WIN);
    assign lose         = (state == LOSE);
    assign show_code    = (state == LOSE);

endmodule
