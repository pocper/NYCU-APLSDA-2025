module lab05(
    CLOCK_50,
    SW,
    LEDR,
    HEX0,
    HEX1,
    HEX2,
    HEX3,
);
    // ===========================================================
    // Input & Output
    // ===========================================================
    input CLOCK_50;
    input  [9:0] SW;
    output [9:0] LEDR;
    output [6:0] HEX0;
    output [6:0] HEX1;
    output [6:0] HEX2;
    output [6:0] HEX3;

    // ===========================================================
    // Register & wire
    // ===========================================================
    reg  [25:0] cnt_50M;
    wire clk_1Hz;
    reg  [4:0] address;
    reg  [4:0] addr_read_q;
    wire [4:0] addr_write;
    wire [4:0] addr_read_d;
    reg  [7:0] DO_q;
	wire [7:0] DO_d, DI;
	reg        WE;
	wire [7:0] q;

    // ===========================================================
    // Design
    // ===========================================================
    RAM_32x8 u_RAM_32x8(
        .clock(CLOCK_50),
        .address(address),
        .data(DI),
        .wren(WE),
        .q(DO_d)
    );

    Num2SegDecoder u_Num2SegDecoder_0(
        .num(DO_q[3:0]), .seg(HEX0)
    );
    Num2SegDecoder u_Num2SegDecoder_1(
        .num(DO_q[7:4]), .seg(HEX1)
    );
    Num2SegDecoder u_Num2SegDecoder_2(
        .num(addr_read_q[3:0]), .seg(HEX2)
    );
    Num2SegDecoder u_Num2SegDecoder_3(
        .num({3'b0, addr_read_q[4]}), .seg(HEX3)
    );

    assign addr_write = SW[4:0];
    assign DI = {4'b0, SW[8:5]};
    assign LEDR[0] = SW[9];

    assign clk_1Hz = (cnt_50M==26'd49_999_999);
    always @(posedge CLOCK_50) begin
        cnt_50M <= clk_1Hz?26'b0:(cnt_50M + 26'b1);
    end

    assign addr_read_d = addr_read_q + 5'b1;
    always @(posedge CLOCK_50) begin
        WE <= clk_1Hz?SW[9]:1'b0;
        address <= clk_1Hz?addr_write:addr_read_q;

        if(clk_1Hz) begin
            addr_read_q <= addr_read_d;
        end
    end

    always @(posedge CLOCK_50) begin
        DO_q <= DO_d;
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