module dram #(
    parameter [31:0] RESET_PC = 32'h80000000,
    parameter integer DATA_WORDS = 16384,
    parameter DATA_HEX = "simple_data.hex"
)(
    input wire clk,
    input wire [31:0] addr,
    input wire [31:0] wdin,
    input wire [1:0] s_op, //store operation control signal
    input wire we,
    output wire [31:0] rdo
);
reg [31:0] ram [0:DATA_WORDS-1];
integer i;
initial begin
    for (i = 0; i < DATA_WORDS; i = i + 1)
        ram[i] = 32'h0;
    $readmemh(DATA_HEX, ram);
end

wire [31:0] index = (addr - RESET_PC) >> 2; //delete base address and get index
assign rdo = ram[index]; //delete base address and get index
always @(posedge clk) begin
    if (we) begin
        case (s_op)
            2'b01: begin // sb
                case (addr[1:0])
                    2'b00: ram[index][7:0]   <= wdin[7:0];
                    2'b01: ram[index][15:8]  <= wdin[7:0];
                    2'b10: ram[index][23:16] <= wdin[7:0];
                    2'b11: ram[index][31:24] <= wdin[7:0];
                endcase
            end

            2'b10: begin // sh，自然对齐
                case (addr[1:0])
                    2'b00: ram[index][15:0]  <= wdin[15:0];
                    2'b10: ram[index][31:16] <= wdin[15:0];
                    default: ;
                endcase
            end
            2'b11: ram[index] <= wdin; // sw
            default: ram[index] <= ram[index]; // do nothing
        endcase
    end
end
endmodule
