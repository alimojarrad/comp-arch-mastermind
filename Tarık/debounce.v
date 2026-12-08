`timescale 1ns/1ps
// ============================================================================
// debounce.v  -  Button synchronizer + debouncer with configurable counter
//
// Default CNT_MAX = 1_000_000 (~10 ms at 100 MHz Basys 3 clock).
// Override CNT_MAX to a small value (e.g. 5) in simulation.
// ============================================================================
module debounce #(
    parameter integer CNT_MAX = 1_000_000
)(
    input  wire clk,
    input  wire rst,
    input  wire btn_in,
    output reg  btn_out
);

    // 2-FF synchronizer for asynchronous push-button input
    reg sync_0, sync_1;
    reg [19:0] cnt;

    always @(posedge clk) begin
        if (rst) begin
            sync_0  <= 1'b0;
            sync_1  <= 1'b0;
            cnt     <= 20'd0;
            btn_out <= 1'b0;
        end else begin
            sync_0 <= btn_in;
            sync_1 <= sync_0;

            if (sync_1 == btn_out) begin
                cnt <= 20'd0;
            end else if (cnt == CNT_MAX - 1) begin
                btn_out <= sync_1;
                cnt     <= 20'd0;
            end else begin
                cnt <= cnt + 20'd1;
            end
        end
    end

endmodule