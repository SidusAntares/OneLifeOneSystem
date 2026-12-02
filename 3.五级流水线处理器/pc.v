module pc #(
    parameter [31:0] RESET_PC = 32'h80000000
)(
    input wire clk,
    input wire rst_n,
    input wire [31:0] din,
    output reg [31:0] if_pc
);

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        if_pc <= RESET_PC;
    end else begin
        if_pc <= din;
    end
end

endmodule

module npc(
    input wire [31:0] exe_imm,
    input wire exe_valid,
    input wire exe_jump,
    input wire exe_f,
    input wire exe_br,
    input wire exe_jalr,
    input wire [31:0] exe_alu_c,
    input wire [31:0] exe_pc,
    input wire [31:0] if_pc,
    output wire [31:0] npc
);

assign npc = exe_valid && exe_jalr ? exe_alu_c :
exe_valid && (exe_f & exe_br || exe_jump) ? exe_pc + exe_imm : if_pc + 4;

endmodule
