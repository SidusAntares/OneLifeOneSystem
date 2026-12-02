module dram #(
    parameter [31:0] RESET_PC = 32'h80000000,
    parameter integer DATA_WORDS = 16384,
    parameter DATA_HEX = "simple_data.hex"
)(
    input wire clk,
    input wire [31:0] mem_wdin,
    input wire [1:0] mem_s_op, //store operation control signal
    input wire mem_we,
    input wire mem_valid,
    input wire [4:0] mem_alu_op,
    input wire [31:0] mem_c,
    input wire [31:0] mem_pc,
    input wire mem_jump,
    output wire [31:0] mem_rdo
);
reg [31:0] ram [0:DATA_WORDS-1];
integer i;
initial begin
    for (i = 0; i < DATA_WORDS; i = i + 1)
        ram[i] = 32'h0;
    $readmemh(DATA_HEX, ram);
end
wire [31:0] mem_index = (mem_c - RESET_PC) >> 2; //delete base address and get index
assign mem_rdo = ram[mem_index]; //delete base address and get index

always @(posedge clk) begin

    if (mem_we && mem_valid) begin
        case (mem_s_op)
            2'b01: begin // sb
                case (mem_c[1:0])
                    2'b00: ram[mem_index][7:0]   <= mem_wdin[7:0];
                    2'b01: ram[mem_index][15:8]  <= mem_wdin[7:0];
                    2'b10: ram[mem_index][23:16] <= mem_wdin[7:0];
                    2'b11: ram[mem_index][31:24] <= mem_wdin[7:0];
                endcase
            end

            2'b10: begin // sh，自然对齐
                case (mem_c[1:0])
                    2'b00: ram[mem_index][15:0]  <= mem_wdin[15:0];
                    2'b10: ram[mem_index][31:16] <= mem_wdin[15:0];
                    default: ;
                endcase
            end
            2'b11: ram[mem_index] <= mem_wdin; // sw
            default: ram[mem_index] <= ram[mem_index]; // do nothing
        endcase
    end
end
endmodule
