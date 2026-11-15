`timescale 1ns/1ps
module tb_rtype;
    reg clk = 0;
    reg rst_n = 0;
    always #5 clk = ~clk;
    cpu_top dut (.clk(clk), .rst_n(rst_n));
    integer count = 0;
    integer i;
    reg [31:0] instructions [0:63];
    reg [31:0] expected [0:63];
    integer dest [0:63];
    reg expected_we [0:63];

    // Encode instructions only; expected results below are hand-derived literals.
    function automatic [31:0] enc(input [6:0] f7, input [2:0] f3,
                                  input [4:0] rd, input [4:0] rs1, rs2);
        enc = {f7, rs2, rs1, f3, rd, 7'b0110011};
    endfunction
    task automatic add_test(input [6:0] f7, input [2:0] f3,
                            input [4:0] rd, input [4:0] rs1, rs2,
                            input [31:0] result);
        instructions[count] = enc(f7, f3, rd, rs1, rs2);
        expected[count] = result;
        dest[count] = rd;
        expected_we[count] = 1;
        count = count + 1;
    endtask

    task automatic add_i(input [2:0] f3, input [11:0] immediate,
                         input [4:0] rs1, input [31:0] result);
        instructions[count] = {immediate, rs1, f3, 5'd28, 7'b0010011};
        expected[count] = result;
        dest[count] = 28;
        expected_we[count] = 1;
        count = count + 1;
    endtask

    task automatic add_u(input [6:0] opcode, input [19:0] immediate,
                         input [4:0] rd, input [31:0] result);
        instructions[count] = {immediate, rd, opcode};
        expected[count] = result;
        dest[count] = rd;
        expected_we[count] = 1;
        count = count + 1;
    endtask

    initial begin
        // Test-only setup: x1=-1, x2=1, x3=0x80000000, x4=32, x5=4.
        // No instruction implementation is bypassed after this setup.
        add_test(0,    0, 10, 1, 2, 32'h00000000); // add, overflow wraps
        add_test('h20, 0, 11, 0, 2, 32'hffffffff); // sub
        add_test(0,    1, 12, 2, 5, 32'h00000010); // sll
        add_test(0,    5, 13, 3, 2, 32'h40000000); // srl
        add_test('h20, 5, 14, 3, 2, 32'hc0000000); // sra
        add_test(0,    4, 15, 1, 2, 32'hfffffffe); // xor
        add_test(0,    6, 16, 3, 2, 32'h80000001); // or
        add_test(0,    7, 17, 1, 3, 32'h80000000); // and
        add_test(0,    2, 18, 1, 2, 32'h00000001); // signed -1 < 1
        add_test(0,    3, 19, 1, 2, 32'h00000000); // unsigned max < 1
        add_test(0,    0, 20,19, 2, 32'h00000001); // immediate dependency
        add_test(0,    0, 20,20, 2, 32'h00000002); // rd == rs1
        add_test(0,    1, 21, 2, 4, 32'h00000001); // shift 32 -> shift 0
        add_test(0,    5, 22, 3, 1, 32'h00000001); // shift low 5 bits = 31
        add_test('h20, 5, 23, 3, 1, 32'hffffffff);
        add_test(0,    2, 24, 2, 1, 32'h00000000); // signed 1 < -1: false
        add_test(0,    3, 25, 2, 1, 32'h00000001); // unsigned 1 < max
        add_test(0,    2, 26, 3, 3, 32'h00000000); // equality
        add_test(0,    0,  0, 2, 2, 32'h00000000); // ignore x0 write
        add_test(0,    0, 27, 0, 2, 32'h00000001); // read x0 after write
        add_test(1,    0, 27, 2, 2, 32'h00000001); // unsupported funct7: no write
        expected_we[count-1] = 0;
        // Unsupported opcode must not write x27 either.
        instructions[count] = 32'h00000d8f; // unsupported opcode 0001111
        expected[count] = 1;
        dest[count] = 27;
        expected_we[count] = 0;
        count = count + 1;

        add_i(0, 12'h020, 2, 32'h00000021); // addi 1+32; immediate high bits nonzero
        add_i(0, 12'hfff, 2, 32'h00000000); // addi 1-1
        add_i(0, 12'h800, 0, 32'hfffff800); // -2048
        add_i(0, 12'h7ff, 0, 32'h000007ff); // +2047
        add_i(7, 12'h800, 1, 32'hfffff800); // andi sign-extended immediate
        add_i(6, 12'h800, 2, 32'hfffff801); // ori
        add_i(4, 12'hfff, 2, 32'hfffffffe); // xori
        add_i(2, 12'hfff, 0, 32'h00000000); // slti 0 < -1 false
        add_i(2, 12'h000, 1, 32'h00000001); // slti -1 < 0
        add_i(3, 12'hfff, 2, 32'h00000001); // sltiu 1 < unsigned(-1)
        add_i(3, 12'hfff, 1, 32'h00000000); // sltiu equality
        add_i(1, 12'h01f, 2, 32'h80000000); // slli 1,31
        add_i(1, 12'h000, 3, 32'h80000000); // slli shift zero
        add_i(5, 12'h001, 3, 32'h40000000); // srli
        add_i(5, 12'h401, 3, 32'hc0000000); // srai
        add_i(5, 12'h01f, 3, 32'h00000001); // srli 31
        add_i(5, 12'h41f, 3, 32'hffffffff); // srai 31

        // U-type results are literal expectations for this instruction layout.
        // Nonzero high bits catch immediate truncation; AUIPC uses its own PC.
        add_u(7'h37, 20'h12345, 29, 32'h12345000); // index 39
        add_i(0, 12'hfff, 29, 32'h12344fff); // dependent LUI -> ADDI
        add_u(7'h37, 20'h80000, 29, 32'h80000000);
        add_u(7'h37, 20'hfffff, 29, 32'hfffff000);
        add_u(7'h37, 20'h00000, 29, 32'h00000000);
        add_u(7'h17, 20'h00000, 29, 32'h800000b0); // index 44: PC, not PC+4
        add_u(7'h17, 20'h12345, 29, 32'h923450b4);
        add_u(7'h17, 20'h80000, 29, 32'h000000b8); // wraps to low 32 bits
        add_u(7'h17, 20'hfffff, 29, 32'h7ffff0bc);
        add_i(0, 12'h001, 29, 32'h7ffff0bd); // dependent AUIPC -> ADDI
        add_u(7'h37, 20'h12345, 0, 32'h00000000); // ignore write to x0
        add_u(7'h17, 20'h12345, 0, 32'h00000000);
        add_test(0, 0, 30, 29, 2, 32'h7ffff0bd); // switch back to R-type

        #1; // Let DUT's initial ROM load finish before test setup.
        for (i=0; i<count; i=i+1) dut.rom[i] = instructions[i];
        repeat (2) @(negedge clk);
        for (i=0; i<32; i=i+1)
            if (dut.u_rf.regs[i] !== 0) $fatal(1,"Reset x%0d failed",i);
        if (dut.pc !== 32'h80000000) $fatal(1,"Reset PC failed");
        dut.u_rf.regs[1] = 32'hffffffff;
        dut.u_rf.regs[2] = 1;
        dut.u_rf.regs[3] = 32'h80000000;
        dut.u_rf.regs[4] = 32;
        dut.u_rf.regs[5] = 4;
        rst_n = 1;
        for (i=0; i<count; i=i+1) begin
            #1;
            if (dut.pc !== (32'h80000000 + 4*i) || dut.inst !== instructions[i])
                $fatal(1,"Fetch failed at test %0d: PC=%h inst=%h",i,dut.pc,dut.inst);
            if (dut.rf_we !== expected_we[i])
                $fatal(1,"Register write control failed at test %0d",i);
            if (dut.dram_we !== 0) $fatal(1,"Arithmetic instruction wrote data memory");
            @(posedge clk);
            #1; // Observe after nonblocking register and PC updates.
            if (dut.u_rf.regs[dest[i]] !== expected[i])
                $fatal(1,"Test %0d inst=%h x%0d=%h expected=%h",i,
                       instructions[i],dest[i],dut.u_rf.regs[dest[i]],expected[i]);
            if (dut.u_rf.regs[0] !== 0) $fatal(1,"x0 changed");
            if (dut.pc !== (32'h80000004 + 4*i)) $fatal(1,"PC increment failed");
            $display("PASS %0d: inst=%h x%0d=%h",i,instructions[i],dest[i],expected[i]);
            @(negedge clk);
        end
        $display("ALL R/I/U TESTS PASSED: %0d",count);
        $finish;
    end
    initial begin
        #10000;
        $fatal(1,"R-type test timeout");
    end
endmodule
