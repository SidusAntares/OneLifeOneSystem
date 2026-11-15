`timescale 1ns/1ps
module tb_load;
    reg clk=0,rst_n=0;
    always #5 clk=~clk;
    cpu_top dut(.clk(clk),.rst_n(rst_n));
    integer checks=0, failures=0;
    task automatic load_case(input [2:0] f3,input [31:0] base,
                             input [11:0] offset,input [4:0] rd,
                             input [31:0] want);
        reg [31:0] sampled_addr, sampled_imm;
        @(negedge clk); rst_n=0;
        repeat(2) @(negedge clk);
        // Controlled memory fixture in little-endian byte order.
        dut.u_dram.ram[0]=32'h80ff7f01;
        dut.u_dram.ram[1]=32'hf2348001;
        dut.u_rf.regs[1]=base;
        dut.rom[0]={offset,5'd1,f3,rd,7'b0000011};
        rst_n=1; #1;
        if(dut.rf_we !== 1 || dut.dram_we !== 0)
            $fatal(1,"Load write controls incorrect");
        sampled_addr=dut.c;
        sampled_imm=dut.imm;
        @(posedge clk); #1;
        checks++;
        if(dut.u_rf.regs[rd] !== want) begin
            failures++;
            $display("FAIL load %0d f3=%b base=%h offset=%h result=%h expected=%h c=%h imm=%h",
                     checks,f3,base,offset,dut.u_rf.regs[rd],want,sampled_addr,sampled_imm);
        end else $display("PASS load %0d",checks);
        if(dut.pc !== 32'h80000004 || dut.u_rf.regs[0] !== 0 ||
           dut.u_dram.ram[0] !== 32'h80ff7f01 || dut.u_dram.ram[1] !== 32'hf2348001)
            $fatal(1,"Load modified PC/x0/memory incorrectly");
    endtask
    initial begin
        load_case(2,32'h80000000,0,20,32'h80ff7f01); // LW
        load_case(0,32'h80000000,0,20,32'h00000001); // LB offsets 0..3
        load_case(0,32'h80000000,1,20,32'h0000007f);
        load_case(0,32'h80000000,2,20,32'hffffffff);
        load_case(0,32'h80000000,3,20,32'hffffff80);
        load_case(4,32'h80000000,2,20,32'h000000ff); // LBU
        load_case(4,32'h80000000,3,20,32'h00000080);
        load_case(1,32'h80000000,0,20,32'h00007f01); // LH
        load_case(1,32'h80000000,2,20,32'hffff80ff);
        load_case(5,32'h80000000,2,20,32'h000080ff); // LHU
        load_case(1,32'h80000004,12'hffe,20,32'hffff80ff); // negative offset -2
        load_case(5,32'h80000004,12'hffe,20,32'h000080ff);
        load_case(2,32'h80000000,4,20,32'hf2348001); // next word
        load_case(0,32'h80000004,12'hfff,20,32'hffffff80);
        load_case(2,32'h80000000,0,0,32'h00000000); // ignore x0 write
        if(failures!=0) $fatal(1,"LOAD TESTS FAILED: %0d/%0d",failures,checks);
        $display("ALL LOAD TESTS PASSED: %0d",checks);
        $finish;
    end
    initial begin
        #10000; $fatal(1,"Load timeout");
    end
endmodule
