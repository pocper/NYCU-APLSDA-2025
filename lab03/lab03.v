module lab03(
    KEY,
    SW,
    LEDR,
    HEX3,
    HEX2,
    HEX1,
    HEX0
);
    // ===========================================================
    // Input
    // ===========================================================
    input  [3:0] KEY;
    input  [9:0] SW;
    output [9:0] LEDR;
    output [6:0] HEX3;
    output [6:0] HEX2;
    output [6:0] HEX1;
    output [6:0] HEX0;
    // ===========================================================
    // Register & wire
    // ===========================================================
    wire clk, rst_n, sel, mode;
    wire WE, sel_group;
    wire [7:0] in_data;
    reg  [7:0] A, B, C, D;
    wire [7:0] mult_a[1:0], mult_b[1:0];
    wire [15:0] mult_y[1:0];
    wire [15:0] adder_a, adder_b, adder_y;
    reg [3:0] num0, num1, num2, num3;
    wire adder_cout;
    // ===========================================================
    // Design
    // ===========================================================
    // Input - Signal
    assign rst_n     = KEY[0]; // active low
    assign clk       = KEY[1]; // negedge trigger
    assign sel       = KEY[2]; // sel=1, A/C; sel=0, B/D
    assign mode      = KEY[3]; // mode=1, A/B/C/D; sel=0, S
    assign WE        = SW[9];
    assign sel_group = SW[8]; //sel_group=1, C/D; sel_group=0, A/B
    assign in_data   = SW[7:0];
    always @(negedge clk or negedge rst_n) begin
        if(!rst_n) begin
            A <= 'b0;
            B <= 'b0;
            C <= 'b0;
            D <= 'b0;
        end
        else begin
            if(WE) begin
                case({sel_group, sel})
                    2'b00: B <= in_data;
                    2'b01: A <= in_data;
                    2'b10: D <= in_data;
                    2'b11: C <= in_data;
                endcase
            end
        end
    end

    // Input - Calculation
    assign mult_a[0] = A;
    assign mult_b[0] = B;
    assign mult_a[1] = C;
    assign mult_b[1] = D;
    assign adder_a = mult_y[0];
    assign adder_b = mult_y[1];

    genvar i;
    generate
        for(i=0;i<2;i=i+1) begin:mult
            lpm_mult_8x8 u_mult(
                .dataa(mult_a[i]),
                .datab(mult_b[i]),
                .result(mult_y[i])
            );
        end
    endgenerate

    lpm_add_16 u_adder(
        .dataa(adder_a),
        .datab(adder_b),
        .cout(adder_cout),
        .result(adder_y)
    );

    // Output - Segment(A/B/C/D/S)
    Num2SegDecoder u_decoder0(.num(num0), .seg(HEX0));
    Num2SegDecoder u_decoder1(.num(num1), .seg(HEX1));
    Num2SegDecoder u_decoder2(.num(num2), .seg(HEX2));
    Num2SegDecoder u_decoder3(.num(num3), .seg(HEX3));
    always @(*) begin
        if(mode) begin
            num3 = (sel_group)?C[4+:4]:A[4+:4];
            num2 = (sel_group)?C[0+:4]:A[0+:4];
            num1 = (sel_group)?D[4+:4]:B[4+:4];
            num0 = (sel_group)?D[0+:4]:B[0+:4];
        end
        else begin
            num3 = adder_y[12+:4];
            num2 = adder_y[8+:4];
            num1 = adder_y[4+:4];
            num0 = adder_y[0+:4];
        end
    end
    // Output - LED(overflow)
    assign LEDR[9] = adder_cout;

    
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