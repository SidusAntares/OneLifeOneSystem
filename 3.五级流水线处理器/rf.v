module rf(
    input wire clk,
    input wire rst_n,
    input wire [4:0] id_rr1,
    input wire [4:0] id_rr2,
    input wire [4:0] wb_wr,
    input wire [31:0] wb_wd,
    input wire wb_we,
    input wire wb_valid,

    input wire wb_id_hazard_rs1,
    input wire wb_id_hazard_rs2,

    output reg [31:0] id_rd1,
    output reg [31:0] id_rd2
);

reg [31:0] regs [0:31];



assign id_rd1 = wb_id_hazard_rs1 ? wb_wd
: (id_rr1 == 0) ? 32'b0 : regs[id_rr1];
assign id_rd2 = wb_id_hazard_rs2 ? wb_wd
: (id_rr2 == 0) ? 32'b0 : regs[id_rr2];
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        for (integer i = 0; i < 32; i = i + 1)
            regs[i] <= 32'b0;
    end else begin
        if (wb_we && wb_wr && wb_valid != 0)
            regs[wb_wr] <= wb_wd;
    end
end
endmodule

module sext(
    input wire [31:0] id_inst,
    input wire [2:0] id_sext_op,
    output reg [31:0] id_imm
);
always @(*) begin
    case (id_sext_op)
        3'b001: begin
            if (id_inst[6:0] == 7'b0010011 &&
                (id_inst[14:12] == 3'b001 || id_inst[14:12] == 3'b101)) begin
                id_imm = {27'b0, id_inst[24:20]}; // I-type shift instructions
            end else begin
                id_imm = {{20{id_inst[31]}}, id_inst[31:20]}; // I-type
            end
        end
        3'b010 : begin
            id_imm = {{20{id_inst[31]}}, id_inst[31:25], id_inst[11:7]}; // S-type
        end
        3'b011: begin
            id_imm = {{19{id_inst[31]}}, id_inst[31], id_inst[7],
                id_inst[30:25], id_inst[11:8], 1'b0}; // B-type
        end
        3'b100: begin
            id_imm = {id_inst[31:12], 12'b0}; // U-type
        end
        3'b101: begin
            id_imm = {{11{id_inst[31]}}, id_inst[31], id_inst[19:12],
                id_inst[20], id_inst[30:21], 1'b0}; // J-type
        end
        default: id_imm = 32'b0;
    endcase
end

endmodule