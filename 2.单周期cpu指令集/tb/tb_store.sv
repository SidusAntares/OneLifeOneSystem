`timescale 1ns/1ps
module tb_store;
    reg clk=0,rst_n=0;
    always #5 clk=~clk;
    cpu_top dut(.clk(clk),.rst_n(rst_n));
    integer checks=0,failures=0;
    reg [31:0] saved[0:31];
    task automatic store_case(input [2:0] f3,input [31:0] base,
                              input [11:0] offset,input [31:0] want,input bit legal);
        reg bad;
        reg [31:0] address;
        @(negedge clk); rst_n=0;
        repeat(2) @(negedge clk);
        dut.u_rf.regs[1]=base;
        dut.u_rf.regs[2]=32'hdeadbeef;
        for(integer k=0;k<32;k=k+1) saved[k]=dut.u_rf.regs[k];
        dut.u_dram.ram[0]=32'h12345678;
        dut.u_dram.ram[1]=32'h87654321;
        dut.rom[0]={offset[11:5],5'd2,5'd1,f3,offset[4:0],7'b0100011};
        rst_n=1; #1;
        address=dut.c;
        bad=(dut.rf_we !== 0 || dut.dram_we !== legal);
        @(posedge clk); #1;
        if(dut.u_dram.ram[0] !== want || dut.u_dram.ram[1] !== 32'h87654321) bad=1;
        for(integer k=0;k<32;k=k+1) if(dut.u_rf.regs[k] !== saved[k]) bad=1;
        if(dut.pc !== 32'h80000004) bad=1;
        checks++;
        if(bad) begin
            failures++;
            $display("FAIL store %0d f3=%b offset=%h address=%h ram0=%h expected=%h",checks,f3,offset,address,dut.u_dram.ram[0],want);
        end else $display("PASS store %0d",checks);
    endtask
    initial begin
        store_case(0,32'h80000000,0,32'h123456ef,1);
        store_case(0,32'h80000000,1,32'h1234ef78,1);
        store_case(0,32'h80000000,2,32'h12ef5678,1);
        store_case(0,32'h80000000,3,32'hef345678,1);
        store_case(1,32'h80000000,0,32'h1234beef,1);
        store_case(1,32'h80000000,2,32'hbeef5678,1);
        store_case(2,32'h80000000,0,32'hdeadbeef,1);
        store_case(2,32'h80000004,12'hffc,32'hdeadbeef,1);
        store_case(3,32'h80000000,0,32'h12345678,0);
        if(failures) $fatal(1,"STORE TESTS FAILED: %0d/%0d",failures,checks);
        $display("ALL STORE TESTS PASSED: %0d",checks); $finish;
    end
    initial begin
        #10000; $fatal(1,"Store timeout");
    end
endmodule
