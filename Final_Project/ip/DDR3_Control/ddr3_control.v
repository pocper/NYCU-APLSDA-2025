module ddr3_control(
    input         clk,
    input         rst_n,

    input         WR_CLK,
    input  [23:0] WR_DATA,
    input         WR,
    input  [18:0] WR_ADDR,
    input  [18:0] WR_MAX_ADDR,
    input  [9:0]  WR_LENGTH,
    input         WR_LOAD,

    input         RD_CLK,
    output [23:0] RD_DATA,
    input         RD,
    input  [18:0] RD_ADDR,
    input  [18:0] RD_MAX_ADDR,
    input  [9:0]  RD_LENGTH,
    input         RD_LOAD,

    output reg [18:0]  addr,
    output reg         read,
    input      [255:0] read_data,
    input              read_valid,
    output reg         write,
    output    [255:0] write_data,
    input              wait_request,
    output     [31:0]  byteenable,
    output reg [10:0]  burstcount,
    output reg [9:0] LEDR,
    input [3:0] SW
);

//=======================================================
//  parameter & Integer
//=======================================================
localparam 	state_idle       = 3'd0,
			state_write_addr = 3'd1,
			state_write_data = 3'd2,
			state_read_addr  = 3'd3,
			state_read_data  = 3'd4;

//=======================================================
//  REG/WIRE declarations
//=======================================================
// state
reg [2:0] state, state_d;

// FIFO
wire rdreq;
reg  wrreq;
wire wrfull_write, rdempty_read;
wire rdempty_write, wrfull_read;
wire [11:0] rdusedw_write, wrusedw_read;
wire [23:0] DO_write;
reg  [23:0] DI_read;

// Address Extend Spaner
reg [9:0]  cnt_w, cnt_r;
reg [18:0] Cont_write, Cont_read;

//=======================================================
//  Structural coding
//=======================================================
// Instance - FIFO
ddr3_fifo u_write_fifo(
    .aclr   (WR_LOAD),
	.wrclk  (WR_CLK),
	.wrreq  (WR && !wrfull_write),
	.data   (WR_DATA),
    .wrfull (wrfull_write),
	// ------------------------
	.rdclk  (clk),
	.rdreq  (rdreq && !rdempty_write),
	.q      (DO_write),
    .rdempty(rdempty_write),
	.rdusedw(rdusedw_write)
);

ddr3_fifo u_read_fifo(
    .aclr   (RD_LOAD),
	.wrclk  (clk),
	.wrreq  (wrreq && !wrfull_read),
	.data   (DI_read),
    .wrfull (wrfull_read),
	.wrusedw(wrusedw_read),
	// ------------------------
	.rdclk  (RD_CLK),
	.rdreq  (RD && !rdempty_read),
	.q      (RD_DATA),
    .rdempty(rdempty_read)
);

always @(*) begin
    case(SW[0])
    1'd0: LEDR = {wrfull_write, rdempty_write, wrfull_read, rdempty_read, read, write, wait_request, state};
    1'd1: LEDR = {wrreq, rdreq};
    default: LEDR = {10{1'b1}};
    endcase
end

// Design - state
always @(*) begin
	case(state)
		state_idle: begin
            if(!rdempty_write && rdusedw_write >= WR_LENGTH) begin
                state_d = state_write_addr;
            end
            else if(!wrfull_read && wrusedw_read < 2048) begin
                state_d = state_read_addr;
            end
            else begin
                state_d = state_idle;
            end
		end
		// ----------------------------------------------------------------------
		// Write Into SDRAM
		state_write_addr: begin
			state_d = state_write_data;
		end
		state_write_data: begin
			state_d = (write && !wait_request && ((cnt_w+1)==WR_LENGTH))?state_idle:state_write_data;
		end
		// ----------------------------------------------------------------------
		// Read back from SDRAM
		state_read_addr: begin
			state_d = state_read_data;
		end
		state_read_data: begin
			state_d = (read && !wait_request)?state_idle:state_read_data;
		end
		default: begin
			state_d = state_idle;
		end
	endcase
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        state <= state_idle;
    end
    else begin
        state <= state_d;
    end
end

assign byteenable = {32{1'b1}};

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        burstcount <= 'b0;
    end
    else begin
        if(state==state_write_addr) begin
            burstcount <= WR_LENGTH;
        end
        if(state==state_read_addr) begin
            burstcount <= RD_LENGTH;
        end
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        addr <= 'b0;
    end
    else begin
        if(state==state_write_addr) begin
            addr <= Cont_write;
        end
        if(state==state_read_addr) begin
            addr <= Cont_read;
        end
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        cnt_r <= 'b0;
        cnt_w <= 'b0;
    end
    else begin
        if(write && !wait_request) begin
            cnt_w <= ((cnt_w+1)==WR_LENGTH)?'b0:(cnt_w + 'b1);
        end

        if(read_valid) begin
            cnt_r <= ((cnt_r+1)==RD_LENGTH)?'b0:(cnt_r + 'b1);
        end
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        Cont_write <= WR_ADDR;
        Cont_read  <= RD_ADDR;
    end
    else begin
        if(write && !wait_request && (cnt_w+1)==WR_LENGTH) begin
            Cont_write <= ((Cont_write+WR_LENGTH)>=WR_MAX_ADDR)?WR_ADDR:(Cont_write+WR_LENGTH);
        end

        if(read && !wait_request) begin
            Cont_read  <= ((Cont_read+RD_LENGTH)>=RD_MAX_ADDR)?RD_ADDR:(Cont_read+RD_LENGTH);
        end
    end
end

assign rdreq = (write && !wait_request);
assign write_data = {232'b0, DO_write};
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        write <= 'b0;
    end
    else begin

        if(state==state_write_addr) begin
            write <= 'b1;
        end

        if(write && !wait_request && (cnt_w+1)==WR_LENGTH) begin
            write <= 'b0;
        end
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        read <= 'b0;
    end
    else begin
        if(state==state_read_addr) begin
            read <= 'b1;
        end

        if(read && !wait_request) begin
            read <= 'b0;
        end
	end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        wrreq <= 'b0;
        DI_read <= 'b0;
    end
    else begin
        if(read_valid) begin
            wrreq <= 1'b1;
            DI_read <= read_data[23:0];
        end
        else begin
            wrreq <= 'b0;
        end
    end
end
endmodule