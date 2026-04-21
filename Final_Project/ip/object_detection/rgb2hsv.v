module rgb2hsv(
    input            clk,
    input            rst_n,
    input            in_valid,
    input      [7:0] img_R,
    input      [7:0] img_G,
    input      [7:0] img_B,
    output reg       out_valid,
    output reg [7:0] img_H,
    output reg [7:0] img_S,
    output reg [7:0] img_V
);

// ===============================================================
// Formula
// ===============================================================
// 1. Convert the range from RGB to HSV
// R = R / 255
// G = G / 255
// B = B / 255

// 2. Calculation
// V = max(R, G, B)
// m = min(R, G, B)

// if V ≠ 0:
//     S = (V - m) / V
// else:
//     S = 0

// if V = R:
//     H = 60 x (G - B) / (V - m)
// else if V = G:
//     H = 120 + 60 x (B - R) / (V - m)
// else if V = B:
//     H = 240 + 60 x (R - G) / (V - m)

// 3. Covert from floating point to integer
// H = H / 2
// S = S * 255
// V = V * 255

// ===============================================================
// Reg & Wire Declaration
// ===============================================================
reg in_valid_q;
reg in_valid_q_q;
reg in_valid_q_q_q;
reg in_valid_q_q_q_q;

wire is_img_R_eq_img_RGB_max_d;
wire is_img_G_eq_img_RGB_max_d;
wire is_img_B_eq_img_RGB_max_d;
reg  is_img_R_eq_img_RGB_max_q;
reg  is_img_G_eq_img_RGB_max_q;
// reg  is_img_B_eq_img_RGB_max_q;
reg  is_img_R_eq_img_RGB_max_q_q;
reg  is_img_G_eq_img_RGB_max_q_q;
// reg  is_img_B_eq_img_RGB_max_q_q;

reg  [7:0] img_R_q, img_G_q, img_B_q;

reg  [7:0] img_RGB_max_d, img_RGB_min_d; // 0~255
reg  [7:0] img_RGB_max_q, img_RGB_min_q;
reg  [7:0] img_RGB_max_q_q;
reg  [7:0] img_RGB_max_q_q_q;
reg  [7:0] img_RGB_max_q_q_q_q;

wire signed [8:0] img_G_minus_B_d, img_B_minus_R_d, img_R_minus_G_d; // -255~255
reg signed  [8:0] img_G_minus_B_q, img_B_minus_R_q, img_R_minus_G_q;

wire  [7:0] img_RGB_max_minus_min_d; // 0~255
reg   [7:0] img_RGB_max_minus_min_q;
reg   [7:0] img_RGB_max_minus_min_q_q;
wire  [15:0] img_RGB_max_minus_min_255x_d; // 0~65025
reg   [15:0] img_RGB_max_minus_min_255x_q;

wire signed [14:0] img_G_minus_B_60x_d, img_B_minus_R_60x_d, img_R_minus_G_60x_d; // -15300~15300
reg signed [14:0] img_G_minus_B_60x_q, img_B_minus_R_60x_q, img_R_minus_G_60x_q;

wire signed [9:0] img_G_minus_B_60x_div_img_RGB_max_minus_min_d;
wire signed [9:0] img_B_minus_R_60x_div_img_RGB_max_minus_min_d;
wire signed [9:0] img_R_minus_G_60x_div_img_RGB_max_minus_min_d;

wire [15:0] img_RGB_max_minus_min_255x_div_img_RGB_max;

reg signed [9:0] img_H_signed_d; // -360~360
reg signed [9:0] img_H_signed_q;
wire       [8:0] img_H_unsigned_d;

wire [7:0] img_H_d, img_S_d, img_V_d;


// ===============================================================
// Design
// ===============================================================
// Pipeline 1
// Calculate : img_G_minus_B_d / img_B_minus_R_d / img_R_minus_G_d
assign img_G_minus_B_d = ({1'b0, img_G} - img_B);
assign img_B_minus_R_d = ({1'b0, img_B} - img_R);
assign img_R_minus_G_d = ({1'b0, img_R} - img_G);

always @(*) begin
    if((img_R >= img_G) && (img_R >= img_B)) begin
        img_RGB_max_d = img_R;
    end
    else if((img_G >= img_R) && (img_G >= img_B)) begin
        img_RGB_max_d = img_G;
    end
    else begin
        img_RGB_max_d = img_B;
    end
end

always @(*) begin
    if((img_R <= img_G) && (img_R <= img_B)) begin
        img_RGB_min_d = img_R;
    end
    else if((img_G <= img_R) && (img_G <= img_B)) begin
        img_RGB_min_d = img_G;
    end
    else begin
        img_RGB_min_d = img_B;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        img_R_q <= 'b0;
        img_G_q <= 'b0;
        img_B_q <= 'b0;
        in_valid_q <= 'b0;

        img_G_minus_B_q <= 'b0;
        img_B_minus_R_q <= 'b0;
        img_R_minus_G_q <= 'b0;

        img_RGB_max_q <= 'b0;
        img_RGB_min_q <= 'b0;
    end
    else begin
        img_R_q <= img_R;
        img_G_q <= img_G;
        img_B_q <= img_B;
        in_valid_q <= in_valid;

        img_G_minus_B_q <= img_G_minus_B_d;
        img_B_minus_R_q <= img_B_minus_R_d;
        img_R_minus_G_q <= img_R_minus_G_d;

        img_RGB_max_q <= img_RGB_max_d;
        img_RGB_min_q <= img_RGB_min_d;
    end
end

// Pipeline 2
// Calculate : img_RGB_max_minus_min_d / img_G_minus_B_60x_d / img_B_minus_R_60x_d / img_R_minus_G_60x_d
assign is_img_R_eq_img_RGB_max_d = (img_R_q==img_RGB_max_q);
assign is_img_G_eq_img_RGB_max_d = (img_G_q==img_RGB_max_q);
// assign is_img_B_eq_img_RGB_max_d = (img_B_q==img_RGB_max_q);

assign img_RGB_max_minus_min_d = (img_RGB_max_q - img_RGB_min_q);
assign img_RGB_max_minus_min_255x_d = ({img_RGB_max_minus_min_d, 8'b0} - img_RGB_max_minus_min_d);

assign img_G_minus_B_60x_d = (15'd60*img_G_minus_B_q);
assign img_B_minus_R_60x_d = (15'd60*img_B_minus_R_q);
assign img_R_minus_G_60x_d = (15'd60*img_R_minus_G_q);

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        img_RGB_max_minus_min_q <= 'b0;
        img_G_minus_B_60x_q <= 'b0;
        img_B_minus_R_60x_q <= 'b0;
        img_R_minus_G_60x_q <= 'b0;

        in_valid_q_q <= 'b0;

        is_img_R_eq_img_RGB_max_q <= 'b0;
        is_img_G_eq_img_RGB_max_q <= 'b0;
        // is_img_B_eq_img_RGB_max_q <= 'b0;
        img_RGB_max_q_q <= 'b0;
        img_RGB_max_minus_min_255x_q <= 'b0;
    end
    else begin
        img_RGB_max_minus_min_q <= img_RGB_max_minus_min_d;
        img_G_minus_B_60x_q <= img_G_minus_B_60x_d;
        img_B_minus_R_60x_q <= img_B_minus_R_60x_d;
        img_R_minus_G_60x_q <= img_R_minus_G_60x_d;
        img_RGB_max_minus_min_255x_q <= img_RGB_max_minus_min_255x_d;

        in_valid_q_q <= in_valid_q;
        is_img_R_eq_img_RGB_max_q <= is_img_R_eq_img_RGB_max_d;
        is_img_G_eq_img_RGB_max_q <= is_img_G_eq_img_RGB_max_d;
        // is_img_B_eq_img_RGB_max_q <= is_img_B_eq_img_RGB_max_d;
        img_RGB_max_q_q <= img_RGB_max_q;
    end
end

// Pipeline 3
// Pipeline Output : 1 cycle delay
divider_16_8_bits u_divider_15_8_bits_1(
	.clock(clk),
	.numer(img_G_minus_B_60x_q),
	.denom(img_RGB_max_minus_min_q),
	.quotient(img_G_minus_B_60x_div_img_RGB_max_minus_min_d)
);
divider_16_8_bits u_divider_15_8_bits_2(
	.clock(clk),
	.numer(img_B_minus_R_60x_q),
	.denom(img_RGB_max_minus_min_q),
	.quotient(img_B_minus_R_60x_div_img_RGB_max_minus_min_d)
);
divider_16_8_bits u_divider_15_8_bits_3(
	.clock(clk),
	.numer(img_R_minus_G_60x_q),
	.denom(img_RGB_max_minus_min_q),
	.quotient(img_R_minus_G_60x_div_img_RGB_max_minus_min_d)
);

// Pipeline Output : 2 cycle delay
divider_16_8_bits u_divider_16_8_bits(
	.clock(clk),
	.numer(img_RGB_max_minus_min_255x_q),
	.denom(img_RGB_max_q_q),
	.quotient(img_RGB_max_minus_min_255x_div_img_RGB_max)
);

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        in_valid_q_q_q <= 'b0;
        is_img_R_eq_img_RGB_max_q_q <= 'b0;
        is_img_G_eq_img_RGB_max_q_q <= 'b0;
        // is_img_B_eq_img_RGB_max_q_q <= 'b0;
        img_RGB_max_q_q_q <= 'b0;
        img_RGB_max_minus_min_q_q <= 'b0;
    end
    else begin
        in_valid_q_q_q <= in_valid_q_q;
        is_img_R_eq_img_RGB_max_q_q <= is_img_R_eq_img_RGB_max_q;
        is_img_G_eq_img_RGB_max_q_q <= is_img_G_eq_img_RGB_max_q;
        // is_img_B_eq_img_RGB_max_q_q <= is_img_B_eq_img_RGB_max_q;
        img_RGB_max_q_q_q <= img_RGB_max_q_q;
        
        img_RGB_max_minus_min_q_q <= img_RGB_max_minus_min_q;
    end
end

// Pipeline 4
always @(*) begin
    if(img_RGB_max_minus_min_q_q==0) begin
        img_H_signed_d = 0;
    end
    else begin
        if(is_img_R_eq_img_RGB_max_q_q) begin
            img_H_signed_d =   0 + img_G_minus_B_60x_div_img_RGB_max_minus_min_d;
        end
        else if(is_img_G_eq_img_RGB_max_q_q) begin
            img_H_signed_d = 120 + img_B_minus_R_60x_div_img_RGB_max_minus_min_d;
        end
        else begin
            img_H_signed_d = 240 + img_R_minus_G_60x_div_img_RGB_max_minus_min_d;
        end
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        img_H_signed_q <= 'b0;
        img_RGB_max_q_q_q_q <= 'b0;
        in_valid_q_q_q_q <= 'b0;
    end
    else begin
        img_H_signed_q <= img_H_signed_d;
        
        img_RGB_max_q_q_q_q <= img_RGB_max_q_q_q;
        in_valid_q_q_q_q <= in_valid_q_q_q;
    end
end

// Pipeline 5
assign img_H_unsigned_d = img_H_signed_q[9]?(img_H_signed_q+10'd360):img_H_signed_q;
assign img_H_d = img_H_unsigned_d[1+:8];
assign img_S_d = (img_RGB_max_q_q_q_q==0)?8'b0:img_RGB_max_minus_min_255x_div_img_RGB_max[7:0];
assign img_V_d = img_RGB_max_q_q_q_q;

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        out_valid <= 'b0;
        img_H <= 'b0;
        img_S <= 'b0;
        img_V <= 'b0;
    end
    else begin
        out_valid <= in_valid_q_q_q_q;
        img_H     <= img_H_d;
        img_S     <= img_S_d;
        img_V     <= img_V_d;
    end
end
endmodule