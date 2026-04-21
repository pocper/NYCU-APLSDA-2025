module lab06(
    KEY,
    LEDR,
    HEX0,
    HEX1,
    HEX2,
    HEX3,
    HEX4,
    HEX5
);
    // ===========================================================
    // Input & Output
    // ===========================================================
    input  [3:0] KEY;
    output [9:0] LEDR;
    output [6:0] HEX0;
    output [6:0] HEX1;
    output [6:0] HEX2;
    output [6:0] HEX3;
    output [6:0] HEX4;
    output [6:0] HEX5;

    // ===========================================================
    // Parameter & Integer
    // ===========================================================
    localparam  op_mv  = 2'd0,
                op_mvi = 2'd1,
                op_add = 2'd2,
                op_sub = 2'd3;
    // ===========================================================
    // Register & wire
    // ===========================================================
    // Input
    wire clk_mem, clk_cpu, rst_n;

    // ROM_instruction
    reg [4:0] PC;
    wire [7:0] DO_mem;

    // Processor
    reg [7:0] DI_cpu;
    reg [7:0] r[0:2];
    reg [2:0] rd_q;
    reg [1:0] op_q;

    wire [2:0] rs_d, rd_d;
    wire [1:0] op_d;
    wire [7:0] imm_d;
    wire [1:0] op;
    wire stall_d;
    reg stall_q;

    // ALU
    wire [7:0] ALU_A, ALU_B, ALU_Y;
    wire [7:0] ALU_B_inv_incr_1;
    wire ALU_sel;

    // ===========================================================
    // Design
    // ===========================================================
    // Input
    assign rst_n = KEY[0];
    assign clk_mem = KEY[1];
    assign clk_cpu = KEY[2];

    // -----------------------------------------------------------
    // Display
    // Current Instruction display on LEDR[7:0]
    assign LEDR = {1'b0, DI_cpu};

    // r1 value display on HEX1 and HEX0
    Num2SegDecoder u_Num2SegDecoder_0(
        .num(r[1][3:0]), .seg(HEX0)
    );
    Num2SegDecoder u_Num2SegDecoder_1(
        .num(r[1][7:4]), .seg(HEX1)
    );

    // r0 value display on HEX3 and HEX2
    Num2SegDecoder u_Num2SegDecoder_2(
        .num(r[0][3:0]), .seg(HEX2)
    );
    Num2SegDecoder u_Num2SegDecoder_3(
        .num(r[0][7:4]), .seg(HEX3)
    );

    // Next Instruction display on HEX5 and HEX4
    Num2SegDecoder u_Num2SegDecoder_4(
        .num(DO_mem[3:0]), .seg(HEX4)
    );
    Num2SegDecoder u_Num2SegDecoder_5(
        .num(DO_mem[7:4]), .seg(HEX5)
    );

    // -----------------------------------------------------------
    // ROM_Instruction - Instruction Fetch(IF)
    always @(negedge clk_mem or negedge rst_n) begin
        if(!rst_n) begin
            PC <= {5{1'b1}};
        end
        else begin
            PC <= PC + 5'b1;
        end
    end

    rom_instruction u_rom_instruction(
        .clock(clk_mem & rst_n),
        .address(PC),
        .q(DO_mem)
    );

    // -----------------------------------------------------------
    // Processor - Register
    assign op = stall_q?op_q:op_d;
    always @(negedge clk_cpu or negedge rst_n) begin
        if(!rst_n) begin
            r[0] <= 'b0;
            r[1] <= 'b0;
        end
        else begin
            if(!stall_d) begin
                case(op)
                    op_mv: begin
                        r[rd_d] <= r[rs_d];
                    end
                    op_mvi: begin
                        r[rd_q] <= imm_d;
                    end
                    op_add: begin
                        r[rd_d] <= ALU_Y;
                    end
                    op_sub: begin
                        r[rd_d] <= ALU_Y;
                    end
                endcase
            end
        end
    end

    // -----------------------------------------------------------
    // Processor - Instruction Decode(ID)
    assign op_d    = DO_mem[6+:2];
    assign rd_d    = DO_mem[3+:3];
    assign rs_d    = DO_mem[0+:3];
    assign imm_d   = DO_mem[0+:8];
    assign stall_d = (!stall_q & (op_d==op_mvi));

    always @(negedge clk_cpu or negedge rst_n) begin
        if(!rst_n) begin
            DI_cpu <= 'b0;
        end
        else begin
            DI_cpu <= DO_mem;
        end
    end

    always @(negedge clk_cpu or negedge rst_n) begin
        if(!rst_n) begin
            op_q    <= 'b0;
            rd_q    <= 'b0;
            stall_q <= 'b0;
        end
        else begin
            op_q    <= op_d;
            rd_q    <= rd_d;
            stall_q <= stall_d;
        end
    end

    // -----------------------------------------------------------
    // Processor - Execution (EXE)
    assign ALU_A   = r[rd_d];
    assign ALU_B   = r[rs_d];
    assign ALU_sel = op_d[0];
    assign ALU_B_inv_incr_1 = ~ALU_B+8'b1;
    assign ALU_Y   = ALU_A + (ALU_sel?ALU_B_inv_incr_1:ALU_B); 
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