module object_detection(
    input         clk,
    input         rst_n,
    
    input         WR_CLK,
    input  [23:0] WR_DATA,
    input         WR,
    input         WR_LOAD,

    input         RD_CLK,
    output [23:0] RD_DATA,
    input         RD,
    input         RD_LOAD,

    output [6:0] HEX0,
    output [6:0] HEX1,
    output [6:0] HEX2,
    output [6:0] HEX3,
    output [6:0] HEX4,
    output [6:0] HEX5,

    output [9:0] LEDR,
    input  [8:0] SW,
    input  [1:0] KEY
);

//================================================================
// parameter & integer declarations
//================================================================
localparam H_SYNC_ACT = 10'd640;
localparam V_SYNC_ACT = 10'd480;

localparam LINE_WIDTH  = 10'd5;
localparam LINE_OFFSET = 10'd10;

localparam  GRID_3x3_MIN = 4'd3,
            GRID_3x3_MAX = 4'd6;

localparam  mode_mask     = 2'd0,
            mode_erosion  = 2'd1,
            mode_dilation = 2'd2,
            mode_boundary = 2'd3;

integer row, col;

localparam  state_idle  = 2'd0,
            state_write = 2'd1,
            state_read  = 2'd2,
            state_clear = 2'd3;

localparam  KEY_INCREMENT = 8'd5;

localparam  mode_H = 2'd0,
            mode_S = 2'd1,
            mode_V = 2'd2;

localparam  color_orange = 2'd0,
            color_red    = 2'd1,
            color_yellow = 2'd2;

// DEBUG = 1，生成大概僅需 5min，並且只有遮罩/修改/顯示功能
// DEBUG = 0，生成大概需要12min，具有描邊/修改/顯示功能
localparam DEBUG = 1'b1;
// localparam DEBUG = 1'b0;
// ===============================================================
// Reg & Wire Declaration
// ===============================================================
// FIFO
wire rdreq;
wire wrreq;
wire wrfull_write, rdempty_read;
wire rdempty_write, wrfull_read;
wire [11:0] rdusedw_write, wrusedw_read;
wire [23:0] DO_write;
reg  [23:0] DI_read;

// Key
reg [1:0] KEY_q;
wire is_decrease;
wire is_increase;

// Switch
wire [1:0] mode;
wire [3:0] mask_select;
wire isUpperLimit; // 1:upper, 0:lower
wire [1:0] color_select;

// Input
wire [7:0] img_R, img_G, img_B;

// gammaEncoding
wire [7:0] img_R_gamma, img_G_gamma, img_B_gamma;

// RGB2HSV
wire out_valid_rgb2hsv;
reg  rdreq_valid;
wire [7:0] img_H, img_S, img_V;

// Color Mask
wire condition_mask;
wire is_object_orange;
wire is_object_red;
wire is_object_yellow;

reg [7:0] H_lower_orange, H_upper_orange;
reg [7:0] S_lower_orange, S_upper_orange;
reg [7:0] V_lower_orange, V_upper_orange;

reg [7:0] H_lower_red, H_upper_red;
reg [7:0] S_lower_red, S_upper_red;
reg [7:0] V_lower_red, V_upper_red;

reg [7:0] H_lower_yellow, H_upper_yellow;
reg [7:0] S_lower_yellow, S_upper_yellow;
reg [7:0] V_lower_yellow, V_upper_yellow;

reg [7:0] display_H, display_S, display_V;

// RAM - mask
reg  WE_mask;
reg  [639:0] DI_mask;
wire [639:0] DO_mask;
reg  [639:0] DO_mask_q;
reg  [639:0] DO_mask_q_q;
reg  [9:0] H_Cont_mask_write, H_Cont_mask_read;
reg  [8:0] V_Cont_mask_write, V_Cont_mask_read;
wire [9:0] H_Cont_mask_read_q_decr_1;
wire [9:0] H_Cont_mask_read_q_incr_0;
wire [9:0] H_Cont_mask_read_q_incr_1;
reg  [9:0] H_Cont_mask_read_q;
reg  [8:0] V_Cont_mask_read_q;

// RAM - erosion
wire WE_erosion;
reg  [639:0] DI_erosion;
wire [639:0] DO_erosion;
reg  [639:0] DO_erosion_q;
reg  [639:0] DO_erosion_q_q;
reg  [639:0] DO_erosion_q_q_q;
reg  [639:0] DO_erosion_q_q_q_q;
reg  [8:0] V_Cont_erosion_write;
reg  [9:0] H_Cont_erosion_read;
reg  [8:0] V_Cont_erosion_read;
wire [9:0] H_Cont_erosion_read_q_decr_2;
wire [9:0] H_Cont_erosion_read_q_decr_1;
wire [9:0] H_Cont_erosion_read_q_incr_0;
wire [9:0] H_Cont_erosion_read_q_incr_1;
wire [9:0] H_Cont_erosion_read_q_incr_2;
reg  [9:0] H_Cont_erosion_read_q;
reg  [8:0] V_Cont_erosion_read_q;
// Erosion
wire [3:0] cnt_grid_erosion_9;
wire grid_erosion_nw, grid_erosion_n, grid_erosion_ne;
wire grid_erosion_w,  grid_erosion,   grid_erosion_e;
wire grid_erosion_sw, grid_erosion_s, grid_erosion_se;
wire condition_erosion;

// RAM - dilation
wire WE_dilation;
reg  [639:0] DI_dilation;
wire [639:0] DO_dilation;
reg  [639:0] DO_dilation_q;
reg  [639:0] DO_dilation_q_q;
reg  [639:0] DO_dilation_q_q_q;
reg  [639:0] DO_dilation_q_q_q_q;
reg  [8:0] V_Cont_dilation_write;
reg  [9:0] H_Cont_dilation_read;
reg  [8:0] V_Cont_dilation_read;
wire [9:0] H_Cont_dilation_read_q_decr_2;
wire [9:0] H_Cont_dilation_read_q_decr_1;
wire [9:0] H_Cont_dilation_read_q_incr_0;
wire [9:0] H_Cont_dilation_read_q_incr_1;
wire [9:0] H_Cont_dilation_read_q_incr_2;

reg  [9:0] H_Cont_dilation_read_q;
reg  [8:0] V_Cont_dilation_read_q;

// Dilation
wire grid_dilation_R0C0, grid_dilation_R0C1, grid_dilation_R0C2, grid_dilation_R0C3, grid_dilation_R0C4;
wire grid_dilation_R1C0, grid_dilation_R1C1, grid_dilation_R1C2, grid_dilation_R1C3, grid_dilation_R1C4;
wire grid_dilation_R2C0, grid_dilation_R2C1, grid_dilation_R2C2, grid_dilation_R2C3, grid_dilation_R2C4;
wire grid_dilation_R3C0, grid_dilation_R3C1, grid_dilation_R3C2, grid_dilation_R3C3, grid_dilation_R3C4;
wire grid_dilation_R4C0, grid_dilation_R4C1, grid_dilation_R4C2, grid_dilation_R4C3, grid_dilation_R4C4;

wire [4:0] cnt_grid_dilation_25;
wire condition_dilation;

// RAM - line
wire WE_line;
reg  [639:0] DI_line;
wire [639:0] DO_line;
reg  [8:0] V_Cont_line_write;
reg  [9:0] H_Cont_line_read;
reg  [8:0] V_Cont_line_read;
reg  [9:0] H_Cont_line_read_q;
reg  [8:0] V_Cont_line_read_q;

// line
wire grid_line_R0C0, grid_line_R0C1, grid_line_R0C2, grid_line_R0C3, grid_line_R0C4;
wire grid_line_R1C0, grid_line_R1C1, grid_line_R1C2, grid_line_R1C3, grid_line_R1C4;
wire grid_line_R2C0, grid_line_R2C1, grid_line_R2C2, grid_line_R2C3, grid_line_R2C4;
wire grid_line_R3C0, grid_line_R3C1, grid_line_R3C2, grid_line_R3C3, grid_line_R3C4;
wire grid_line_R4C0, grid_line_R4C1, grid_line_R4C2, grid_line_R4C3, grid_line_R4C4;

wire [4:0] cnt_grid_line_25;
wire condition_line;

// RAM - boundary
wire  WE_boundary;
reg  [639:0] DI_boundary;
wire [639:0] DO_boundary;
reg  [8:0] V_Cont_boundary_write;
reg  [9:0] H_Cont_boundary_read;
reg  [8:0] V_Cont_boundary_read;

// boundary
wire condition_boundary;
// ===============================================================
// Design
// ===============================================================
// Instance - FIFO
object_fifo u_write_fifo(
    .aclr   (WR_LOAD),
	.wrclk  (WR_CLK),
	.wrreq  (WR),
	.data   (WR_DATA),
    .wrfull (wrfull_write),
	// ------------------------
	.rdclk  (clk),
	.rdreq  (rdreq),
	.q      (DO_write),
    .rdempty(rdempty_write),
	.rdusedw(rdusedw_write)
);

object_fifo u_read_fifo(
    .aclr   (RD_LOAD),
	.wrclk  (clk),
	.wrreq  (wrreq),
	.data   (DI_read),
    .wrfull (wrfull_read),
	.wrusedw(wrusedw_read),
	// ------------------------
	.rdclk  (RD_CLK),
	.rdreq  (RD),
	.q      (RD_DATA),
    .rdempty(rdempty_read)
);

assign LEDR = {wrfull_write, rdempty_write, wrfull_read, rdempty_read};

// Instance - mask
ram_480x640_image_map u_mask(
	.clock(clk),
	.wren(WE_mask),
	.wraddress(V_Cont_mask_write),
	.data(DI_mask),
	.rdaddress(V_Cont_mask_read),
	.q(DO_mask)
);

generate
if(!DEBUG) begin
// Instance - erosion
ram_480x640_image_map u_erosion(
	.clock(clk),
	.wren(WE_erosion),
	.wraddress(V_Cont_erosion_write),
	.data(DI_erosion),
	.rdaddress(V_Cont_erosion_read),
	.q(DO_erosion)
);

// Instance - dilation
ram_480x640_image_map u_dilation(
	.clock(clk),
	.wren(WE_dilation),
	.wraddress(V_Cont_dilation_write),
	.data(DI_dilation),
	.rdaddress(V_Cont_dilation_read),
	.q(DO_dilation)
);

// Instance - line
ram_480x640_image_map u_line(
	.clock(clk),
	.wren(WE_line),
	.wraddress(V_Cont_line_write),
	.data(DI_line),
	.rdaddress(V_Cont_line_read),
	.q(DO_line)
);

// Instance - boundary
ram_480x640_image_map u_boundary(
	.clock(clk),
	.wren(WE_boundary),
	.wraddress(V_Cont_boundary_write),
	.data(DI_boundary),
	.rdaddress(V_Cont_boundary_read),
	.q(DO_boundary)
);
end
endgenerate

// Design - FIFO(read)
assign img_R = DO_write[16+:8];
assign img_G = DO_write[8+:8];
assign img_B = DO_write[0+:8];

assign rdreq = (!rdempty_write);
always @(posedge clk) begin
    rdreq_valid <= rdreq;
end

// Instance - gammaEncoding
gammaEncoding u_gammaEncoding_R(
    .in_RGB(img_R),
    .out_gamma(img_R_gamma)
);
gammaEncoding u_gammaEncoding_G(
    .in_RGB(img_G),
    .out_gamma(img_G_gamma)
);
gammaEncoding u_gammaEncoding_B(
    .in_RGB(img_B),
    .out_gamma(img_B_gamma)
);

// Instance - RGB2HSV
rgb2hsv u_rgb2hsv(
    .clk(clk),
    .rst_n(rst_n),
    .in_valid(rdreq_valid),
    .img_R(img_R_gamma),
    .img_G(img_G_gamma),
    .img_B(img_B_gamma),
    .out_valid(out_valid_rgb2hsv),
    .img_H(img_H),
    .img_S(img_S),
    .img_V(img_V)
);

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        KEY_q <= 2'b11;
    end
    else begin
        KEY_q <= KEY;
    end
end

assign is_increase = (KEY[1] && !KEY_q[1]);
assign is_decrease = (KEY[0] && !KEY_q[0]);

// Switch
assign isUpperLimit = SW[8];
assign mode = SW[7:6];
assign color_select = SW[5:4];
assign mask_select = SW[3:0];

// Design - Color Mask
assign is_object_orange = ( (H_lower_orange <= img_H) && (img_H <= H_upper_orange) &&
                            (S_lower_orange <= img_S) && (img_S <= S_upper_orange) &&
                            (V_lower_orange <= img_V) && (img_V <= V_upper_orange));

assign is_object_red = (   (((H_lower_red <= img_H) && (img_H <=180)) ||
                            ((0 <= img_H) && (img_H <= H_upper_red))) &&
                            (S_lower_red <= img_S) && (img_S <= S_upper_red) &&
                            (V_lower_red <= img_V) && (img_V <= V_upper_red));

assign is_object_yellow = ( (H_lower_yellow <= img_H) && (img_H <= H_upper_yellow) &&
                            (S_lower_yellow <= img_S) && (img_S <= S_upper_yellow) &&
                            (V_lower_yellow <= img_V) && (img_V <= V_upper_yellow));

// 橘色乒乓球
// (5~20, 30~105, 100~255) 暗光可以
// (5~30, 15~110, 230~255) 亮光可以
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        H_lower_orange <= 5; 
        H_upper_orange <= 30;

        S_lower_orange <= 15;
        S_upper_orange <= 110;

        V_lower_orange <= 230;
        V_upper_orange <= 255;
    end
    else begin
        if(is_increase && color_select==color_orange) begin
            case({isUpperLimit, mode})
                {1'b0, mode_H}: H_lower_orange <= (({1'b0,H_lower_orange}+KEY_INCREMENT)<=180)?(H_lower_orange + KEY_INCREMENT):8'd180;
                {1'b0, mode_S}: S_lower_orange <= (({1'b0,S_lower_orange}+KEY_INCREMENT)<=255)?(S_lower_orange + KEY_INCREMENT):8'd255;
                {1'b0, mode_V}: V_lower_orange <= (({1'b0,V_lower_orange}+KEY_INCREMENT)<=255)?(V_lower_orange + KEY_INCREMENT):8'd255;
                {1'b1, mode_H}: H_upper_orange <= (({1'b0,H_upper_orange}+KEY_INCREMENT)<=180)?(H_upper_orange + KEY_INCREMENT):8'd180;
                {1'b1, mode_S}: S_upper_orange <= (({1'b0,S_upper_orange}+KEY_INCREMENT)<=255)?(S_upper_orange + KEY_INCREMENT):8'd255;
                {1'b1, mode_V}: V_upper_orange <= (({1'b0,V_upper_orange}+KEY_INCREMENT)<=255)?(V_upper_orange + KEY_INCREMENT):8'd255;
            endcase
        end
        if(is_decrease && color_select==color_orange) begin
            case({isUpperLimit, mode})
                {1'b0, mode_H}: H_lower_orange <= (H_lower_orange>=KEY_INCREMENT)?(H_lower_orange - KEY_INCREMENT):8'd0;
                {1'b0, mode_S}: S_lower_orange <= (S_lower_orange>=KEY_INCREMENT)?(S_lower_orange - KEY_INCREMENT):8'd0;
                {1'b0, mode_V}: V_lower_orange <= (V_lower_orange>=KEY_INCREMENT)?(V_lower_orange - KEY_INCREMENT):8'd0;
                {1'b1, mode_H}: H_upper_orange <= (H_upper_orange>=KEY_INCREMENT)?(H_upper_orange - KEY_INCREMENT):8'd0;
                {1'b1, mode_S}: S_upper_orange <= (S_upper_orange>=KEY_INCREMENT)?(S_upper_orange - KEY_INCREMENT):8'd0;
                {1'b1, mode_V}: V_upper_orange <= (V_upper_orange>=KEY_INCREMENT)?(V_upper_orange - KEY_INCREMENT):8'd0;
            endcase
        end
    end
end

// 紅色磁鐵
// (180~05, 40~90, 95~165)  暗光可以
// (180~05, 40~110, 95~200) 亮光可以
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        H_lower_red <= 108;
        H_upper_red <= 5;

        S_lower_red <= 40;
        S_upper_red <= 110;

        V_lower_red <= 95;
        V_upper_red <= 200;
    end
    else begin
        if(is_increase && color_select==color_red) begin
            case({isUpperLimit, mode})
                {1'b0, mode_H}: H_lower_red <= (({1'b0,H_lower_red}+KEY_INCREMENT)<=180)?(H_lower_red + KEY_INCREMENT):8'd180;
                {1'b0, mode_S}: S_lower_red <= (({1'b0,S_lower_red}+KEY_INCREMENT)<=255)?(S_lower_red + KEY_INCREMENT):8'd255;
                {1'b0, mode_V}: V_lower_red <= (({1'b0,V_lower_red}+KEY_INCREMENT)<=255)?(V_lower_red + KEY_INCREMENT):8'd255;
                {1'b1, mode_H}: H_upper_red <= (({1'b0,H_upper_red}+KEY_INCREMENT)<=180)?(H_upper_red + KEY_INCREMENT):8'd180;
                {1'b1, mode_S}: S_upper_red <= (({1'b0,S_upper_red}+KEY_INCREMENT)<=255)?(S_upper_red + KEY_INCREMENT):8'd255;
                {1'b1, mode_V}: V_upper_red <= (({1'b0,V_upper_red}+KEY_INCREMENT)<=255)?(V_upper_red + KEY_INCREMENT):8'd255;
            endcase
        end
        if(is_decrease && color_select==color_red) begin
            case({isUpperLimit, mode})
                {1'b0, mode_H}: H_lower_red <= (H_lower_red>=KEY_INCREMENT)?(H_lower_red - KEY_INCREMENT):8'd0;
                {1'b0, mode_S}: S_lower_red <= (S_lower_red>=KEY_INCREMENT)?(S_lower_red - KEY_INCREMENT):8'd0;
                {1'b0, mode_V}: V_lower_red <= (V_lower_red>=KEY_INCREMENT)?(V_lower_red - KEY_INCREMENT):8'd0;
                {1'b1, mode_H}: H_upper_red <= (H_upper_red>=KEY_INCREMENT)?(H_upper_red - KEY_INCREMENT):8'd0;
                {1'b1, mode_S}: S_upper_red <= (S_upper_red>=KEY_INCREMENT)?(S_upper_red - KEY_INCREMENT):8'd0;
                {1'b1, mode_V}: V_upper_red <= (V_upper_red>=KEY_INCREMENT)?(V_upper_red - KEY_INCREMENT):8'd0;
            endcase
        end
    end
end

// 黃色磁鐵(改成黃色骰子)
// (15~25, 60~85, 175~255)亮光可以
// (15~25, 45~85, 135~255)暗光可以

// 黃色骰子
// (15~25, 60~85, 175~255)亮光可以
// (15~30, 45~85, 135~255)暗光可以
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        H_lower_yellow <= 15;
        H_upper_yellow <= 30;

        S_lower_yellow <= 45;
        S_upper_yellow <= 85;

        V_lower_yellow <= 135;
        V_upper_yellow <= 255;
    end
    else begin
        if(is_increase && color_select==color_yellow) begin
            case({isUpperLimit, mode})
                {1'b0, mode_H}: H_lower_yellow <= (({1'b0,H_lower_yellow}+KEY_INCREMENT)<=180)?(H_lower_yellow + KEY_INCREMENT):8'd180;
                {1'b0, mode_S}: S_lower_yellow <= (({1'b0,S_lower_yellow}+KEY_INCREMENT)<=255)?(S_lower_yellow + KEY_INCREMENT):8'd255;
                {1'b0, mode_V}: V_lower_yellow <= (({1'b0,V_lower_yellow}+KEY_INCREMENT)<=255)?(V_lower_yellow + KEY_INCREMENT):8'd255;
                {1'b1, mode_H}: H_upper_yellow <= (({1'b0,H_upper_yellow}+KEY_INCREMENT)<=180)?(H_upper_yellow + KEY_INCREMENT):8'd180;
                {1'b1, mode_S}: S_upper_yellow <= (({1'b0,S_upper_yellow}+KEY_INCREMENT)<=255)?(S_upper_yellow + KEY_INCREMENT):8'd255;
                {1'b1, mode_V}: V_upper_yellow <= (({1'b0,V_upper_yellow}+KEY_INCREMENT)<=255)?(V_upper_yellow + KEY_INCREMENT):8'd255;
            endcase
        end
        if(is_decrease && color_select==color_yellow) begin
            case({isUpperLimit, mode})
                {1'b0, mode_H}: H_lower_yellow <= (H_lower_yellow>=KEY_INCREMENT)?(H_lower_yellow - KEY_INCREMENT):8'd0;
                {1'b0, mode_S}: S_lower_yellow <= (S_lower_yellow>=KEY_INCREMENT)?(S_lower_yellow - KEY_INCREMENT):8'd0;
                {1'b0, mode_V}: V_lower_yellow <= (V_lower_yellow>=KEY_INCREMENT)?(V_lower_yellow - KEY_INCREMENT):8'd0;
                {1'b1, mode_H}: H_upper_yellow <= (H_upper_yellow>=KEY_INCREMENT)?(H_upper_yellow - KEY_INCREMENT):8'd0;
                {1'b1, mode_S}: S_upper_yellow <= (S_upper_yellow>=KEY_INCREMENT)?(S_upper_yellow - KEY_INCREMENT):8'd0;
                {1'b1, mode_V}: V_upper_yellow <= (V_upper_yellow>=KEY_INCREMENT)?(V_upper_yellow - KEY_INCREMENT):8'd0;
            endcase
        end
    end
end

always @(*) begin
    case({isUpperLimit, color_select})
        {1'b0, color_orange}: begin
            display_H = H_lower_orange;
            display_S = S_lower_orange;
            display_V = V_lower_orange;
        end
        {1'b0, color_red}: begin
            display_H = H_lower_red;
            display_S = S_lower_red;
            display_V = V_lower_red;
        end
        {1'b0, color_yellow}: begin
            display_H = H_lower_yellow;
            display_S = S_lower_yellow;
            display_V = V_lower_yellow;
        end
        {1'b1, color_orange}: begin
            display_H = H_upper_orange;
            display_S = S_upper_orange;
            display_V = V_upper_orange;
        end
        {1'b1, color_red}: begin
            display_H = H_upper_red;
            display_S = S_upper_red;
            display_V = V_upper_red;
        end
        {1'b1, color_yellow}: begin
            display_H = H_upper_yellow;
            display_S = S_upper_yellow;
            display_V = V_upper_yellow;
        end
        default: begin
            display_H = 8'b0;
            display_S = 8'b0;
            display_V = 8'b0;
        end
    endcase
end

// Segment
Num2SegDecoder u_Num2SegDecoder_H1(
    .num(display_H[7:4]),
    .seg(HEX5)
);
Num2SegDecoder u_Num2SegDecoder_H2(
    .num(display_H[3:0]),
    .seg(HEX4)
);

Num2SegDecoder u_Num2SegDecoder_S1(
    .num(display_S[7:4]),
    .seg(HEX3)
);
Num2SegDecoder u_Num2SegDecoder_S2(
    .num(display_S[3:0]),
    .seg(HEX2)
);

Num2SegDecoder u_Num2SegDecoder_V1(
    .num(display_V[7:4]),
    .seg(HEX1)
);
Num2SegDecoder u_Num2SegDecoder_V2(
    .num(display_V[3:0]),
    .seg(HEX0)
);

assign condition_mask = (   (mask_select[2] && is_object_orange) ||
                            (mask_select[1] && is_object_red) ||
                            (mask_select[0] && is_object_yellow));

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        H_Cont_mask_write <= 'b0;
        V_Cont_mask_write <= 'b0;
    end
    else begin
        if(out_valid_rgb2hsv) begin
            H_Cont_mask_write <= (H_Cont_mask_write==(H_SYNC_ACT-1))?10'b0:(H_Cont_mask_write+10'b1);
            if(H_Cont_mask_write==(H_SYNC_ACT-1)) begin
                V_Cont_mask_write <= (V_Cont_mask_write==(V_SYNC_ACT-1))?9'b0:(V_Cont_mask_write+9'b1);
            end
        end
    end
end

// Design - RAM(mask) - Write
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        WE_mask <= 'b0;
    end
    else begin
        WE_mask <= out_valid_rgb2hsv;
    end
end

always @(posedge clk) begin
    // TODO: H_Cont_mask_write something wrong here
    DI_mask[H_Cont_mask_write] <= condition_mask;
end

// Design - RAM(mask) - read
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        H_Cont_mask_read <= 'b0;
        V_Cont_mask_read <= 'b0;
    end
    else begin
        // if( (!DEBUG && ((mode==mode_mask && wrreq) || (mode!=mode_mask))) ||
        //     ( DEBUG && wrreq)) begin
        if( (!DEBUG) ||
            ( DEBUG && wrreq)) begin
            H_Cont_mask_read <= (H_Cont_mask_read==(H_SYNC_ACT-1))?10'b0:(H_Cont_mask_read + 10'b1);
            if(H_Cont_mask_read==(H_SYNC_ACT-1)) begin
                V_Cont_mask_read <= (V_Cont_mask_read==(V_SYNC_ACT-1))?9'b0:(V_Cont_mask_read + 9'b1);
            end
        end
    end
end
 
generate
if(!DEBUG) begin
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        H_Cont_mask_read_q <= 'b0;
        V_Cont_mask_read_q <= 'b0;
    end
    else begin
        H_Cont_mask_read_q <= H_Cont_mask_read;
        V_Cont_mask_read_q <= V_Cont_mask_read;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        DO_mask_q <= 'b0;
        DO_mask_q_q <= 'b0;
    end
    else begin
        if(H_Cont_mask_read==1 && H_Cont_mask_read_q==0) begin
            if(V_Cont_mask_read>0) begin
                DO_mask_q <= DO_mask;
            end
            if(V_Cont_mask_read>1) begin
                DO_mask_q_q <= DO_mask_q;
            end
        end

        if(V_Cont_mask_read==(V_SYNC_ACT-1) && H_Cont_mask_read==(H_SYNC_ACT-1)) begin
            DO_mask_q <= 'b0;
            DO_mask_q_q <= 'b0;
        end
    end
end

// Design - erosion, kernel 3x3
assign H_Cont_mask_read_q_decr_1 = (H_Cont_mask_read_q>0             )?(H_Cont_mask_read_q-10'b1):10'b0;
assign H_Cont_mask_read_q_incr_0 = H_Cont_mask_read_q;
assign H_Cont_mask_read_q_incr_1 = ((H_Cont_mask_read_q+1)<H_SYNC_ACT)?(H_Cont_mask_read_q+10'b1):10'b0;

assign grid_erosion_nw = (H_Cont_mask_read_q>0             )?DO_mask_q_q[H_Cont_mask_read_q_decr_1]:1'b0;
assign grid_erosion_n  =                                     DO_mask_q_q[H_Cont_mask_read_q_incr_0];
assign grid_erosion_ne = ((H_Cont_mask_read_q+1)<H_SYNC_ACT)?DO_mask_q_q[H_Cont_mask_read_q_incr_1]:1'b0;

assign grid_erosion_w = (H_Cont_mask_read_q>0             )?DO_mask_q[H_Cont_mask_read_q_decr_1]:1'b0;
assign grid_erosion   =                                     DO_mask_q[H_Cont_mask_read_q_incr_0];
assign grid_erosion_e = ((H_Cont_mask_read_q+1)<H_SYNC_ACT)?DO_mask_q[H_Cont_mask_read_q_incr_1]:1'b0;

assign grid_erosion_sw = (H_Cont_mask_read_q>0             )?DO_mask[H_Cont_mask_read_q_decr_1]:1'b0;
assign grid_erosion_s  =                                     DO_mask[H_Cont_mask_read_q_incr_0];
assign grid_erosion_se = ((H_Cont_mask_read_q+1)<H_SYNC_ACT)?DO_mask[H_Cont_mask_read_q_incr_1]:1'b0;


assign cnt_grid_erosion_9 = (   grid_erosion_nw + grid_erosion_n + grid_erosion_ne +
                                grid_erosion_w  + grid_erosion   + grid_erosion_e +
                                grid_erosion_sw + grid_erosion_s + grid_erosion_se);
assign condition_erosion = (cnt_grid_erosion_9 == 9);

// Design - RAM(erosion) - write
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        V_Cont_erosion_write <= 'b0;
    end
    else begin
        V_Cont_erosion_write <= V_Cont_mask_read_q;
    end
end

assign WE_erosion = 1;
always @(posedge clk) begin
    DI_erosion[H_Cont_mask_read_q] <= condition_erosion;
end

// Design - RAM(erosion) - read
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        H_Cont_erosion_read <= 'b0;
        V_Cont_erosion_read <= 'b0;
    end
    else begin
        // if((mode==mode_erosion && wrreq) || (mode!=mode_erosion)) begin
            H_Cont_erosion_read <= (H_Cont_erosion_read==(H_SYNC_ACT-1))?10'b0:(H_Cont_erosion_read+10'b1);
            if(H_Cont_erosion_read==(H_SYNC_ACT-1)) begin
                V_Cont_erosion_read <= (V_Cont_erosion_read==(V_SYNC_ACT-1))?9'b0:(V_Cont_erosion_read+9'b1);
            end
        // end
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        H_Cont_erosion_read_q <= 'b0;
        V_Cont_erosion_read_q <= 'b0;
    end
    else begin
        H_Cont_erosion_read_q <= H_Cont_erosion_read;
        V_Cont_erosion_read_q <= V_Cont_erosion_read;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        DO_erosion_q       <= 'b0;
        DO_erosion_q_q     <= 'b0;
        DO_erosion_q_q_q   <= 'b0;
        DO_erosion_q_q_q_q <= 'b0;
    end
    else begin
        if(H_Cont_erosion_read==1 && H_Cont_erosion_read_q==0) begin
            if(V_Cont_erosion_read>0) begin
                DO_erosion_q <= DO_erosion;
            end
            if(V_Cont_erosion_read>1) begin
                DO_erosion_q_q <= DO_erosion_q;
            end
            if(V_Cont_erosion_read>2) begin
                DO_erosion_q_q_q <= DO_erosion_q_q;
            end
            if(V_Cont_erosion_read>3) begin
                DO_erosion_q_q_q_q <= DO_erosion_q_q_q;
            end
        end

        if(V_Cont_erosion_read==(V_SYNC_ACT-1) && H_Cont_erosion_read==(H_SYNC_ACT-1)) begin
            DO_erosion_q       <= 'b0;
            DO_erosion_q_q     <= 'b0;
            DO_erosion_q_q_q   <= 'b0;
            DO_erosion_q_q_q_q <= 'b0;
        end
    end
end

// Design - dilation, kernel 5x5
assign H_Cont_erosion_read_q_decr_2 = (H_Cont_erosion_read_q>1             )?(H_Cont_erosion_read_q-10'd2):10'b0;
assign H_Cont_erosion_read_q_decr_1 = (H_Cont_erosion_read_q>0             )?(H_Cont_erosion_read_q-10'd1):10'b0;
assign H_Cont_erosion_read_q_incr_0 = H_Cont_erosion_read_q;
assign H_Cont_erosion_read_q_incr_1 = ((H_Cont_erosion_read_q+1)<H_SYNC_ACT)?(H_Cont_erosion_read_q+10'd1):10'b0;
assign H_Cont_erosion_read_q_incr_2 = ((H_Cont_erosion_read_q+2)<H_SYNC_ACT)?(H_Cont_erosion_read_q+10'd2):10'b0;

assign grid_dilation_R0C0 = (H_Cont_erosion_read_q>1             )?DO_erosion_q_q_q_q[H_Cont_erosion_read_q_decr_2]:1'b0;
assign grid_dilation_R0C1 = (H_Cont_erosion_read_q>0             )?DO_erosion_q_q_q_q[H_Cont_erosion_read_q_decr_1]:1'b0;
assign grid_dilation_R0C2 =                                        DO_erosion_q_q_q_q[H_Cont_erosion_read_q_incr_0];
assign grid_dilation_R0C3 = ((H_Cont_erosion_read_q+1)<H_SYNC_ACT)?DO_erosion_q_q_q_q[H_Cont_erosion_read_q_incr_1]:1'b0;
assign grid_dilation_R0C4 = ((H_Cont_erosion_read_q+2)<H_SYNC_ACT)?DO_erosion_q_q_q_q[H_Cont_erosion_read_q_incr_2]:1'b0;

assign grid_dilation_R1C0 = (H_Cont_erosion_read_q>1             )?DO_erosion_q_q_q[H_Cont_erosion_read_q_decr_2]:1'b0;
assign grid_dilation_R1C1 = (H_Cont_erosion_read_q>0             )?DO_erosion_q_q_q[H_Cont_erosion_read_q_decr_1]:1'b0;
assign grid_dilation_R1C2 =                                        DO_erosion_q_q_q[H_Cont_erosion_read_q_incr_0];
assign grid_dilation_R1C3 = ((H_Cont_erosion_read_q+1)<H_SYNC_ACT)?DO_erosion_q_q_q[H_Cont_erosion_read_q_incr_1]:1'b0;
assign grid_dilation_R1C4 = ((H_Cont_erosion_read_q+2)<H_SYNC_ACT)?DO_erosion_q_q_q[H_Cont_erosion_read_q_incr_2]:1'b0;

assign grid_dilation_R2C0 = (H_Cont_erosion_read_q>1             )?DO_erosion_q_q[H_Cont_erosion_read_q_decr_2]:1'b0;
assign grid_dilation_R2C1 = (H_Cont_erosion_read_q>0             )?DO_erosion_q_q[H_Cont_erosion_read_q_decr_1]:1'b0;
assign grid_dilation_R2C2 =                                        DO_erosion_q_q[H_Cont_erosion_read_q_incr_0];
assign grid_dilation_R2C3 = ((H_Cont_erosion_read_q+1)<H_SYNC_ACT)?DO_erosion_q_q[H_Cont_erosion_read_q_incr_1]:1'b0;
assign grid_dilation_R2C4 = ((H_Cont_erosion_read_q+2)<H_SYNC_ACT)?DO_erosion_q_q[H_Cont_erosion_read_q_incr_2]:1'b0;

assign grid_dilation_R3C0 = (H_Cont_erosion_read_q>1             )?DO_erosion_q[H_Cont_erosion_read_q_decr_2]:1'b0;
assign grid_dilation_R3C1 = (H_Cont_erosion_read_q>0             )?DO_erosion_q[H_Cont_erosion_read_q_decr_1]:1'b0;
assign grid_dilation_R3C2 =                                        DO_erosion_q[H_Cont_erosion_read_q_incr_0];
assign grid_dilation_R3C3 = ((H_Cont_erosion_read_q+1)<H_SYNC_ACT)?DO_erosion_q[H_Cont_erosion_read_q_incr_1]:1'b0;
assign grid_dilation_R3C4 = ((H_Cont_erosion_read_q+2)<H_SYNC_ACT)?DO_erosion_q[H_Cont_erosion_read_q_incr_2]:1'b0;

assign grid_dilation_R4C0 = (H_Cont_erosion_read_q>1             )?DO_erosion[H_Cont_erosion_read_q_decr_2]:1'b0;
assign grid_dilation_R4C1 = (H_Cont_erosion_read_q>0             )?DO_erosion[H_Cont_erosion_read_q_decr_1]:1'b0;
assign grid_dilation_R4C2 =                                        DO_erosion[H_Cont_erosion_read_q_incr_0];
assign grid_dilation_R4C3 = ((H_Cont_erosion_read_q+1)<H_SYNC_ACT)?DO_erosion[H_Cont_erosion_read_q_incr_1]:1'b0;
assign grid_dilation_R4C4 = ((H_Cont_erosion_read_q+2)<H_SYNC_ACT)?DO_erosion[H_Cont_erosion_read_q_incr_2]:1'b0;


assign cnt_grid_dilation_25 = ( grid_dilation_R0C0 + grid_dilation_R0C1 + grid_dilation_R0C2 + grid_dilation_R0C3 + grid_dilation_R0C4 +
                                grid_dilation_R1C0 + grid_dilation_R1C1 + grid_dilation_R1C2 + grid_dilation_R1C3 + grid_dilation_R1C4 +
                                grid_dilation_R2C0 + grid_dilation_R2C1 + grid_dilation_R2C2 + grid_dilation_R2C3 + grid_dilation_R2C4 +
                                grid_dilation_R3C0 + grid_dilation_R3C1 + grid_dilation_R3C2 + grid_dilation_R3C3 + grid_dilation_R3C4 +
                                grid_dilation_R4C0 + grid_dilation_R4C1 + grid_dilation_R4C2 + grid_dilation_R4C3 + grid_dilation_R4C4);

assign condition_dilation = (cnt_grid_dilation_25 > 0);

// Design - RAM(dilation) - write
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        V_Cont_dilation_write <= 'b0;
    end
    else begin
        V_Cont_dilation_write <= V_Cont_erosion_read_q;
    end
end

assign WE_dilation = 1;
always @(posedge clk) begin
    DI_dilation[H_Cont_erosion_read_q] <= condition_dilation;
end

// Design - RAM(dilation) - read
// Pipeline 1
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        H_Cont_dilation_read <= 'b0;
        V_Cont_dilation_read <= 'b0;
    end
    else begin
        // if((mode==mode_dilation && wrreq) || (mode!=mode_dilation)) begin
            H_Cont_dilation_read <= (H_Cont_dilation_read==(H_SYNC_ACT-1))?10'b0:(H_Cont_dilation_read+10'b1);
            if(H_Cont_dilation_read==(H_SYNC_ACT-1)) begin
                V_Cont_dilation_read <= (V_Cont_dilation_read==(V_SYNC_ACT-1))?9'b0:(V_Cont_dilation_read+9'b1);
            end
        // end
    end
end

// Pipeline 2
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        H_Cont_dilation_read_q <= 'b0;
        V_Cont_dilation_read_q <= 'b0;
    end
    else begin
        H_Cont_dilation_read_q <= H_Cont_dilation_read;
        V_Cont_dilation_read_q <= V_Cont_dilation_read;
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        DO_dilation_q <= 'b0;
        DO_dilation_q_q <= 'b0;
        DO_dilation_q_q_q <= 'b0;
        DO_dilation_q_q_q_q <= 'b0;
    end
    else begin
        if(H_Cont_dilation_read==1 && H_Cont_dilation_read_q==0) begin
            if(V_Cont_dilation_read>0) begin
                DO_dilation_q <= DO_dilation;
            end
            if(V_Cont_dilation_read>1) begin
                DO_dilation_q_q <= DO_dilation_q;
            end
            if(V_Cont_dilation_read>2) begin
                DO_dilation_q_q_q <= DO_dilation_q_q;
            end
            if(V_Cont_dilation_read>3) begin
                DO_dilation_q_q_q_q <= DO_dilation_q_q_q;
            end
        end

        if(V_Cont_dilation_read==(V_SYNC_ACT-1) && H_Cont_dilation_read==(H_SYNC_ACT-1)) begin
            DO_dilation_q <= 'b0;
            DO_dilation_q_q <= 'b0;
            DO_dilation_q_q_q <= 'b0;
            DO_dilation_q_q_q_q <= 'b0;
        end
    end
end

// Design - Line 5x5
// Pipeline 2
assign H_Cont_dilation_read_q_decr_2 = (H_Cont_dilation_read_q>1             )?(H_Cont_dilation_read_q-10'd2):10'b0;
assign H_Cont_dilation_read_q_decr_1 = (H_Cont_dilation_read_q>0             )?(H_Cont_dilation_read_q-10'd1):10'b0;
assign H_Cont_dilation_read_q_incr_0 = H_Cont_dilation_read_q;
assign H_Cont_dilation_read_q_incr_1 = ((H_Cont_dilation_read_q+1)<H_SYNC_ACT)?(H_Cont_dilation_read_q+10'd1):10'b0;
assign H_Cont_dilation_read_q_incr_2 = ((H_Cont_dilation_read_q+2)<H_SYNC_ACT)?(H_Cont_dilation_read_q+10'd2):10'b0;

assign grid_line_R0C0 = (H_Cont_dilation_read_q>1             )?DO_dilation_q_q_q_q[H_Cont_dilation_read_q_decr_2]:1'b0;
assign grid_line_R0C1 = (H_Cont_dilation_read_q>0             )?DO_dilation_q_q_q_q[H_Cont_dilation_read_q_decr_1]:1'b0;
assign grid_line_R0C2 =                                         DO_dilation_q_q_q_q[H_Cont_dilation_read_q_incr_0];
assign grid_line_R0C3 = ((H_Cont_dilation_read_q+1)<H_SYNC_ACT)?DO_dilation_q_q_q_q[H_Cont_dilation_read_q_incr_1]:1'b0;
assign grid_line_R0C4 = ((H_Cont_dilation_read_q+2)<H_SYNC_ACT)?DO_dilation_q_q_q_q[H_Cont_dilation_read_q_incr_2]:1'b0;

assign grid_line_R1C0 = (H_Cont_dilation_read_q>1             )?DO_dilation_q_q_q[H_Cont_dilation_read_q_decr_2]:1'b0;
assign grid_line_R1C1 = (H_Cont_dilation_read_q>0             )?DO_dilation_q_q_q[H_Cont_dilation_read_q_decr_1]:1'b0;
assign grid_line_R1C2 =                                         DO_dilation_q_q_q[H_Cont_dilation_read_q_incr_0];
assign grid_line_R1C3 = ((H_Cont_dilation_read_q+1)<H_SYNC_ACT)?DO_dilation_q_q_q[H_Cont_dilation_read_q_incr_1]:1'b0;
assign grid_line_R1C4 = ((H_Cont_dilation_read_q+2)<H_SYNC_ACT)?DO_dilation_q_q_q[H_Cont_dilation_read_q_incr_2]:1'b0;

assign grid_line_R2C0 = (H_Cont_dilation_read_q>1             )?DO_dilation_q_q[H_Cont_dilation_read_q_decr_2]:1'b0;
assign grid_line_R2C1 = (H_Cont_dilation_read_q>0             )?DO_dilation_q_q[H_Cont_dilation_read_q_decr_1]:1'b0;
assign grid_line_R2C2 =                                         DO_dilation_q_q[H_Cont_dilation_read_q_incr_0];
assign grid_line_R2C3 = ((H_Cont_dilation_read_q+1)<H_SYNC_ACT)?DO_dilation_q_q[H_Cont_dilation_read_q_incr_1]:1'b0;
assign grid_line_R2C4 = ((H_Cont_dilation_read_q+2)<H_SYNC_ACT)?DO_dilation_q_q[H_Cont_dilation_read_q_incr_2]:1'b0;

assign grid_line_R3C0 = (H_Cont_dilation_read_q>1             )?DO_dilation_q[H_Cont_dilation_read_q_decr_2]:1'b0;
assign grid_line_R3C1 = (H_Cont_dilation_read_q>0             )?DO_dilation_q[H_Cont_dilation_read_q_decr_1]:1'b0;
assign grid_line_R3C2 =                                        DO_dilation_q[H_Cont_dilation_read_q_incr_0];
assign grid_line_R3C3 = ((H_Cont_dilation_read_q+1)<H_SYNC_ACT)?DO_dilation_q[H_Cont_dilation_read_q_incr_1]:1'b0;
assign grid_line_R3C4 = ((H_Cont_dilation_read_q+2)<H_SYNC_ACT)?DO_dilation_q[H_Cont_dilation_read_q_incr_2]:1'b0;

assign grid_line_R4C0 = (H_Cont_dilation_read_q>1             )?DO_dilation[H_Cont_dilation_read_q_decr_2]:1'b0;
assign grid_line_R4C1 = (H_Cont_dilation_read_q>0             )?DO_dilation[H_Cont_dilation_read_q_decr_1]:1'b0;
assign grid_line_R4C2 =                                         DO_dilation[H_Cont_dilation_read_q_incr_0];
assign grid_line_R4C3 = ((H_Cont_dilation_read_q+1)<H_SYNC_ACT)?DO_dilation[H_Cont_dilation_read_q_incr_1]:1'b0;
assign grid_line_R4C4 = ((H_Cont_dilation_read_q+2)<H_SYNC_ACT)?DO_dilation[H_Cont_dilation_read_q_incr_2]:1'b0;

assign cnt_grid_line_25 = ( grid_line_R0C0 + grid_line_R0C1 + grid_line_R0C2 + grid_line_R0C3 + grid_line_R0C4 +
                                grid_line_R1C0 + grid_line_R1C1 + grid_line_R1C2 + grid_line_R1C3 + grid_line_R1C4 +
                                grid_line_R2C0 + grid_line_R2C1 + grid_line_R2C2 + grid_line_R2C3 + grid_line_R2C4 +
                                grid_line_R3C0 + grid_line_R3C1 + grid_line_R3C2 + grid_line_R3C3 + grid_line_R3C4 +
                                grid_line_R4C0 + grid_line_R4C1 + grid_line_R4C2 + grid_line_R4C3 + grid_line_R4C4);

assign condition_line = (cnt_grid_line_25 > 0);

// Design - RAM(line) - write
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        V_Cont_line_write <= 'b0;
    end
    else begin
        V_Cont_line_write <= V_Cont_dilation_read_q;
    end
end

assign WE_line = 1;
always @(posedge clk) begin
    DI_line[H_Cont_dilation_read_q] <= condition_line;
end

// Design - RAM(line) - read
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        H_Cont_line_read <= 'b0;
        V_Cont_line_read <= 'b0;
    end
    else begin
        H_Cont_line_read <= (H_Cont_line_read==(H_SYNC_ACT-1))?10'b0:(H_Cont_line_read+10'b1);
        if(H_Cont_line_read==(H_SYNC_ACT-1)) begin
            V_Cont_line_read <= (V_Cont_line_read==(V_SYNC_ACT-1))?9'b0:(V_Cont_line_read+9'b1);
        end
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        H_Cont_line_read_q <= 'b0;
        V_Cont_line_read_q <= 'b0;
    end
    else begin
        H_Cont_line_read_q <= H_Cont_line_read;
        V_Cont_line_read_q <= V_Cont_line_read;
    end
end


// Design - RAM(boundary) - write
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        V_Cont_boundary_write <= 'b0;
    end
    else begin
        V_Cont_boundary_write <= V_Cont_line_read_q;
    end
end

assign condition_boundary = (DO_line[H_Cont_line_read_q] ^ DO_dilation[H_Cont_dilation_read_q]);

assign WE_boundary = 1;
always @(posedge clk) begin
    DI_boundary[H_Cont_line_read_q] <= condition_boundary;
end

// Design - RAM(boundary) - read
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        H_Cont_boundary_read <= 'b0;
        V_Cont_boundary_read <= 'b0;
    end
    else begin
        // if((mode==mode_boundary && wrreq) || (mode!=mode_boundary)) begin
        if(wrreq) begin
            H_Cont_boundary_read <= (H_Cont_boundary_read==(H_SYNC_ACT-1))?10'b0:(H_Cont_boundary_read+10'b1);
            if(H_Cont_boundary_read==(H_SYNC_ACT-1)) begin
                V_Cont_boundary_read <= (V_Cont_boundary_read==(V_SYNC_ACT-1))?9'b0:(V_Cont_boundary_read+9'b1);
            end
        end
    end
end
end
endgenerate


// Design - FIFO(write)
// TODO: 如果用一個指標紀錄輸出的(H_Cont, V_Cont)，這樣就能對齊不同模式下的資料
assign wrreq = (!wrfull_read);
always @(*) begin
    if(DEBUG) begin
        DI_read = {24{DO_mask[H_Cont_mask_read]}};
    end
    else begin
        DI_read = {8'b0, 8'b0, {8{DO_boundary[H_Cont_boundary_read]}}};
    end
end
// always @(*) begin
//     case(mode)
//         mode_mask:     DI_read = {24{DO_mask[H_Cont_mask_read]}};
//         mode_erosion:  DI_read = {24{DO_erosion[H_Cont_erosion_read]}};
//         mode_dilation: DI_read = {24{DO_dilation[H_Cont_dilation_read]}};
//         mode_boundary: DI_read = {8'b0, 8'b0, {8{DO_boundary[H_Cont_boundary_read]}}};
//         default: DI_read = 24'b0;
//     endcase
// end

endmodule