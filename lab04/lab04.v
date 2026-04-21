module lab04(
    KEY,
    SW,
    HEX0
);
    // ===========================================================
    // Input & Output
    // ===========================================================
    input  [3:0] KEY;
    input  [9:0] SW;
    output [6:0] HEX0;

    // ===========================================================
    // Parameter & Integer
    // ===========================================================
    localparam  mode_incr_0 = 2'd0, // +0
                mode_incr_1 = 2'd1, // +1
                mode_incr_2 = 2'd2, // +2
                mode_decr_1 = 2'd3; // -1
    // ===========================================================
    // Register & wire
    // ===========================================================
    wire clk, rst_n;
    wire [1:0] mode;
    reg [3:0] cnt_q;
    reg [3:0] cnt_d;
    reg [3:0] B;
    wire [3:0] Y; // Y = cnt_q + B

    // ===========================================================
    // Design
    // ===========================================================
    assign clk   = KEY[0]; // negative edge trigger
    assign rst_n = SW[0];  // negative edge trigger
    assign mode  = SW[2:1];

    Num2SegDecoder u_Num2SegDecoder(.num(cnt_q), .seg(HEX0));

    // Design - Counter
    always @(negedge clk or negedge rst_n) begin
        if(!rst_n) begin
            cnt_q <= 'b0;
        end
        else begin
            cnt_q <= cnt_d;
        end
    end

    always @(*) begin
        case(mode)
            mode_incr_0: begin
                cnt_d = Y;
            end
            mode_incr_1: begin
                cnt_d = (cnt_q==4'd9)?4'd0:Y;
            end
            mode_incr_2: begin
                cnt_d = (cnt_q[3])?cnt_q[0]:Y;
            end
            mode_decr_1: begin
                cnt_d = (cnt_q==4'd0)?4'd9:Y;
            end
        endcase
    end

    // Design - Adder
    assign Y = cnt_q + B;
    always @(*) begin
        case(mode)
            mode_incr_0: B = 4'd0;
            mode_incr_1: B = 4'd1;
            mode_incr_2: B = 4'd2;
            mode_decr_1: B = 4'd15; // (signed)(-1) = (unsigned)(15)
        endcase
    end
endmodule

module Num2SegDecoder(num, seg);
    input [3:0] num;
    output reg [6:0] seg;
    always @(*) begin
        case(num)
            'h0 : seg = 7'b1000000;
            'h1 : seg = 7'b1111001;
            'h2 : seg = 7'b0100100;
            'h3 : seg = 7'b0110000;
            'h4 : seg = 7'b0011001;
            'h5 : seg = 7'b0010010;
            'h6 : seg = 7'b0000010;
            'h7 : seg = 7'b1111000;
            'h8 : seg = 7'b0000000;
            'h9 : seg = 7'b0011000;
            'ha : seg = 7'b0001000;
            'hb : seg = 7'b0000011;
            'hc : seg = 7'b1000110;
            'hd : seg = 7'b0100001;
            'he : seg = 7'b0000110;
            'hf : seg = 7'b0001110;
        endcase
    end
endmodule