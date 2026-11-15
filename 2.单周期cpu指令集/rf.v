module rf(
    input wire clk,
    input wire rst_n,
    input wire [4:0] rr1,
    input wire [4:0] rr2,
    input wire [4:0] wr,
    input wire [31:0] wd,
    input wire we,

    output reg [31:0] rd1,
    output reg [31:0] rd2
);

reg [31:0] regs [0:31];

assign rd1 = (rr1 == 0) ? 32'b0 : regs[rr1];
assign rd2 = (rr2 == 0) ? 32'b0 : regs[rr2];
always @(posedge clk or negedge rst_n) begin
    if (!rst_n) begin
        for (integer i = 0; i < 32; i = i + 1)
            regs[i] <= 32'b0;
    end else begin
        if (we && wr != 0)
            regs[wr] <= wd;
    end
end
endmodule

module sext(
    input wire [31:0] inst,
    input wire [2:0] sext_op,
    output reg [31:0] imm
);
always @(*) begin
    case (sext_op)
        3'b001: begin
            if (inst[6:0] == 7'b0010011 &&
                (inst[14:12] == 3'b001 || inst[14:12] == 3'b101)) begin
                imm = {27'b0, inst[24:20]}; // I-type shift instructions
            end else begin
                imm = {{20{inst[31]}}, inst[31:20]}; // I-type
            end
        end
        3'b010 : begin
            imm = {{20{inst[31]}}, inst[31:25], inst[11:7]}; // S-type
        end
        3'b011: begin
            imm = {{19{inst[31]}}, inst[31], inst[7],
                inst[30:25], inst[11:8], 1'b0}; // B-type
        end
        3'b100: begin
            imm = {inst[31:12], 12'b0}; // U-type
        end
        3'b101: begin
            imm = {{11{inst[31]}}, inst[31], inst[19:12],
                inst[20], inst[30:21], 1'b0}; // J-type
        end
        default: imm = 32'b0;
    endcase
end

endmodule