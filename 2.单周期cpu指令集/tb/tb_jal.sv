`timescale 1ns/1ps
module tb_jal;
    reg clk=0, rst_n=0;
    always #5 clk=~clk;
    cpu_top dut(.clk(clk),.rst_n(rst_n));
    integer checks=0;
    integer j;
    reg [31:0] saved[0:31];
    reg [31:0] path[0:4];
    function automatic [31:0] jal_inst(input [20:0] offset,input [4:0] rd);
        jal_inst={offset[20],offset[10:1],offset[11],offset[19:12],rd,7'b1101111};
    endfunction
    task automatic reset_cpu;
        @(negedge clk); rst_n=0;
        repeat(2) @(negedge clk);
    endtask
    task automatic check_jal(input [20:0] offset,input [4:0] rd,
                             input [31:0] target);
        reset_cpu();
        // Test-only nonzero register setup detects writes to the wrong destination.
        for(integer k=1;k<32;k=k+1) dut.u_rf.regs[k]=32'h12340000+k;
        for(integer k=0;k<32;k=k+1) saved[k]=dut.u_rf.regs[k];
        dut.rom[0]=jal_inst(offset,rd);
        rst_n=1; #1;
        if(dut.jump !== 1 || dut.rf_we !== 1 || dut.dram_we !== 0 || dut.br !== 0)
            $fatal(1,"JAL control incorrect");
        if(dut.imm !== {{11{offset[20]}},offset}) $fatal(1,"JAL immediate incorrect");
        @(posedge clk); #1;
        if(dut.pc !== target) $fatal(1,"JAL offset=%h PC=%h expected=%h",offset,dut.pc,target);
        for(integer k=0;k<32;k=k+1) begin
            if(k==rd && rd!=0) begin
                if(dut.u_rf.regs[k] !== 32'h80000004) $fatal(1,"JAL link incorrect");
            end else if(dut.u_rf.regs[k] !== saved[k]) $fatal(1,"JAL changed x%0d",k);
        end
        checks++;
        $display("PASS JAL %0d offset=%h rd=%0d target=%h",checks,offset,rd,target);
    endtask
    initial begin
        check_jal(21'h000008,1,32'h80000008);
        check_jal(21'h1ffff8,1,32'h7ffffff8); // -8
        check_jal(0,1,32'h80000000);
        check_jal(4,31,32'h80000004);
        check_jal(8,0,32'h80000008);
        check_jal(21'h12344,7,32'h80012344); // high immediate bits
        check_jal(21'h0ffffc,5,32'h800ffffc); // largest 4-byte-aligned positive offset
        check_jal(21'h100000,5,32'h7ff00000); // minimum signed offset
        // Target-only tests above do not execute outside the ROM.
        // Execute an in-ROM forward/backward path and consume both link values.
        reset_cpu();
        dut.rom[0]=jal_inst(8,1);
        dut.rom[1]=jal_inst(12,0);
        dut.rom[2]=32'h00108113; // addi x2,x1,1
        dut.rom[3]=jal_inst(21'h1ffff8,3);
        dut.rom[4]=32'h00118213; // addi x4,x3,1
        path[0]=32'h80000008; path[1]=32'h8000000c;
        path[2]=32'h80000004; path[3]=32'h80000010; path[4]=32'h80000014;
        rst_n=1;
        for(j=0;j<5;j=j+1) begin
            @(posedge clk); #1;
            if(dut.pc !== path[j]) $fatal(1,"JAL path step %0d PC=%h",j,dut.pc);
            @(negedge clk);
        end
        if(dut.u_rf.regs[1] !== 32'h80000004 || dut.u_rf.regs[2] !== 32'h80000005 ||
           dut.u_rf.regs[3] !== 32'h80000010 || dut.u_rf.regs[4] !== 32'h80000011 ||
           dut.u_rf.regs[0] !== 0) $fatal(1,"JAL path/link consumption failed");
        checks++;
        $display("ALL JAL TESTS PASSED: %0d",checks);
        $finish;
    end
    initial begin
        #10000; $fatal(1,"JAL timeout");
    end
endmodule
