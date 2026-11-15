`timescale 1ns/1ps
module tb_jalr;
    reg clk=0, rst_n=0;
    always #5 clk=~clk;
    cpu_top dut(.clk(clk),.rst_n(rst_n));
    integer checks=0;
    reg [31:0] saved[0:31];
    task automatic check_jalr(input [31:0] base,input [11:0] offset,
                             input [4:0] rs1,rd,input [2:0] f3,
                             input bit legal,input [31:0] target);
        @(negedge clk); rst_n=0;
        repeat(2) @(negedge clk);
        if(rs1!=0) dut.u_rf.regs[rs1]=base;
        for(integer k=0;k<32;k=k+1) saved[k]=dut.u_rf.regs[k];
        dut.rom[0]={offset,rs1,f3,rd,7'b1100111};
        rst_n=1; #1;
        if(dut.rf_we !== legal || dut.jump !== legal || dut.jalr !== legal ||
           dut.dram_we !== 0) $fatal(1,"JALR control: f3=%b legal=%b rf_we=%b jump=%b jalr=%b",f3,legal,dut.rf_we,dut.jump,dut.jalr);
        @(posedge clk); #1;
        if(dut.pc !== target) $fatal(1,"JALR PC=%h expected=%h",dut.pc,target);
        for(integer k=0;k<32;k=k+1) begin
            if(legal && k==rd && rd!=0) begin
                if(dut.u_rf.regs[k] !== 32'h80000004) $fatal(1,"JALR link incorrect");
            end else if(dut.u_rf.regs[k] !== saved[k]) $fatal(1,"JALR changed x%0d",k);
        end
        checks++;
        $display("PASS JALR %0d base=%h offset=%h rs1=%0d rd=%0d",checks,base,offset,rs1,rd);
    endtask
    initial begin
        check_jalr(32'h80000008,0,1,5,0,1,32'h80000008);
        check_jalr(32'h80000009,0,1,5,0,1,32'h80000008); // clear low bit
        check_jalr(32'h80000010,12'hffc,1,5,0,1,32'h8000000c); // -4
        check_jalr(32'h80000008,0,1,1,0,1,32'h80000008); // use old rs1 before link write
        check_jalr(32'h80000008,0,1,0,0,1,32'h80000008);
        check_jalr(0,8,0,5,0,1,32'h00000008);
        check_jalr(32'h80001000,12'h800,1,5,0,1,32'h80000800); // -2048
        check_jalr(32'h80000001,12'h7ff,1,5,0,1,32'h80000800); // +2047
        // Reserved funct3 must neither jump nor write a link.
        check_jalr(32'h80000008,0,1,5,1,0,32'h80000004);
        $display("ALL JALR TESTS PASSED: %0d",checks);
        $finish;
    end
    initial begin
        #10000; $fatal(1,"JALR timeout");
    end
endmodule
