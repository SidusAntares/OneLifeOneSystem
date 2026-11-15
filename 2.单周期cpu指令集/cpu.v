
module cpu_top #(
    parameter integer ROM_WORDS = 16384,
    parameter integer DATA_WORDS = 16384,
    parameter INST_HEX = "simple_inst.hex",
    parameter DATA_HEX = "simple_data.hex"
)(
    input wire clk,
    input wire rst_n
);

    localparam [31:0] RESET_PC = 32'h80000000;

    // 1. PC、指令 ROM、通用寄存器堆
    reg [31:0] pc, npc;
    reg [31:0] inst, rd1, rd2, c;// write data to register
    reg [4:0] alu_op;
    reg [2:0] sext_op; //controll code
    reg br, f, rf_we, dram_we, jump, jalr; //conditional branch controll signal
    wire taken = f & br; //branch taken signal
    reg [31:0] rom [0:ROM_WORDS-1]; //get instruction from rom
    wire [31:0] offset;
    wire [31:0] imm, rdo;
    wire [31:0] rdo_shift = rdo >> {c[1:0], 3'b0}; //shift the data read from dram to the right position
    wire [31:0] wd = (alu_op == 5'd23) ? rdo :
            (alu_op == 5'd22) ? {{16'b0}, rdo_shift[15:0]} :
            (alu_op == 5'd21) ? {{16{rdo_shift[15]}}, rdo_shift[15:0]} :
            (alu_op == 5'd20) ? {{24'b0}, rdo_shift[7:0]} :
            (alu_op == 5'd19) ? {{24{rdo_shift[7]}}, rdo_shift[7:0]} :
            jump ? pc + 4 : c; //write data to register
    wire [1:0] s_op; //store operation control signal

    integer i;
    initial begin
        for (i = 0; i < ROM_WORDS; i = i + 1)
            rom[i] = 32'h00000013; // NOP

        $readmemh(INST_HEX, rom);
    end
    pc #(
        .RESET_PC(RESET_PC)
    ) u_pc (
        .clk(clk),
        .rst_n(rst_n),
        .din(npc),
        .pc(pc)
    );
    npc u_npc (
        .clk(clk),
        .offset(imm),
        .jump(jump),
        .taken(taken),
        .jalr(jalr),
        .alu_c(c),
        .pc(pc),
        .npc(npc)
    );
    irom #(
        .RESET_PC(RESET_PC),
        .ROM_WORDS(ROM_WORDS)
    ) u_irom (
        .addr(pc),
        .rom(rom),
        .inst(inst)
    );

    wire [6:0] opcode = inst[6:0];
    wire [4:0] rd     = inst[11:7];
    wire [2:0] funct3 = inst[14:12];
    wire [4:0] rs1    = inst[19:15];
    wire [4:0] rs2    = inst[24:20];
    wire [6:0] funct7 = inst[31:25];

    controller u_controller (
        .opcode(opcode),
        .funct3(funct3),
        .funct7(funct7),
        .alu_op(alu_op),
        .sext_op(sext_op),
        .rf_we(rf_we),
        .dram_we(dram_we),
        .jump(jump),
        .jalr(jalr),
        .s_op(s_op),
        .br(br)
    );

    rf u_rf (
        .clk(clk),
        .rst_n(rst_n),
        .rr1(rs1),
        .rr2(rs2),
        .wr(rd),
        .we(rf_we),
        .wd(wd),
        .rd1(rd1),
        .rd2(rd2)
    );
    sext u_sext (
        .inst(inst),
        .sext_op(sext_op),
        .imm(imm)
    );
    wire [31:0] a =
    (alu_op == 5'd10) ? 32'b0 :
    (alu_op == 5'd11) ? pc :
                       rd1;
    wire [31:0] b =
    (sext_op == 3'b001 || sext_op == 3'b100 || sext_op == 3'b010 || alu_op == 5'd18) ? imm : rd2;
    alu u_alu (
        .a(a),
        .b(b),
        .alu_op(alu_op),
        .c(c),
        .f(f)
    );

    dram #(
        .RESET_PC(RESET_PC),
        .DATA_WORDS(DATA_WORDS),
        .DATA_HEX(DATA_HEX)
    ) u_dram (
        .clk(clk),
        .addr(c),
        .wdin(rd2),
        .s_op(s_op),
        .we(dram_we),
        .rdo(rdo)
    );


endmodule
