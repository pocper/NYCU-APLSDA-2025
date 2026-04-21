module bridge_fpga2hps(
    clk,
    rst_n,
    address,
    write,
    writedata,
    read,
    readdata,
    raddr_frame,
    DO_frame,
    bbox1_top_left,
    bbox1_top_right,
    bbox1_bottom_left,
    bbox1_bottom_right,
    bbox2_top_left,
    bbox2_top_right,
    bbox2_bottom_left,
    bbox2_bottom_right,
    bbox3_top_left,
    bbox3_top_right,
    bbox3_bottom_left,
    bbox3_bottom_right
);
// ===============================================================
// Input & Output
// ===============================================================
input clk;
input rst_n;

input  [7:0] address;
input  write;
input  [31:0] writedata;
input  read;
output reg [31:0] readdata;

output reg [18:0] raddr_frame;
input      [23:0] DO_frame;

// (X, Y) both are 10-bits
output reg [19:0] bbox1_top_left;
output reg [19:0] bbox1_top_right;
output reg [19:0] bbox1_bottom_left;
output reg [19:0] bbox1_bottom_right;
output reg [19:0] bbox2_top_left;
output reg [19:0] bbox2_top_right;
output reg [19:0] bbox2_bottom_left;
output reg [19:0] bbox2_bottom_right;
output reg [19:0] bbox3_top_left;
output reg [19:0] bbox3_top_right;
output reg [19:0] bbox3_bottom_left;
output reg [19:0] bbox3_bottom_right;
// ===============================================================
// Register & wire
// ===============================================================

// ===============================================================
// Design
// ===============================================================
always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        raddr_frame        <= 'b0;
        bbox1_top_left     <= 'b0;
        bbox1_top_right    <= 'b0;;
        bbox1_bottom_left  <= 'b0;
        bbox1_bottom_right <= 'b0;
        bbox2_top_left     <= 'b0;
        bbox2_top_right    <= 'b0;
        bbox2_bottom_left  <= 'b0;
        bbox2_bottom_right <= 'b0;
        bbox3_top_left     <= 'b0;
        bbox3_top_right    <= 'b0;
        bbox3_bottom_left  <= 'b0;
        bbox3_bottom_right <= 'b0;
    end
    else begin
        if(write) begin
            case(address)
                'h00: raddr_frame       <= writedata[18:0];
                'h10:bbox1_top_left     <= writedata[19:0];
                'h11:bbox1_top_right    <= writedata[19:0];
                'h12:bbox1_bottom_left  <= writedata[19:0];
                'h13:bbox1_bottom_right <= writedata[19:0];
                'h14:bbox2_top_left     <= writedata[19:0];
                'h15:bbox2_top_right    <= writedata[19:0];
                'h16:bbox2_bottom_left  <= writedata[19:0];
                'h17:bbox2_bottom_right <= writedata[19:0];
                'h18:bbox3_top_left     <= writedata[19:0];
                'h19:bbox3_top_right    <= writedata[19:0];
                'h1a:bbox3_bottom_left  <= writedata[19:0];
                'h1b:bbox3_bottom_right <= writedata[19:0];
            endcase
        end
    end
end

always @(posedge clk or negedge rst_n) begin
    if(!rst_n) begin
        readdata <= 'b0;
    end
    else begin
        if(read) begin
            case(address)
                'h01: readdata <= {8'b0, DO_frame};
            endcase
        end
    end
end
endmodule