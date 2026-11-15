`timescale 1ns/1ps
module tb_branch;
    reg clk = 0;
    reg rst_n = 0;
    always #5 clk = ~clk;
    cpu_top dut (.clk(clk), .rst_n(rst_n));
    integer checks = 0;
    integer j;
    reg [31:0] saved [0:31];
    reg [31:0] loop_pc [0:7];

    function automatic [31:0] branch_inst(input [2:0] f3, input [12:0] offset);
        branch_inst = {offset[12],offset[10:5],5'd2,5'd1,f3,
                       offset[4:1],offset[11],7'b1100011};
    endfunction
    task automatic reset_cpu;
        @(negedge clk);
        rst_n = 0;
        repeat (2) @(negedge clk);
    endtask
    task automatic check_branch(input [2:0] f3, input [31:0] lhs,rhs,
                                input [12:0] offset, input bit taken,
                                input [31:0] next_pc, input bit legal);
        reset_cpu();
        // Test-only register setup; PC is established by real reset.
        dut.u_rf.regs[1] = lhs;
        dut.u_rf.regs[2] = rhs;
        for (integer k=0;k<32;k=k+1) saved[k]=dut.u_rf.regs[k];
        dut.rom[0] = branch_inst(f3,offset);
        rst_n = 1;
        #1;
        if (dut.rf_we !== 0 || dut.dram_we !== 0)
            $fatal(1,"Branch enabled a write");
        if (dut.br !== legal || dut.taken !== taken)
            $fatal(1,"Branch control f3=%b lhs=%h rhs=%h",f3,lhs,rhs);
        if (legal && dut.imm !== {{19{offset[12]}},offset})
            $fatal(1,"Branch immediate offset=%h actual=%h",offset,dut.imm);
        @(posedge clk);
        #1;
        if (dut.pc !== next_pc)
            $fatal(1,"Branch f3=%b offset=%h PC=%h expected=%h",f3,offset,dut.pc,next_pc);
        for (integer k=0;k<32;k=k+1)
            if (dut.u_rf.regs[k] !== saved[k]) $fatal(1,"Branch changed x%0d",k);
        checks++;
        $display("PASS branch %0d f3=%b taken=%b PC=%h",checks,f3,taken,dut.pc);
    endtask
    initial begin
        // Literal next-PC expectations, independent of the DUT's NPC calculation.
        check_branch(0,1,1,8,1,32'h80000008,1); // BEQ true
        check_branch(0,1,2,8,0,32'h80000004,1);
        check_branch(1,1,2,8,1,32'h80000008,1); // BNE true
        check_branch(1,1,1,8,0,32'h80000004,1);
        check_branch(4,32'hffffffff,1,8,1,32'h80000008,1); // BLT signed
        check_branch(4,1,32'hffffffff,8,0,32'h80000004,1);
        check_branch(5,1,1,8,1,32'h80000008,1); // BGE equality
        check_branch(5,32'h80000000,1,8,0,32'h80000004,1);
        check_branch(6,1,32'hffffffff,8,1,32'h80000008,1); // BLTU unsigned
        check_branch(6,32'hffffffff,1,8,0,32'h80000004,1);
        check_branch(7,1,1,8,1,32'h80000008,1); // BGEU equality
        check_branch(7,1,32'hffffffff,8,0,32'h80000004,1);
        check_branch(0,1,1,13'h1ff8,1,32'h7ffffff8,1); // -8
        check_branch(0,1,1,13'h1000,1,32'h7ffff000,1); // -4096
        check_branch(0,1,1,13'h0ffc,1,32'h80000ffc,1); // +4092, aligned
        check_branch(0,1,1,0,1,32'h80000000,1); // branch to self
        // These target-only cases do not execute outside the mapped ROM.
        check_branch(2,1,1,8,0,32'h80000004,0); // reserved funct3
        check_branch(3,1,1,8,0,32'h80000004,0);

        // Natural backwards loop: initialize via ADDI, count down, then fall through.
        reset_cpu();
        dut.rom[0]=32'h00300093; // addi x1,x0,3
        dut.rom[1]=32'hfff08093; // addi x1,x1,-1
        dut.rom[2]=32'hfe009ee3; // bne x1,x0,-4
        dut.rom[3]=32'h00700113; // addi x2,x0,7
        loop_pc[0]=32'h80000004; loop_pc[1]=32'h80000008;
        loop_pc[2]=32'h80000004; loop_pc[3]=32'h80000008;
        loop_pc[4]=32'h80000004; loop_pc[5]=32'h80000008;
        loop_pc[6]=32'h8000000c; loop_pc[7]=32'h80000010;
        rst_n=1;
        for(j=0;j<8;j=j+1) begin
            @(posedge clk); #1;
            if(dut.pc !== loop_pc[j]) $fatal(1,"Loop step %0d PC=%h",j,dut.pc);
            @(negedge clk);
        end
        if(dut.u_rf.regs[1] !== 0 || dut.u_rf.regs[2] !== 7)
            $fatal(1,"Loop register results incorrect");
        checks++;
        $display("ALL BRANCH TESTS PASSED: %0d",checks);
        $finish;
    end
    initial begin
        #10000;
        $fatal(1,"Branch timeout");
    end
endmodule
