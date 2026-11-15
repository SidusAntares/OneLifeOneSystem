`timescale 1ns/1ps
module tb_teacher;
    reg clk=0, rst_n=0;
    always #5 clk=~clk;
    cpu_top #(.INST_HEX("inst.hex"), .DATA_HEX("data.hex")) dut(.clk(clk),.rst_n(rst_n));
    integer cycles=0, max_cycles=200000;
    integer trace;
    initial begin
        if ($value$plusargs("MAX_CYCLES=%d",max_cycles)) begin end
        trace=$fopen("execution.log","w");
        if (!trace) $fatal(1,"Cannot open execution log");
        repeat(5) @(negedge clk);
        rst_n=1;
    end
    // Inspect pre-edge state: PC and instruction describe what commits at this edge.
    always @(posedge clk) begin
        if(rst_n) begin
            cycles=cycles+1;
            $fdisplay(trace,"cycle=%0d pc=%h inst=%h rf_we=%b rd=%0d wd=%h addr=%h mem_we=%b",
                      cycles,dut.pc,dut.inst,dut.rf_we,dut.rd,dut.wd,dut.c,dut.dram_we);
            if(cycles>max_cycles) $fatal(1,"TIMEOUT pc=%h",dut.pc);
            if((^dut.pc)===1'bx || (^dut.inst)===1'bx)
                $fatal(1,"Unknown PC/instruction pc=%h inst=%h",dut.pc,dut.inst);
            if(dut.pc<32'h80000000 || dut.pc>=32'h80010000 || dut.pc[1:0]!=0)
                $fatal(1,"Invalid fetch address %h",dut.pc);
            if(dut.inst==32'h00100073) begin
                $fclose(trace);
                if(dut.u_rf.regs[10]!==32'h00c0ffee)
                    $fatal(1,"TEACHER TEST FAILED: a0=%h gp(test-id)=%h pc=%h cycles=%0d",
                           dut.u_rf.regs[10],dut.u_rf.regs[3],dut.pc,cycles);
                $display("TEACHER TEST PASSED: a0=%h cycles=%0d",dut.u_rf.regs[10],cycles);
                $finish;
            end
            if(dut.opcode==7'b0000011 || dut.opcode==7'b0100011) begin
                if((^dut.c)===1'bx || dut.c<32'h80000000 || dut.c>=32'h80010000)
                    $fatal(1,"Invalid data address %h at PC=%h",dut.c,dut.pc);
                if((dut.funct3==2 && dut.c[1:0]!=0) ||
                   ((dut.funct3==1 || dut.funct3==5) && dut.c[0]!=0))
                    $fatal(1,"Misaligned data address %h at PC=%h",dut.c,dut.pc);
            end
        end
    end
endmodule
