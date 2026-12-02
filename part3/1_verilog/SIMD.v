`timescale 1ns/1ps
//=====================================================================
// SIMD.v : SIMD-reconfigurable 8-bit adder
//
// Two 4-bit CLA adders (CLA_core from CLA.v):
//     CLA0 adds the LOWER nibble  a[3:0] + b[3:0]
//     CLA1 adds the UPPER nibble  a[7:4] + b[7:4]
//
// SIMD_MODE = 0 -> one 8-bit adder
//                  carry out of CLA0 goes into CLA1.
//                  cout1 is the final 8-bit carry, cout0 is 0.
//
// SIMD_MODE = 1 -> two separate 4-bit adders
//                  the carry from CLA0 is NOT passed to CLA1.
//                  CLA1 uses cin1 instead (connect cin1 = 0 to make the
//                  upper carry-in exactly 0, as the project says).
//                  cout0 = carry of lower nibble, cout1 = carry of upper nibble.
//
// The two "cascade" multiplexers:
//     Mux 1 : carry-in of CLA1 = (SIMD_MODE) ? cin1  : carry out of CLA0
//     Mux 2 : cout0            = (SIMD_MODE) ? carry out of CLA0 : 0
//
// Like the 4-bit CLA, inputs go through flip-flops first and the
// answer is captured by flip-flops on the next clock edge.
//
// Note: inside each CLA the carry gates are domino logic (inverted clock +
// keeper) in the transistor design. The carry from CLA0 goes through Mux 1
// into CLA1's carry gates, so Mux 1 must be non-inverting. The Verilog only
// describes the logic function, so it does not show precharge/evaluate.
//=====================================================================
module SIMD (
    input        clk,
    input  [7:0] a,
    input  [7:0] b,
    input        cin0,        // carry-in of the lower adder (CLA0)
    input        cin1,        // carry-in of the upper adder (used only in mode 1)
    input        SIMD_MODE,   // 0 = 8-bit mode, 1 = dual 4-bit mode
    output reg [7:0] sum,
    output reg       cout0,
    output reg       cout1
);

    // ----- Input flip-flops -----
    reg [7:0] a_q, b_q;
    reg       cin0_q, cin1_q, mode_q;

    always @(posedge clk) begin
        a_q    <= a;
        b_q    <= b;
        cin0_q <= cin0;
        cin1_q <= cin1;
        mode_q <= SIMD_MODE;
    end

    // ----- Lower adder CLA0 -----
    wire [3:0] sum0;
    wire       c_mid;          // carry out of CLA0

    CLA_core CLA0 (
        .a(a_q[3:0]), .b(b_q[3:0]), .cin(cin0_q),
        .sum(sum0), .cout(c_mid)
    );

    // ----- Cascade logic (the two multiplexers) -----
    wire cin_of_cla1 = mode_q ? cin1_q : c_mid;    // Mux 1
    wire cout0_w     = mode_q ? c_mid  : 1'b0;     // Mux 2

    // ----- Upper adder CLA1 -----
    wire [3:0] sum1;
    wire       cout1_w;

    CLA_core CLA1 (
        .a(a_q[7:4]), .b(b_q[7:4]), .cin(cin_of_cla1),
        .sum(sum1), .cout(cout1_w)
    );

    // ----- Output flip-flops -----
    always @(posedge clk) begin
        sum   <= {sum1, sum0};
        cout0 <= cout0_w;
        cout1 <= cout1_w;
    end

endmodule
