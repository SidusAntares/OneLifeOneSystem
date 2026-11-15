module controller(
    input wire [6:0] opcode,
    input wire [2:0] funct3,
    input wire [6:0] funct7,
    output reg rf_we,
    output reg dram_we,
    output reg [4:0] alu_op,
    output reg [2:0] sext_op,
    output reg [1:0] s_op,
    output reg jalr,
    output reg jump,
    output reg br //condition branch control signal
);
always @(*) begin
    dram_we = 1'b0;
    br = 1'b0;
    jump = 1'b0;
    jalr = 1'b0;
    s_op = 2'b0;
    case (opcode)
        7'b0110011: begin // R-type
            sext_op = 3'b000;
            rf_we = 1'b1;
            case ({funct7, funct3})
                {7'b0000000,3'b000}: alu_op = 5'd0; // add
                {7'b0100000,3'b000}: alu_op = 5'd1; // sub
                {7'b0000000,3'b111}: alu_op = 5'd2; // and
                {7'b0000000,3'b110}: alu_op = 5'd3; // or
                {7'b0000000,3'b100}: alu_op = 5'd4; // xor
                {7'b0000000,3'b001}: alu_op = 5'd5; // sll
                {7'b0000000,3'b101}: alu_op = 5'd6; // srl
                {7'b0100000,3'b101}: alu_op = 5'd7; // sra
                {7'b0000000,3'b010}: alu_op = 5'd8; // slt
                {7'b0000000,3'b011}: alu_op = 5'd9; // sltu
                default: begin
                    alu_op = 5'd0;
                    rf_we = 1'b0;
                end
            endcase
        end
        7'b0010011: begin // I-type
            sext_op = 3'b001;
            rf_we = 1'b1;
            case ( funct3)
                3'b000: alu_op = 5'd0; // addi
                3'b111: alu_op = 5'd2; // andi
                3'b110: alu_op = 5'd3; // ori
                3'b100: alu_op = 5'd4; // xori
                3'b001: begin
                    alu_op = 5'd5;
                    if (funct7 != 7'b0000000)
                        rf_we = 1'b0;
                end // slli
                3'b101: begin
                    case (funct7)
                        7'b0000000: alu_op = 5'd6; // SRL
                        7'b0100000: alu_op = 5'd7; // SRA
                        default: begin
                            alu_op = 5'd0;
                            rf_we = 1'b0;
                        end
                    endcase
                end
                3'b010: alu_op = 5'd8; // slti
                3'b011: alu_op = 5'd9; // sltiu
                default: begin
                    alu_op = 5'd0;
                    rf_we = 1'b0;
                end
            endcase
        end
        7'b0110111: begin // lui
            sext_op = 3'b100;
            rf_we = 1'b1;
            alu_op = 5'd10;
        end
        7'b0010111: begin // auipc
            sext_op = 3'b100;
            rf_we = 1'b1;
            alu_op = 5'd11; // add
        end
        7'b1100011: begin // B-type
            sext_op = 3'b011;
            rf_we = 1'b0;
            br = 1'b1;
            case (funct3)
                3'b000: alu_op = 5'd12; // beq
                3'b001: alu_op = 5'd13; // bne
                3'b100: alu_op = 5'd14; // blt
                3'b110: alu_op = 5'd15; // bltu
                3'b101: alu_op = 5'd16; // bge
                3'b111: alu_op = 5'd17; // bgeu
                default: begin
                    alu_op = 5'd0;
                    br = 1'b0;
                end
            endcase
        end
        7'b1100111: begin // I-type jalr
            sext_op = 3'b001;
            alu_op = 5'd18;
            rf_we = (funct3 == 3'b000);
            jump  = (funct3 == 3'b000);
            jalr  = (funct3 == 3'b000);
        end
        7'b0000011: begin // I-type load
            sext_op = 3'b001;
            rf_we = 1'b1;
            case (funct3)
                3'b000: alu_op = 5'd19; // lb
                3'b100: alu_op = 5'd20; // lbu
                3'b001: alu_op = 5'd21; // lh
                3'b101: alu_op = 5'd22; // lhu
                3'b010: alu_op = 5'd23; // lw
                default: begin
                    alu_op = 5'd0;
                    rf_we = 1'b0;
                end
            endcase
        end
        7'b0100011 : begin // S-type store
            sext_op = 3'b010;
            rf_we = 1'b0;
            dram_we = 1'b1;
            alu_op = 5'd24;
            case (funct3)
                3'b000: s_op = 2'b01; // sb
                3'b001: s_op = 2'b10; // sh
                3'b010: s_op = 2'b11; // sw
                default: begin
                    alu_op = 5'd0;
                    dram_we = 1'b0;
                end
            endcase
        end
        7'b1101111 : begin // J-type
            jump = 1'b1;
            sext_op = 3'b101;
            rf_we = 1'b1;
            alu_op = 5'd0; // add
        end
        default: begin
            sext_op = 3'b000;
            rf_we = 1'b0;
            alu_op = 5'b00000;
        end
    endcase
end

endmodule