module pc #(
    parameter [31:0] RESET_PC = 32'h80000000
)(
    input wire clk,
    input wire rst_n,
    input wire [31:0] din,
    output reg [31:0] pc
);

always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        pc <= RESET_PC;
    end else begin
        pc <= din;
    end
end

endmodule

module npc(
    input wire clk,
    input wire [31:0] offset,
    input wire jump,
    input wire taken,
    input wire jalr,
    input wire [31:0] alu_c,
    input wire [31:0] pc,
    output wire [31:0] npc
);
assign npc = jalr ? alu_c : (taken || jump) ? pc + offset : pc + 4;

endmodule