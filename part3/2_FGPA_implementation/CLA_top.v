`timescale 1ns/1ps
//=====================================================================
// CLA_top.v : Boolean-board wrapper for the 4-bit CLA (Part III item 2)
//
//  Inputs  : SW[3:0]  = a      SW[7:4] = b      SW[8] = cin
//            ext_cin  = optional external cin (function generator, Pmod)
//            (cin used by the adder = SW[8] OR ext_cin)
//  Outputs : LED[3:0] = sum    LED[4]  = cout   LED[15] = slow clock
//            Pmod B   = sum[3:0], cout, slow clock, cin (for the scope)
//
//  The 100 MHz board clock is divided down so the flip-flops of CLA run
//  slowly (LED demo) or at a scope-friendly speed.
//    CLK_BIT = 24 -> about 3 Hz     (watch LEDs)
//    CLK_BIT = 15 -> about 1.5 kHz  (oscilloscope)
//  Result appears 2 slow-clock edges after the inputs are applied.
//=====================================================================
module CLA_top #(parameter CLK_BIT = 24) (
    input         clk100,
    input  [15:0] SW,
    input         ext_cin,
    output [15:0] LED,
    output [3:0]  pmod_sum,
    output        pmod_cout,
    output        pmod_clk,
    output        pmod_cin
);
    // ---- clock divider ----
    reg [CLK_BIT:0] cnt = 0;
    always @(posedge clk100) cnt <= cnt + 1'b1;

    wire clk_slow;
    BUFG bufg_slow (.I(cnt[CLK_BIT]), .O(clk_slow));

    // ---- the design under test ----
    wire [3:0] sum;
    wire       cout;
    wire       cin = SW[8] | ext_cin;

    CLA dut (.clk(clk_slow), .a(SW[3:0]), .b(SW[7:4]), .cin(cin),
             .sum(sum), .cout(cout));

    // ---- outputs ----
    assign LED[3:0]   = sum;
    assign LED[4]     = cout;
    assign LED[14:5]  = 10'b0;
    assign LED[15]    = clk_slow;

    assign pmod_sum   = sum;
    assign pmod_cout  = cout;
    assign pmod_clk   = clk_slow;
    assign pmod_cin   = cin;
endmodule
