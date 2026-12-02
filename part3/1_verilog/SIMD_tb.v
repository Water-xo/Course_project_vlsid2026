`timescale 1ns/1ps
//=====================================================================
// SIMD_tb.v : testbench for the SIMD 8-bit adder
//
// Same idea as CLA_tb: apply inputs, wait 2 rising edges, check the answer.
//
// Expected answer:
//   mode 0 : {cout1, sum} = a + b + cin0          , cout0 = 0
//   mode 1 : {cout0, sum[3:0]} = a[3:0] + b[3:0] + cin0
//            {cout1, sum[7:4]} = a[7:4] + b[7:4] + cin1
//
// Run:  iverilog -o simd.vvp CLA.v SIMD.v SIMD_tb.v
//       vvp simd.vvp
//       gtkwave SIMD_tb.vcd
//
// Timing: test number n (0,1,2,...) is applied at 10 + 20*n ns and its
// result appears at 25 + 20*n ns. The 21 directed tests occupy 10 to 430 ns.
// (Only the directed tests are saved in the waveform file.)
//=====================================================================
module SIMD_tb;

    reg        clk;
    reg  [7:0] a, b;
    reg        cin0, cin1, SIMD_MODE;
    wire [7:0] sum;
    wire       cout0, cout1;

    // expected values
    reg [8:0]  full;                 // 8-bit sum with carry
    reg [4:0]  low, high;            // lower / upper nibble sums with carry
    reg [7:0]  exp_sum;
    reg        exp_cout0, exp_cout1;

    integer    checks, errors, i;
    reg [31:0] r;                    // random number
    reg [8*28-1:0] test_name;        // text label, visible in the waveform

    // The circuit under test
    SIMD dut (.clk(clk), .a(a), .b(b), .cin0(cin0), .cin1(cin1),
              .SIMD_MODE(SIMD_MODE), .sum(sum), .cout0(cout0), .cout1(cout1));

    // Clock: period 10 ns
    initial clk = 0;
    always #5 clk = ~clk;

    // One test: apply inputs, wait for the result, check it
    task test;
        input [7:0]      in_a;
        input [7:0]      in_b;
        input            in_c0;
        input            in_c1;
        input            in_mode;
        input [8*28-1:0] name;
        begin
            @(negedge clk);              // change inputs on the falling edge
            a = in_a;  b = in_b;  cin0 = in_c0;  cin1 = in_c1;  SIMD_MODE = in_mode;
            test_name = name;
            @(posedge clk);              // inputs captured
            @(posedge clk);              // result captured
            #1;

            // work out the expected answer
            if (in_mode == 0) begin                     // 8-bit mode
                full      = in_a + in_b + in_c0;
                exp_sum   = full[7:0];
                exp_cout0 = 0;
                exp_cout1 = full[8];
            end else begin                              // two 4-bit adders
                low       = in_a[3:0] + in_b[3:0] + in_c0;
                high      = in_a[7:4] + in_b[7:4] + in_c1;
                exp_sum   = {high[3:0], low[3:0]};
                exp_cout0 = low[4];
                exp_cout1 = high[4];
            end

            // compare
            checks = checks + 1;
            if ({cout1, cout0, sum} !== {exp_cout1, exp_cout0, exp_sum}) begin
                errors = errors + 1;
                $display("ERROR mode=%b a=%h b=%h cin0=%b cin1=%b : got cout1=%b cout0=%b sum=%h, expected cout1=%b cout0=%b sum=%h",
                         in_mode, in_a, in_b, in_c0, in_c1,
                         cout1, cout0, sum, exp_cout1, exp_cout0, exp_sum);
            end
        end
    endtask

    initial begin
        checks = 0;  errors = 0;
        a = 0;  b = 0;  cin0 = 0;  cin1 = 0;  SIMD_MODE = 0;
        test_name = "start";

        $dumpfile("SIMD_tb.vcd");
        $dumpvars(0, SIMD_tb);

        // ---------- MODE 0 : one 8-bit adder ----------
        //   test(a, b, cin0, cin1, mode, "name")
        test(8'h00, 8'h00, 0, 0, 0, "M0 00+00");
        test(8'hFF, 8'h00, 0, 0, 0, "M0 FF+00 cin0=0");
        test(8'hFF, 8'h00, 1, 0, 0, "M0 FF+00 cin0=1 (worst)");
        test(8'hFF, 8'h00, 0, 0, 0, "M0 FF+00 cin0=0 again");
        test(8'h0F, 8'h01, 0, 0, 0, "M0 0F+01 carry crosses");
        test(8'hFF, 8'hFF, 1, 0, 0, "M0 FF+FF+1 max");
        test(8'h55, 8'hAA, 0, 0, 0, "M0 55+AA");
        test(8'hAA, 8'h55, 1, 0, 0, "M0 AA+55 cin0=1");
        test(8'h00, 8'h00, 1, 1, 0, "M0 cin1 is ignored");

        // ---------- MODE 1 : two 4-bit adders ----------
        test(8'h0F, 8'h01, 0, 0, 1, "M1 0F+01 no crossing");
        test(8'hFF, 8'h00, 0, 0, 1, "M1 FF+00 cin0=0");
        test(8'hFF, 8'h00, 1, 0, 1, "M1 FF+00 cin0=1 blocked");
        test(8'hF0, 8'h10, 0, 0, 1, "M1 F0+10 upper only");
        test(8'hFF, 8'hFF, 1, 1, 1, "M1 FF+FF both cin=1");
        test(8'h00, 8'h00, 0, 1, 1, "M1 cin1=1 upper only");
        test(8'h5A, 8'hA5, 0, 0, 1, "M1 5A+A5");
        test(8'h37, 8'h89, 1, 0, 1, "M1 37+89 cin0=1");

        // ---------- Same numbers, switching the mode ----------
        test(8'h0F, 8'h01, 0, 0, 0, "SW mode 0");
        test(8'h0F, 8'h01, 0, 0, 1, "SW mode 1");
        test(8'h0F, 8'h01, 0, 0, 0, "SW mode 0");
        test(8'h0F, 8'h01, 0, 0, 1, "SW mode 1");

        $dumpoff;                        // stop saving the waveform

        // ---------- 5000 random tests (random mode, cin0, cin1) ----------
        for (i = 0; i < 5000; i = i + 1) begin
            r = $random;
            test(r[7:0], r[15:8], r[16], r[17], r[18], "random");
        end

        // ---------- Summary ----------
        $display("--------------------------------------------------");
        $display("SIMD_tb : %0d checks, %0d errors", checks, errors);
        if (errors == 0) $display("SIMD_tb : PASS");
        else             $display("SIMD_tb : FAIL");
        $display("--------------------------------------------------");
        $finish;
    end

endmodule
