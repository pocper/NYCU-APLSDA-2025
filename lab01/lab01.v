module lab01 (
    SW,
    HEX0,
    HEX1,
    HEX2,
    HEX3,
    HEX4,
    HEX5,
    LEDR
);
    input [9:0] SW;
    output [6:0] HEX0;
    output [6:0] HEX1;
    output [6:0] HEX2;
    output [6:0] HEX3;
    output [6:0] HEX4;
    output [6:0] HEX5;
    output [9:0] LEDR;

    wire [3:0] a, b;
    wire cin;
    wire [3:0] sum_4;
    wire cout;
    wire [4:0] sum_5;
    wire [3:0] sum_units, sum_tens;
    wire a_of, b_of; // of := overflow
    wire [3:0] a_units, b_units;

    assign a = SW[3:0];
    assign b = SW[7:4];
    assign cin = SW[8];

    assign sum_5 = {cout, sum_4};
    assign sum_tens = sum_5/10;
    assign sum_units = sum_5%10;
    assign a_units = a%10;
    assign b_units = b%10;
    assign a_of = (a>9);
    assign b_of = (b>9);
    FullAdder_4bits adder1(.a(a), .b(b), .cin(cin), .sum(sum_4), .cout(cout));
    Num2SegDecoder decoder1(a_units, HEX0);
    Num2SegDecoder decoder2({{3{~a_of}}, 1'b1}, HEX1);
    Num2SegDecoder decoder3(b_units, HEX2);
    Num2SegDecoder decoder4({{3{~b_of}}, 1'b1}, HEX3);
    Num2SegDecoder decoder5(sum_units, HEX4);
    Num2SegDecoder decoder6(sum_tens, HEX5);
    assign LEDR[9] = (a_of | b_of);
endmodule


module Num2SegDecoder (
    num,
    seg
);
    input [3:0] num;
    output [6:0] seg;

    Mux16to1_1bit Mux1(16'b111111_0000010010, num, seg[0]);
    Mux16to1_1bit Mux2(16'b111111_0001100000, num, seg[1]);
    Mux16to1_1bit Mux3(16'b111111_0000000100, num, seg[2]);
    Mux16to1_1bit Mux4(16'b111111_1010010010, num, seg[3]);
    Mux16to1_1bit Mux5(16'b111111_1010111010, num, seg[4]);
    Mux16to1_1bit Mux6(16'b111111_0010001110, num, seg[5]);
    Mux16to1_1bit Mux7(16'b111111_0010000011, num, seg[6]);
endmodule

module Mux2to1_1bit(X, sel, Y);
    input [1:0] X;
    input sel;
    output Y;
    assign Y = (sel & X[1]) | (~sel & X[0]);
endmodule

module Mux4to1_1bit(X, sel, Y);
    input [3:0] X;
    input [1:0] sel;
    output Y;

    wire [1:0] Y_mux2to1;
    Mux2to1_1bit Mux1(X[0+:2], sel[0], Y_mux2to1[0]);
    Mux2to1_1bit Mux2(X[2+:2], sel[0], Y_mux2to1[1]);
    Mux2to1_1bit Mux3(Y_mux2to1, sel[1], Y);
endmodule

module Mux8to1_1bit(X, sel, Y);
    input [7:0] X;
    input [2:0] sel;
    output Y;

    wire [1:0] Y_mux4to1;
    Mux4to1_1bit Mux1(X[0+:4], sel[1:0], Y_mux4to1[0]);
    Mux4to1_1bit Mux2(X[4+:4], sel[1:0], Y_mux4to1[1]);
    Mux2to1_1bit Mux3(Y_mux4to1, sel[2], Y);
endmodule

module Mux16to1_1bit(X, sel, Y);
    input [15:0] X;
    input [3:0] sel;
    output Y;

    wire [1:0] Y_mux8to1;
    Mux8to1_1bit Mux1(X[0+:8], sel[2:0], Y_mux8to1[0]);
    Mux8to1_1bit Mux2(X[8+:8], sel[2:0], Y_mux8to1[1]);
    Mux2to1_1bit Mux3(Y_mux8to1, sel[3], Y);
endmodule

module FullAdder_1bit(a, b, cin, sum, cout);
    input a, b, cin;
    output sum, cout;
    wire a_xor_b;
    assign a_xor_b = a ^ b;
    assign sum = cin ^ a_xor_b;
    assign cout = (a_xor_b & cin) | (~a_xor_b & b);
endmodule

module FullAdder_4bits(a, b, cin, sum, cout);
    input [3:0] a, b;
    input cin;
    output [3:0] sum;
    output cout;

    wire [3:0] cout_tmp;
    FullAdder_1bit adder1(a[0], b[0], cin,         sum[0], cout_tmp[0]);
    FullAdder_1bit adder2(a[1], b[1], cout_tmp[0], sum[1], cout_tmp[1]);
    FullAdder_1bit adder3(a[2], b[2], cout_tmp[1], sum[2], cout_tmp[2]);
    FullAdder_1bit adder4(a[3], b[3], cout_tmp[2], sum[3], cout);
endmodule