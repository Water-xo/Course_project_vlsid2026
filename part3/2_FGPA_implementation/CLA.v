`timescale 1ns/1ps
//=====================================================================
// CLA.v : 4-bit Carry Look-Ahead adder
//
// This file has two modules:
//   1) CLA_core : the adder itself (no clock, just logic)
//   2) CLA      : the adder with D flip-flops on the inputs and outputs
//                 (this is Fig. 1(i) of the project)
//
// How a CLA works:
//   p = a XOR b      ("propagate": this bit passes a carry along)
//   g = a AND b      ("generate" : this bit creates a carry by itself)
//   Every carry is written using only p, g and cin, so no carry has
//   to wait for the previous one -> that is the "look ahead".
//   sum = p XOR (carry coming into that bit)
//
// (In your schematic the bits are called 1..4, here they are 0..3.)
//
// About the transistor circuit:
//   In the schematic the four carries are DOMINO (dynamic) gates driven by the
//   INVERTED clock, each with a keeper:
//     clock HIGH -> precharge (the gate resets while new data settles)
//     clock LOW  -> evaluate  (the carry is computed and held)
//   By the next rising edge the carries are ready, so the output flip-flops
//   capture the correct sum. Precharge/evaluate is a transistor-level detail,
//   so this Verilog only describes WHAT the carries compute (the equations
//   below). Check the precharge/evaluate behaviour in NGSPICE, not here.
//=====================================================================

//---------------------------------------------------------------------
// 1) The adder (combinational)
//---------------------------------------------------------------------
module CLA_core (
    input  [3:0] a,
    input  [3:0] b,
    input        cin,
    output [3:0] sum,
    output       cout
);
    wire [3:0] p, g;      // propagate and generate
    wire c1, c2, c3, c4;  // carries

    // Propagate and generate
    assign p = a ^ b;
    assign g = a & b;

    // Carries (each one uses only p, g and cin)
    // = the logic of the four domino carry gates in the schematic
    assign c1 = g[0] | p[0] & cin;
    assign c2 = g[1] | p[1] & (g[0] | p[0] & cin);
    assign c3 = g[2] | p[2] & (g[1] | p[1] & (g[0] | p[0] & cin));
    assign c4 = g[3] | p[3] & (g[2] | p[2] & (g[1] | p[1] & (g[0] | p[0] & cin)));

    // Sum bits: sum[i] = p[i] XOR (carry into bit i)
    assign sum[0] = p[0] ^ cin;
    assign sum[1] = p[1] ^ c1;
    assign sum[2] = p[2] ^ c2;
    assign sum[3] = p[3] ^ c3;

    assign cout = c4;
endmodule


//---------------------------------------------------------------------
// 2) The adder with flip-flops (input flip-flops -> adder -> output flip-flops)
//    Inputs are captured on one rising clock edge,
//    the answer is captured on the NEXT rising clock edge.
//---------------------------------------------------------------------
module CLA (
    input        clk,
    input  [3:0] a,
    input  [3:0] b,
    input        cin,
    output reg [3:0] sum,
    output reg       cout
);
    reg [3:0] a_q, b_q;   // outputs of the input flip-flops
    reg       cin_q;

    wire [3:0] sum_w;     // adder result before the output flip-flops
    wire       cout_w;

    // Input flip-flops
    always @(posedge clk) begin
        a_q   <= a;
        b_q   <= b;
        cin_q <= cin;
    end

    // The adder
    CLA_core adder (
        .a(a_q), .b(b_q), .cin(cin_q),
        .sum(sum_w), .cout(cout_w)
    );

    // Output flip-flops
    always @(posedge clk) begin
        sum  <= sum_w;
        cout <= cout_w;
    end
endmodule
