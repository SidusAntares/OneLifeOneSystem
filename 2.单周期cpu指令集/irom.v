module irom #(
    parameter [31:0] RESET_PC = 32'h80000000,
    parameter integer ROM_WORDS = 16384
)(
    input wire [31:0] addr,
    input wire [31:0] rom [0:ROM_WORDS-1],
    output reg [31:0] inst
);
assign inst = rom[(addr - RESET_PC) >> 2];
endmodule
