module lab02 (
    CLOCK_50,
    SW,
    HEX0,
    HEX1,
    HEX2,
    HEX3,
    HEX4,
    HEX5
);
    input CLOCK_50;
    input [9:0] SW;
    output [6:0] HEX0;
    output [6:0] HEX1;
    output [6:0] HEX2;
    output [6:0] HEX3;
    output [6:0] HEX4;
    output [6:0] HEX5;

    reg clk_05Hz;
    reg [4:0] hr; // 0~23
    reg [5:0] min, sec; // 0~59
    reg [24:0] cnt;
    reg set_q;
    wire set;
    wire set_d, sel;
    wire is_sec_eq_59, is_min_eq_59, is_hr_eq_23;
    wire is_SW8_posedge;
    wire [3:0] hr_tens, hr_units;
    wire [3:0] min_tens, min_units;
    wire [3:0] sec_tens, sec_units;

    // Input
    assign set_d = SW[8];
    assign sel = SW[9]; // sel = 1 -> hour, sel = 0 -> minute

    // Segment
    Num2SegDecoder seg1(.num(hr_tens),   .seg(HEX5));
    Num2SegDecoder seg2(.num(hr_units),  .seg(HEX4));
    Num2SegDecoder seg3(.num(min_tens),  .seg(HEX3));
    Num2SegDecoder seg4(.num(min_units), .seg(HEX2));
    Num2SegDecoder seg5(.num(sec_tens),  .seg(HEX1));
    Num2SegDecoder seg6(.num(sec_units), .seg(HEX0));

    // Frequency Divider
    always @(posedge CLOCK_50) begin
        if(cnt == (25'd25_000_000 - 1)) begin
            cnt <= 'b0;
            clk_05Hz <= ~clk_05Hz;
        end
        else begin
            cnt <= cnt + 25'b1;
        end
    end

    // Posedge Trigger
    assign set = (set_d & !set_q);
    always @(posedge clk_05Hz) begin
        set_q <= set_d;
    end


    // Timer - second
    assign sec_tens  = sec/4'd10;
    assign sec_units = sec%4'd10;
    assign is_sec_eq_59 = (sec==6'd59);
    always @(posedge clk_05Hz) begin
        sec <= is_sec_eq_59?6'd0:(sec+6'd1);
    end

    // Timer - minute
    assign min_tens  = min/4'd10;
    assign min_units = min%4'd10;
    assign is_min_eq_59 = (min==6'd59);
    always @(posedge clk_05Hz) begin
        if(set & !sel) begin
            min <= SW[5:0];
        end
        else begin
            if(is_sec_eq_59) begin
                min <= is_min_eq_59?6'd0:(min+1);
            end
        end 
    end

    // Timer - hour
    assign hr_tens  = hr/4'd10;
    assign hr_units = hr%4'd10;
    assign is_hr_eq_23 = (hr==5'd23);
    always @(posedge clk_05Hz) begin
        if(set & sel) begin
            hr <= SW[4:0];
        end
        else begin
            if(is_min_eq_59 & is_sec_eq_59) begin
                hr <= is_hr_eq_23?5'd0:(hr+1);
            end
        end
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
            default: seg = {7{1'b1}};
        endcase
    end
endmodule