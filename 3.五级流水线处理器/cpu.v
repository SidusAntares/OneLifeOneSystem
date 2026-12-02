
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
    reg [31:0] rom [0:ROM_WORDS-1]; //get instruction from rom

    // 1. PC、指令 ROM、通用寄存器堆
    wire [31:0] if_pc, npc, if_inst, id_rd1, id_rd2;
    reg [31:0] id_pc, exe_pc, mem_pc;
    reg [31:0] id_inst, exe_rd2, mem_rd2;
    reg [4:0] id_alu_op, exe_alu_op, mem_alu_op; //ALU operation control signal
    wire [2:0] id_sext_op;
    reg id_br, exe_f, id_rf_we, exe_rf_we, mem_rf_we, wb_rf_we; //register write enable signal
    reg id_dram_we, exe_dram_we, mem_dram_we;
    reg id_jump, id_jalr; //conditional branch controll signal
    reg exe_br, exe_jump, exe_jalr, mem_jump;
    reg [31:0] exe_a, exe_b, exe_imm, mem_c, wb_wd;
    wire [31:0] id_imm, exe_c, mem_rdo;
    reg [4:0] exe_rd, mem_rd, wb_rd; //write register address

    wire [1:0] id_s_op;
    reg [1:0] exe_s_op, mem_s_op;

    reg id_valid, exe_valid, mem_valid, wb_valid;

    integer i;
    initial begin
        for (i = 0; i < ROM_WORDS; i = i + 1)
            rom[i] = 32'h00000013; // NOP

        $readmemh(INST_HEX, rom);
    end

    wire [31:0] id_a =
    (id_alu_op == 5'd10) ? 32'b0 :
    (id_alu_op == 5'd11) ? id_pc :
                       id_rd1;
    wire [31:0] id_b = (id_sext_op == 3'b001 || id_sext_op == 3'b100
    || id_sext_op == 3'b010 || id_alu_op == 5'd18) ? id_imm : id_rd2;

    wire [31:0] mem_rdo_shift = mem_rdo >> {mem_c[1:0], 3'b0}; //shift the data read from dram to the right position
    wire [31:0] mem_wd = (mem_alu_op == 5'd23) ? mem_rdo :
            (mem_alu_op == 5'd22) ? {{16'b0}, mem_rdo_shift[15:0]} :
            (mem_alu_op == 5'd21) ? {{16{mem_rdo_shift[15]}}, mem_rdo_shift[15:0]} :
            (mem_alu_op == 5'd20) ? {{24'b0}, mem_rdo_shift[7:0]} :
            (mem_alu_op == 5'd19) ? {{24{mem_rdo_shift[7]}}, mem_rdo_shift[7:0]} :
            mem_jump ? mem_pc + 4 : mem_c; //write data to register

    wire [6:0] id_opcode = id_inst[6:0];
    wire [4:0] id_rd = id_inst[11:7];
    wire [2:0] id_funct3 = id_inst[14:12];
    wire [4:0] id_rs1    = id_inst[19:15];
    wire [4:0] id_rs2    = id_inst[24:20];
    wire [6:0] id_funct7 = id_inst[31:25];

    wire redirect = exe_valid && (exe_jump || (exe_f && exe_br) || exe_jalr); //redirect signal

    wire id_use_rs1, id_use_rs2; //indicate whether the instruction uses rs1 and rs2
    wire exe_hazard = exe_valid && exe_rf_we && id_valid &&
    (exe_rd != 5'b0) && (id_use_rs1 && (exe_rd == id_rs1) ||
    id_use_rs2 && (exe_rd == id_rs2)) && !redirect;
    wire mem_hazard = mem_valid && mem_rf_we && id_valid &&
    (mem_rd != 5'b0) && (id_use_rs1 && (mem_rd == id_rs1)
    || id_use_rs2 && (mem_rd == id_rs2));
    wire wb_hazard = wb_valid && wb_rf_we && id_valid &&
    (wb_rd != 5'b0) && (id_use_rs1 && (wb_rd == id_rs1)
    || id_use_rs2 && (wb_rd == id_rs2));
    wire stall = exe_hazard &&
    (exe_alu_op >= 5'd19 && exe_alu_op <= 5'd23); //stall signal

    reg mem_exe_hazard_rs1, mem_exe_hazard_rs2;
    reg wb_mem_hazard_rs1, wb_mem_hazard_rs2;
    wire [31:0] exe_a_hazard = mem_exe_hazard_rs1 ? mem_c : (wb_mem_hazard_rs1 ? wb_wd : exe_a);
    wire [31:0] exe_b_hazard = mem_exe_hazard_rs2 ? mem_c : (wb_mem_hazard_rs2 ? wb_wd : exe_b);
    wire wb_id_hazard_rs1 = wb_hazard & id_use_rs1 && (wb_rd == id_rs1);
    wire wb_id_hazard_rs2 = wb_hazard & id_use_rs2 && (wb_rd == id_rs2);
    wire [31:0] exe_rd2_value = mem_exe_hazard_rs2 ? mem_c :
    (wb_mem_hazard_rs2 ? wb_wd : exe_rd2);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            id_valid <= 1'b0;
            exe_valid <= 1'b0;
            mem_valid <= 1'b0;
            wb_valid <= 1'b0;

            id_pc <= 32'b0;
            id_inst <= 32'b0;

            mem_exe_hazard_rs1 <= 1'b0;
            mem_exe_hazard_rs2 <= 1'b0;
            wb_mem_hazard_rs1 <= 1'b0;
            wb_mem_hazard_rs2 <= 1'b0;

            exe_pc <= 32'b0;
            exe_imm <= 32'b0;
            exe_s_op <= 2'b0;
            exe_br <= 1'b0;
            exe_jump <= 1'b0;
            exe_jalr <= 1'b0;
            exe_a <= 32'b0;
            exe_b <= 32'b0;
            exe_alu_op <= 5'b0;
            exe_rd2 <= 32'b0;
            exe_dram_we <= 1'b0;
            exe_rf_we <= 1'b0;
            exe_rd <= 5'b0;

            mem_pc <= 32'b0;
            mem_c <= 32'b0;
            mem_jump <= 1'b0;
            mem_alu_op <= 5'b0;
            mem_s_op <= 2'b0;
            mem_rd2 <= 32'b0;
            mem_dram_we <= 1'b0;
            mem_rf_we <= 1'b0;
            mem_rd <= 5'b0;

            wb_rd <= 5'b0;
            wb_rf_we <= 1'b0;
            wb_wd <= 32'b0;
        end else begin
            if (stall) begin
                id_pc <= id_pc;
                id_inst <= id_inst;
            end else begin
                id_pc <= if_pc;
                id_inst <= if_inst;
            end
            id_valid <= 1'b1 && !redirect;
            exe_valid <= id_valid && !redirect && !stall;
            mem_valid <= exe_valid;
            wb_valid <= mem_valid;

            mem_exe_hazard_rs1 <= exe_hazard & id_use_rs1 && (exe_rd == id_rs1);
            mem_exe_hazard_rs2 <= exe_hazard & id_use_rs2 && (exe_rd == id_rs2);
            wb_mem_hazard_rs1 <= mem_hazard & id_use_rs1 && (mem_rd == id_rs1);
            wb_mem_hazard_rs2 <= mem_hazard & id_use_rs2 && (mem_rd == id_rs2);

            exe_pc <= id_pc;
            exe_imm <= id_imm;
            exe_s_op <= id_s_op;
            exe_br <= id_br;
            exe_jump <= id_jump;
            exe_jalr <= id_jalr;
            exe_a <= id_a;
            exe_b <= id_b;
            exe_alu_op <= id_alu_op;
            exe_rd2 <= id_rd2;
            exe_dram_we <= id_dram_we;
            exe_rf_we <= id_rf_we;
            exe_rd <= id_rd;

            mem_pc <= exe_pc;
            mem_c <= exe_c;
            mem_jump <= exe_jump;
            mem_alu_op <= exe_alu_op;
            mem_s_op <= exe_s_op;
            mem_rd2 <= exe_rd2_value;
            mem_dram_we <= exe_dram_we;
            mem_rf_we <= exe_rf_we;
            mem_rd <= exe_rd;

            wb_rd <= mem_rd;
            wb_rf_we <= mem_rf_we;
            wb_wd <= mem_wd;
        end
    end

    pc #(
        .RESET_PC(RESET_PC)
    ) u_pc (
        .clk(clk),
        .rst_n(rst_n),
        .din((stall && !redirect)? if_pc : npc),
        .if_pc(if_pc)
    );
    npc u_npc (
        .exe_imm(exe_imm),
        .exe_valid(exe_valid),
        .exe_jump(exe_jump),
        .exe_f(exe_f),
        .exe_br(exe_br),
        .exe_jalr(exe_jalr),
        .exe_alu_c(exe_c),
        .exe_pc(exe_pc),
        .if_pc(if_pc),
        .npc(npc)
    );
    irom #(
        .RESET_PC(RESET_PC),
        .ROM_WORDS(ROM_WORDS)
    ) u_irom (
        .if_pc(if_pc),
        .rom(rom),
        .if_inst(if_inst)
    );

    controller u_controller (
        .id_opcode(id_opcode),
        .id_funct3(id_funct3),
        .id_funct7(id_funct7),
        .id_alu_op(id_alu_op),
        .id_sext_op(id_sext_op),
        .id_rf_we(id_rf_we),
        .id_dram_we(id_dram_we),
        .id_jump(id_jump),
        .id_jalr(id_jalr),
        .id_s_op(id_s_op),
        .id_br(id_br),
        .id_use_rs1(id_use_rs1),
        .id_use_rs2(id_use_rs2)
    );

    rf u_rf (
        .clk(clk),
        .rst_n(rst_n),
        .id_rr1(id_rs1),
        .id_rr2(id_rs2),
        .wb_wr(wb_rd),
        .wb_wd(wb_wd),
        .wb_we(wb_rf_we),
        .wb_valid(wb_valid),

        .wb_id_hazard_rs1(wb_id_hazard_rs1),
        .wb_id_hazard_rs2(wb_id_hazard_rs2),

        .id_rd1(id_rd1),
        .id_rd2(id_rd2)
    );
    sext u_sext (
        .id_inst(id_inst),
        .id_sext_op(id_sext_op),
        .id_imm(id_imm)
    );
    alu u_alu (
        .exe_a(exe_a_hazard),
        .exe_b(exe_dram_we ? exe_b : exe_b_hazard), //use dram_we distinguish sw
        .exe_alu_op(exe_alu_op),
        .exe_c(exe_c),
        .exe_f(exe_f)
    );

    dram #(
        .RESET_PC(RESET_PC),
        .DATA_WORDS(DATA_WORDS),
        .DATA_HEX(DATA_HEX)
    ) u_dram (
        .clk(clk),
        .mem_wdin(mem_rd2),
        .mem_s_op(mem_s_op),
        .mem_we(mem_dram_we),
        .mem_valid(mem_valid),
        .mem_alu_op(mem_alu_op),
        .mem_c(mem_c),
        .mem_pc(mem_pc),
        .mem_jump(mem_jump),
        .mem_rdo(mem_rdo)
    );


endmodule
