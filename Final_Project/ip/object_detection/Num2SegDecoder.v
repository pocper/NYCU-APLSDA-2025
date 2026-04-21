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