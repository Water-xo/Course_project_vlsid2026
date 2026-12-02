`timescale 1ns/1ps
//=====================================================================
// SIMD_top.v : Boolean-board wrapper for the SIMD 8-bit adder
//
//  Not enough slide switches for 19 inputs, so:
//    SW[7:0]  = a        SW[15:8] = b
//    BTN0     = toggles cin0      BTN1 = toggles cin1
//    BTN2     = toggles SIMD_MODE (starts in 0 = 8-bit mode)
//    ext_cin0 = optional external cin0 (function generator, Pmod)
//  Outputs:
//    LED[7:0] = sum   LED[8] = cout0   LED[9] = cout1
//    LED[10]  = SIMD_MODE   LED[11] = cin0   LED[12] = cin1
//    LED[15]  = slow clock
//    Pmod B   = sum[4:0], clock, cout1, cin0  (pins 1-4 then 7-10)
//    Pmod A   = sum[7:5], cout0, mode, cin1 (last two pins unused)
//=====================================================================
module SIMD_top #(parameter CLK_BIT = 24) (
    input         clk100,
    input  [15:0] SW,
    input  [2:0]  BTN,
    input         ext_cin0,
    output [15:0] LED,
    output [7:0]  pmodB,
    output [7:0]  pmodA
);
    // ---- clock divider ----
    reg [CLK_BIT:0] cnt = 0;
    always @(posedge clk100) cnt <= cnt + 1'b1;
    wire clk_slow;
    BUFG bufg_slow (.I(cnt[CLK_BIT]), .O(clk_slow));

    // ---- push-button toggles ----
    wire cin0_btn, cin1_btn, mode;
    btn_toggle t0 (.clk(clk100), .btn(BTN[0]), .q(cin0_btn));
    btn_toggle t1 (.clk(clk100), .btn(BTN[1]), .q(cin1_btn));
    btn_toggle t2 (.clk(clk100), .btn(BTN[2]), .q(mode));

    wire cin0 = cin0_btn | ext_cin0;
    wire cin1 = cin1_btn;

    // ---- the design under test ----
    wire [7:0] sum;
    wire       cout0, cout1;

    SIMD dut (.clk(clk_slow), .a(SW[7:0]), .b(SW[15:8]),
              .cin0(cin0), .cin1(cin1), .SIMD_MODE(mode),
              .sum(sum), .cout0(cout0), .cout1(cout1));

    // ---- outputs ----
    assign LED[7:0]  = sum;
    assign LED[8]    = cout0;
    assign LED[9]    = cout1;
    assign LED[10]   = mode;
    assign LED[11]   = cin0;
    assign LED[12]   = cin1;
    assign LED[14:13]= 2'b0;
    assign LED[15]   = clk_slow;

    assign pmodB = {cin0, cout1, clk_slow, sum[4:0]};
    assign pmodA = {cin1, mode, cout0, sum[7:5], 2'b00};
endmodule

//---------------------------------------------------------------------
// Debounced push-button -> toggle flip-flop (about 20 ms debounce)
//---------------------------------------------------------------------
module btn_toggle (
    input  clk,       // 100 MHz
    input  btn,
    output reg q = 1'b0
);
    reg [1:0]  sync = 0;
    reg [20:0] cnt  = 0;
    reg        stable = 0;

    always @(posedge clk) begin
        sync <= {sync[0], btn};
        if (sync[1] == stable) cnt <= 0;
        else begin
            cnt <= cnt + 1'b1;
            if (cnt == 21'd2_000_000) begin
                stable <= sync[1];
                if (sync[1]) q <= ~q;      // toggle on a clean press
            end
        end
    end
endmodule
