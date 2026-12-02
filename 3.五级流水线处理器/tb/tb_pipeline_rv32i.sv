`timescale 1ns/1ps
module tb_pipeline_rv32i;
    // Change "all" to "lw", "jalr", or another name below for a single test.
    localparam string TEST_NAME = "all";
    localparam int MAX_CYCLES = 200000;
    localparam int TEST_COUNT = 38;
    localparam string TESTS [0:TEST_COUNT-1] = '{
        "simple", "add", "addi", "and", "andi", "auipc", "beq", "bge", "bgeu", "blt", "bltu", "bne",
        "jal", "jalr", "lb", "lbu", "lh", "lhu", "lui", "lw", "or", "ori", "sb", "sh", "sll", "slli",
        "slt", "slti", "sltiu", "sltu", "sra", "srai", "srl", "srli", "sub", "sw", "xor", "xori"
    };

    logic clk = 0, rst_n = 0;
    always #5 clk = ~clk;
    cpu_top dut(.clk(clk), .rst_n(rst_n));

    wire [31:0] pc = dut.exe_pc, alu_result = dut.exe_c;
    wire [31:0] a0 = dut.u_rf.regs[10], gp = dut.u_rf.regs[3];
    logic [31:0] exe_inst, mem_inst, wb_inst;

    // Carry a copy of the instruction for checking, using the DUT's valid bits.
    always @(posedge clk) begin
        exe_inst <= dut.id_inst;
        mem_inst <= exe_inst;
        wb_inst <= mem_inst;
    end

    logic test_done = 0, test_pass = 0;
    integer test_index = -1, passed = 0, failed = 0, cycles = 0;

    task automatic require_image(input string path);
        integer fd;
        fd = $fopen(path, "r");
        if (!fd) $fatal(1, "Cannot open %s; add the HEX files to Vivado Simulation Sources", path);
        $fclose(fd);
    endtask

    task automatic run_test(input string name);
        string inst_file, data_file, reason;
        logic finished;
        // Reset between programs; full-depth HEX restores all ROM/RAM words.
        @(negedge clk);
        rst_n = 0;
        test_done = 0;
        test_pass = 0;
        cycles = 0;
        inst_file = {name, "_inst.hex"};
        data_file = {name, "_data.hex"};
        require_image(inst_file);
        require_image(data_file);
        $readmemh(inst_file, dut.rom);
        $readmemh(data_file, dut.u_dram.ram);
        repeat (4) @(negedge clk);
        rst_n = 1;
        reason = "timeout";
        finished = 0;
        while (!finished && cycles < MAX_CYCLES) begin
            @(posedge clk);
            cycles++;
            if (dut.wb_valid && wb_inst == 32'h00100073) begin
                // Older instructions have written back by the time EBREAK reaches WB.
                test_pass = (a0 === 32'h00c0ffee);
                reason = "EBREAK without success marker";
                finished = 1;
            end else if (dut.exe_valid) begin
                if ($isunknown({pc, exe_inst}) || pc < 32'h80000000 ||
                    pc >= 32'h80010000 || pc[1:0] != 0) begin
                    reason = "invalid fetch";
                    finished = 1;
                end else if (exe_inst[6:0] == 7'b0000011 || exe_inst[6:0] == 7'b0100011) begin
                    if ($isunknown(alu_result) || alu_result < 32'h80000000 || alu_result >= 32'h80010000 ||
                        (exe_inst[14:12] == 2 && alu_result[1:0] != 0) ||
                        ((exe_inst[14:12] == 1 || exe_inst[14:12] == 5) && alu_result[0] != 0)) begin
                        reason = "invalid data address/alignment";
                        finished = 1;
                    end
                end
            end
        end
        test_done = 1;
        if (test_pass) begin
            passed++;
            $display("[PASS] %s cycles=%0d a0=%08h", name, cycles, a0);
        end else begin
            failed++;
            $display("[FAIL] %s %s cycles=%0d pc=%08h inst=%08h a0=%08h gp=%08h", name, reason, cycles, pc, exe_inst, a0, gp);
        end
    endtask

    initial begin
        for (int i = 0; i < TEST_COUNT; i++) begin
            if (TEST_NAME == "all" || TEST_NAME == TESTS[i]) begin
                test_index = i;
                run_test(TESTS[i]);
            end
        end
        if (passed + failed == 0) $fatal(1, "Unknown TEST_NAME: %s", TEST_NAME);
        $display("RV32I SUMMARY: %0d/%0d PASS", passed, passed + failed);
        if (failed != 0) $fatal(1, "%0d program(s) failed", failed);
        $finish;
    end
endmodule
