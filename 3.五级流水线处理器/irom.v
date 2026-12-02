module irom #(
    parameter [31:0] RESET_PC = 32'h80000000,
    parameter integer ROM_WORDS = 16384
)(
    input wire [31:0] if_pc,
    input wire [31:0] rom [0:ROM_WORDS-1],
    output wire [31:0] if_inst
);
assign if_inst = rom[(if_pc - RESET_PC) >> 2];
endmodule
