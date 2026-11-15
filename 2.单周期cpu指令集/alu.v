module alu(
    input wire [31:0] a,
    input wire [31:0] b,
    input wire [4:0] alu_op,
    output reg [0:0] f,
    output reg [31:0] c
);
always @(*) begin
    c = 32'h0;
    f = 1'b0;
    case (alu_op)
        5'd0: c = a + b; // add
        5'd1: c = a - b; // sub
        5'd2: c = a & b; // and
        5'd3: c = a | b; // or
        5'd4: c = a ^ b; // xor
        5'd5: c = a << b[4:0]; // sll
        5'd6: c = a >> b[4:0]; // srl
        5'd7: c = $signed(a) >>> b[4:0]; // sra
        5'd8: c = ($signed(a) < $signed(b)) ? 32'h1 : 32'h0; // slt
        5'd9: c = (a < b) ? 32'h1 : 32'h0; // sltu
        5'd10: c = b; // LUI
        5'd11: c = a + b; // AUIPC
        5'd12: f = a==b; // beq
        5'd13: f = a!=b; // bne
        5'd14: f = $signed(a) < $signed(b); // blt
        5'd15: f = a < b; // bltu
        5'd16: f = $signed(a) >= $signed(b); // bge
        5'd17: f = a >= b; // bgeu
        5'd18: c = (a + b) & 32'hFFFFFFFE; // jalr
        5'd19, 5'd20, 5'd21, 5'd22, 5'd23, 5'd24, 5'd25, 5'd26: c = a + b; // lw
    default: begin
        c = 32'h0;
        f = 1'b0;
    end
    endcase
end
endmodule
