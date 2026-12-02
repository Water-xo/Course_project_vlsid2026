`timescale 1ns/1ps
//=====================================================================
// CLA_tb.v : testbench for the 4-bit CLA
//
// Idea: for every test
//   1) put a, b, cin on the inputs (on the falling clock edge)
//   2) wait 2 rising clock edges (1st edge: inputs captured,
//                                 2nd edge: result captured)
//   3) compare the circuit's answer with a + b + cin
//
// Run:  iverilog -o cla.vvp CLA.v CLA_tb.v
//       vvp cla.vvp
//       gtkwave CLA_tb.vcd
//
// Timing: test number n (0,1,2,...) is applied at 10 + 20*n ns and its
// result appears at 25 + 20*n ns.
//=====================================================================
module CLA_tb;

    reg        clk;
    reg  [3:0] a, b;
    reg        cin;
    wire [3:0] sum;
    wire       cout;

    reg [4:0]  expected;          // expected {cout, sum}
    integer    checks, errors;
    integer    i, j, k;
    reg        show;              // 1 = print every test to the console
    reg [8*28-1:0] test_name;     // text label, visible in the waveform

    // The circuit under test
    CLA dut (.clk(clk), .a(a), .b(b), .cin(cin), .sum(sum), .cout(cout));

    // Clock: period 10 ns
    initial clk = 0;
    always #5 clk = ~clk;

    // One test: apply inputs, wait for the result, check it
    task test;
        input [3:0]      in_a;
        input [3:0]      in_b;
        input            in_c;
        input [8*28-1:0] name;
        begin
            @(negedge clk);              // change inputs on the falling edge
            a = in_a;  b = in_b;  cin = in_c;
            test_name = name;
            @(posedge clk);              // inputs captured
            @(posedge clk);              // result captured
            #1;                          // small wait, then look at the output

            expected = in_a + in_b + in_c;
            checks = checks + 1;

            if ({cout, sum} === expected) begin
                if (show) $display("OK    a=%b b=%b cin=%b -> cout=%b sum=%b", a, b, cin, cout, sum);
            end else begin
                errors = errors + 1;
                $display("ERROR a=%b b=%b cin=%b -> got cout=%b sum=%b, expected cout=%b sum=%b",
                         a, b, cin, cout, sum, expected[4], expected[3:0]);
            end
        end
    endtask

    initial begin
        checks = 0;  errors = 0;  show = 1;
        a = 0;  b = 0;  cin = 0;
        test_name = "start";

        $dumpfile("CLA_tb.vcd");
        $dumpvars(0, CLA_tb);

        // ---------- Directed tests ----------
        test(4'h0, 4'h0, 0, "T1 all zeros");
        test(4'hF, 4'hF, 1, "T2 all ones");
        test(4'hF, 4'h0, 0, "T3 F+0 cin=0");
        test(4'hF, 4'h0, 1, "T3 F+0 cin=1 (worst case)");
        test(4'hF, 4'h0, 0, "T3 F+0 cin=0 again");
        test(4'h1, 4'h1, 0, "T4 1+1");
        test(4'h8, 4'h8, 0, "T5 8+8");
        test(4'h5, 4'hA, 0, "T6 5+A cin=0");
        test(4'h5, 4'hA, 1, "T6 5+A cin=1");
        test(4'hA, 4'h5, 1, "T6 A+5 cin=1");
        test(4'h7, 4'h8, 0, "T7 7+8 cin=0");
        test(4'h7, 4'h8, 1, "T7 7+8 cin=1");
        test(4'h8, 4'h7, 1, "T7 8+7 cin=1");
        test(4'h0, 4'h0, 1, "T7 0+0 cin=1");

        // ---------- Exhaustive test: every possible input (16*16*2 = 512) ----------
        show = 0;                        // do not print all 512 lines
        for (i = 0; i < 16; i = i + 1)
            for (j = 0; j < 16; j = j + 1)
                for (k = 0; k < 2; k = k + 1)
                    test(i, j, k, "T8 exhaustive");

        // ---------- Summary ----------
        $display("--------------------------------------------------");
        $display("CLA_tb : %0d checks, %0d errors", checks, errors);
        if (errors == 0) $display("CLA_tb : PASS");
        else             $display("CLA_tb : FAIL");
        $display("--------------------------------------------------");
        $finish;
    end

endmodule
