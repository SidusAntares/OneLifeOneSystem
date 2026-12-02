module alu(
    input wire [31:0] exe_a,
    input wire [31:0] exe_b,
    input wire [4:0] exe_alu_op,
    output reg [0:0] exe_f,
    output reg [31:0] exe_c
);

always @(*) begin
    exe_c = 32'h0;
    exe_f = 1'b0;
    case (exe_alu_op)
        5'd0: exe_c = exe_a + exe_b; // add
        5'd1: exe_c = exe_a - exe_b; // sub
        5'd2: exe_c = exe_a & exe_b; // and
        5'd3: exe_c = exe_a | exe_b; // or
        5'd4: exe_c = exe_a ^ exe_b; // xor
        5'd5: exe_c = exe_a << exe_b[4:0]; // sll
        5'd6: exe_c = exe_a >> exe_b[4:0]; // srl
        5'd7: exe_c = $signed(exe_a) >>> exe_b[4:0]; // sra
        5'd8: exe_c = ($signed(exe_a) < $signed(exe_b)) ? 32'h1 : 32'h0; // slt
        5'd9: exe_c = (exe_a < exe_b) ? 32'h1 : 32'h0; // sltu
        5'd10: exe_c = exe_b; // LUI
        5'd11: exe_c = exe_a + exe_b; // AUIPC
        5'd12: exe_f = exe_a==exe_b; // beq
        5'd13: exe_f = exe_a!=exe_b; // bne
        5'd14: exe_f = $signed(exe_a) < $signed(exe_b); // blt
        5'd15: exe_f = exe_a < exe_b; // bltu
        5'd16: exe_f = $signed(exe_a) >= $signed(exe_b); // bge
        5'd17: exe_f = exe_a >= exe_b; // bgeu
        5'd18: exe_c = (exe_a + exe_b) & 32'hFFFFFFFE; // jalr
        5'd19, 5'd20, 5'd21, 5'd22, 5'd23, 5'd24, 5'd25, 5'd26: exe_c = exe_a + exe_b; // lw
    default: begin
        exe_c = 32'h0;
        exe_f = 1'b0;
    end
    endcase
end
endmodule
