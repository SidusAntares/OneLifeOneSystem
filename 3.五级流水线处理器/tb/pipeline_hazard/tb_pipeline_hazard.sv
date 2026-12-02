`timescale 1ns/1ps

module tb_pipeline_hazard;
    localparam logic [31:0] OK_PC = 32'h80000090;
    localparam logic [31:0] ERROR_PC = 32'h80000094;
    logic clk = 0, rst_n = 0;
    always #5 clk = ~clk;

    cpu_top #(
        .ROM_WORDS(64), .DATA_WORDS(64),
        .INST_HEX("hazard_inst.hex"), .DATA_HEX("hazard_data.hex")
    ) dut (.clk(clk), .rst_n(rst_n));

    // Mirror ID fields at the same edge as the DUT registers its forwarding selects.
    logic [4:0] exe_rs1, exe_rs2;
    logic exe_use_rs1, exe_use_rs2;
    logic [31:0] exe_inst;
    always @(posedge clk) begin
        exe_rs1 <= dut.id_rs1;
        exe_rs2 <= dut.id_rs2;
        exe_use_rs1 <= dut.id_use_rs1;
        exe_use_rs2 <= dut.id_use_rs2;
        exe_inst <= dut.id_inst;
    end

    function automatic bit is_load(input logic [4:0] op);
        return (op >= 5'd19 && op <= 5'd23);
    endfunction

    function automatic logic [1:0] expected_forward(input logic used, input logic [4:0] rs);
        if (used && rs != 0) begin
            if (dut.mem_valid && dut.mem_rf_we && dut.mem_rd == rs)
                return 2'b01;
            if (dut.wb_valid && dut.wb_rf_we && dut.wb_rd == rs)
                return 2'b10;
        end
        return 2'b00;
    endfunction

    wire [1:0] forward_a = dut.mem_exe_hazard_rs1 ? 2'b01 :
                           dut.wb_mem_hazard_rs1 ? 2'b10 : 2'b00;
    wire [1:0] forward_b = dut.mem_exe_hazard_rs2 ? 2'b01 :
                           dut.wb_mem_hazard_rs2 ? 2'b10 : 2'b00;
    wire load_use = dut.id_valid && dut.exe_valid && dut.exe_rf_we &&
                    is_load(dut.exe_alu_op) && dut.exe_rd != 0 &&
                    ((dut.id_use_rs1 && dut.id_rs1 == dut.exe_rd) ||
                     (dut.id_use_rs2 && dut.id_rs2 == dut.exe_rd));

    int cycles, stalls, mem_forwards, wb_forwards, dual_forwards, zero_checks;
    int beq_flushes, jal_flushes, ok_drain;
    logic [31:0] held_if_pc, held_id_pc, held_inst, redirect_target;
    logic stalled, flushed, was_exe_valid;

    initial begin
        repeat (2) @(negedge clk);
        rst_n = 1;
    end

    always @(posedge clk) begin
        if (rst_n) begin
            cycles++;
            if (cycles >= 1000)
                $fatal(1, "Timeout before reaching ok, IF PC=%h", dut.if_pc);
            if (dut.u_rf.regs[8] === 32'hff || (dut.exe_valid && dut.exe_pc == ERROR_PC))
                $fatal(1, "Program reached error, EX PC=%h s0=%h", dut.exe_pc, dut.u_rf.regs[8]);
            if (dut.stall !== load_use || (dut.stall && dut.redirect))
                $fatal(1, "Load-use stall or stall/flush mismatch at EX PC %h", dut.exe_pc);
            if (dut.stall)
                stalls++;

            if (dut.exe_valid) begin
                if (forward_a !== expected_forward(exe_use_rs1, exe_rs1) ||
                    forward_b !== expected_forward(exe_use_rs2, exe_rs2))
                    $fatal(1, "Forward select mismatch at EX PC %h: A=%b B=%b", dut.exe_pc, forward_a, forward_b);
                if (dut.mem_valid && is_load(dut.mem_alu_op) &&
                    (forward_a == 2'b01 || forward_b == 2'b01))
                    $fatal(1, "Load address forwarded as a register value at EX PC %h", dut.exe_pc);
                if (forward_a == 2'b01 || forward_b == 2'b01) mem_forwards++;
                if (forward_a == 2'b10 || forward_b == 2'b10) wb_forwards++;
                if ((forward_a == 2'b01 && forward_b == 2'b10) ||
                    (forward_a == 2'b10 && forward_b == 2'b01)) dual_forwards++;
                if (exe_use_rs1 && exe_use_rs2 && exe_rs1 == 0 && exe_rs2 == 0 &&
                    dut.mem_valid && dut.mem_rf_we && dut.mem_rd == 0) zero_checks++;

                if (exe_inst[6:0] == 7'b1100011) begin
                    if (dut.redirect !== dut.exe_f)
                        $fatal(1, "Branch decision and flush differ at EX PC %h", dut.exe_pc);
                    if (exe_inst[14:12] == 3'b000 && dut.redirect)
                        beq_flushes++;
                end
                if (exe_inst[6:0] == 7'b1101111) begin
                    if (dut.redirect !== 1'b1)
                        $fatal(1, "JAL missing flush at EX PC %h", dut.exe_pc);
                    if (dut.exe_pc != OK_PC)
                        jal_flushes++;
                end
            end

            if (ok_drain > 0)
                ok_drain--;
            else if (dut.exe_valid && dut.exe_pc == OK_PC && exe_inst == 32'h0000006f)
                ok_drain = 3;

            stalled = dut.stall;
            flushed = dut.redirect;
            was_exe_valid = dut.exe_valid;
            held_if_pc = dut.if_pc;
            held_id_pc = dut.id_pc;
            held_inst = dut.id_inst;
            redirect_target = dut.npc;
            #1;
            if (stalled && (dut.if_pc !== held_if_pc || dut.id_pc !== held_id_pc ||
                            dut.id_inst !== held_inst || dut.id_valid !== 1'b1 ||
                            dut.exe_valid !== 1'b0 || dut.mem_valid !== was_exe_valid))
                $fatal(1, "Stall did not hold IF/ID and insert one EX bubble");
            if (flushed && (dut.if_pc !== redirect_target || dut.id_valid !== 1'b0 ||
                            dut.exe_valid !== 1'b0 || dut.mem_valid !== was_exe_valid))
                $fatal(1, "Flush did not redirect PC and clear IF/ID and ID/EX");

            if (ok_drain == 1) begin
                if (dut.u_rf.regs[8] !== 32'h0)
                    $fatal(1, "Expected s0=0 at ok, got %h", dut.u_rf.regs[8]);
                if (stalls != 1 || mem_forwards == 0 || wb_forwards == 0 ||
                    dual_forwards == 0 || zero_checks == 0 || beq_flushes != 1 || jal_flushes != 1)
                    $fatal(1, "Coverage: stall=%0d MEM=%0d WB=%0d dual=%0d x0=%0d BEQ=%0d JAL=%0d",
                           stalls, mem_forwards, wb_forwards, dual_forwards, zero_checks, beq_flushes, jal_flushes);
                $display("TEST PASS: cycles=%0d stall=%0d MEM=%0d WB=%0d dual=%0d x0=%0d BEQ=%0d JAL=%0d",
                         cycles, stalls, mem_forwards, wb_forwards, dual_forwards, zero_checks, beq_flushes, jal_flushes);
                $finish;
            end
        end
    end
endmodule
