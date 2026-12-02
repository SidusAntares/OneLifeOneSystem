module controller(
    input wire [6:0] id_opcode,
    input wire [2:0] id_funct3,
    input wire [6:0] id_funct7,
    output reg id_rf_we,
    output reg id_dram_we,
    output reg [4:0] id_alu_op,
    output reg [2:0] id_sext_op,
    output reg [1:0] id_s_op,
    output reg id_jalr,
    output reg id_jump,
    output reg id_br, //condition branch control signal
    output reg id_use_rs1,
    output reg id_use_rs2
);
always @(*) begin
    id_dram_we = 1'b0;
    id_br = 1'b0;
    id_jump = 1'b0;
    id_jalr = 1'b0;
    id_s_op = 2'b0;
    case (id_opcode)
        7'b0110011: begin // R-type
            id_sext_op = 3'b000;
            id_rf_we = 1'b1;
            id_use_rs1 = 1'b1;
            id_use_rs2 = 1'b1;
            case ({id_funct7, id_funct3})
                {7'b0000000,3'b000}: id_alu_op = 5'd0; // add
                {7'b0100000,3'b000}: id_alu_op = 5'd1; // sub
                {7'b0000000,3'b111}: id_alu_op = 5'd2; // and
                {7'b0000000,3'b110}: id_alu_op = 5'd3; // or
                {7'b0000000,3'b100}: id_alu_op = 5'd4; // xor
                {7'b0000000,3'b001}: id_alu_op = 5'd5; // sll
                {7'b0000000,3'b101}: id_alu_op = 5'd6; // srl
                {7'b0100000,3'b101}: id_alu_op = 5'd7; // sra
                {7'b0000000,3'b010}: id_alu_op = 5'd8; // slt
                {7'b0000000,3'b011}: id_alu_op = 5'd9; // sltu
                default: begin
                    id_alu_op = 5'd0;
                    id_rf_we = 1'b0;
                end
            endcase
        end
        7'b0010011: begin // I-type
            id_sext_op = 3'b001;
            id_rf_we = 1'b1;
            id_use_rs1 = 1'b1;
            id_use_rs2 = 1'b0;
            case ( id_funct3)
                3'b000: id_alu_op = 5'd0; // addi
                3'b111: id_alu_op = 5'd2; // andi
                3'b110: id_alu_op = 5'd3; // ori
                3'b100: id_alu_op = 5'd4; // xori
                3'b001: begin
                    id_alu_op = 5'd5;
                    if (id_funct7 != 7'b0000000)
                        id_rf_we = 1'b0;
                end // slli
                3'b101: begin
                    case (id_funct7)
                        7'b0000000: id_alu_op = 5'd6; // SRL
                        7'b0100000: id_alu_op = 5'd7; // SRA
                        default: begin
                            id_alu_op = 5'd0;
                            id_rf_we = 1'b0;
                        end
                    endcase
                end
                3'b010: id_alu_op = 5'd8; // slti
                3'b011: id_alu_op = 5'd9; // sltiu
                default: begin
                    id_alu_op = 5'd0;
                    id_rf_we = 1'b0;
                end
            endcase
        end
        7'b0110111: begin // lui
            id_sext_op = 3'b100;
            id_rf_we = 1'b1;
            id_alu_op = 5'd10;
            id_use_rs1 = 1'b0;
            id_use_rs2 = 1'b0;
        end
        7'b0010111: begin // auipc
            id_sext_op = 3'b100;
            id_rf_we = 1'b1;
            id_alu_op = 5'd11; // add
            id_use_rs1 = 1'b0;
            id_use_rs2 = 1'b0;
        end
        7'b1100011: begin // B-type
            id_sext_op = 3'b011;
            id_rf_we = 1'b0;
            id_br = 1'b1;
            id_use_rs1 = 1'b1;
            id_use_rs2 = 1'b1;
            case (id_funct3)
                3'b000: id_alu_op = 5'd12; // beq
                3'b001: id_alu_op = 5'd13; // bne
                3'b100: id_alu_op = 5'd14; // blt
                3'b110: id_alu_op = 5'd15; // bltu
                3'b101: id_alu_op = 5'd16; // bge
                3'b111: id_alu_op = 5'd17; // bgeu
                default: begin
                    id_alu_op = 5'd0;
                    id_br = 1'b0;
                end
            endcase
        end
        7'b1100111: begin // I-type jalr
            id_sext_op = 3'b001;
            id_alu_op = 5'd18;
            id_rf_we = (id_funct3 == 3'b000);
            id_jump  = (id_funct3 == 3'b000);
            id_jalr  = (id_funct3 == 3'b000);
            id_use_rs1 = 1'b1;
            id_use_rs2 = 1'b0;
        end
        7'b0000011: begin // I-type load
            id_sext_op = 3'b001;
            id_rf_we = 1'b1;
            id_use_rs1 = 1'b1;
            id_use_rs2 = 1'b0;
            case (id_funct3)
                3'b000: id_alu_op = 5'd19; // lb
                3'b100: id_alu_op = 5'd20; // lbu
                3'b001: id_alu_op = 5'd21; // lh
                3'b101: id_alu_op = 5'd22; // lhu
                3'b010: id_alu_op = 5'd23; // lw
                default: begin
                    id_alu_op = 5'd0;
                    id_rf_we = 1'b0;
                end
            endcase
        end
        7'b0100011 : begin // S-type store
            id_sext_op = 3'b010;
            id_rf_we = 1'b0;
            id_dram_we = 1'b1;
            id_alu_op = 5'd24;
            id_use_rs1 = 1'b1;
            id_use_rs2 = 1'b1;
            case (id_funct3)
                3'b000: id_s_op = 2'b01; // sb
                3'b001: id_s_op = 2'b10; // sh
                3'b010: id_s_op = 2'b11; // sw
                default: begin
                    id_alu_op = 5'd0;
                    id_dram_we = 1'b0;
                end
            endcase
        end
        7'b1101111 : begin // J-type
            id_jump = 1'b1;
            id_sext_op = 3'b101;
            id_rf_we = 1'b1;
            id_alu_op = 5'd0; // add
            id_use_rs1 = 1'b0;
            id_use_rs2 = 1'b0;
        end
        default: begin
            id_sext_op = 3'b000;
            id_rf_we = 1'b0;
            id_alu_op = 5'b00000;
            id_use_rs1 = 1'b0;
            id_use_rs2 = 1'b0;
        end
    endcase
end

endmodule