`timescale 1ns/1ps
module tb_core;
parameter ARCH=1; logic clk=0; always #10 clk=~clk;
logic rst_n=0,start=0;logic signed [63:0] dividend,divisor,quotient,remainder;logic busy,done;
divider_select #(.ARCH(ARCH)) dut(.*);
integer mincy=2147483647,maxcy=0,tests=0; longint total=0;
task automatic check(input logic signed [63:0] a,b);
logic signed [63:0] eq,er; integer n;
begin
 eq=b==0?0:a/b;er=b==0?a:a%b;
 @(negedge clk);dividend=a;divisor=b;start=1;
 @(negedge clk);start=0;n=0;
 while(!done && n<20000) begin @(negedge clk);n=n+1;end
 if(!done || quotient!==eq || remainder!==er) $fatal(1,"ARCH %0d A=%0d B=%0d Q=%0d expected=%0d R=%0d expected=%0d",ARCH,a,b,quotient,eq,remainder,er);
 $display("ARCH=%0d A=%0d B=%0d Q=%0d R=%0d cycles=%0d",ARCH,a,b,quotient,remainder,n);
 if(b!=0) begin if(n<mincy) mincy=n;if(n>maxcy) maxcy=n;total=total+n;tests=tests+1;end
end endtask
initial begin repeat(3) @(negedge clk);rst_n=1;
 check(100,7);check(-100,7);check(100,-7);check(-100,-7);check(0,7);check(7,0);check(64'sh8000000000000000,-1);check(64'sh8000000000000000,1);check(64'sh7fffffffffffffff,3);check(64'sh8000000000000000,64'sh8000000000000000);
 for(integer i=0;i<100;i=i+1) begin check({$random,$random},{$random,$random});check({$random,$random},$signed($random)%256);end
 $display("PASS ARCH=%0d min=%0d max=%0d mean=%f",ARCH,mincy,maxcy,real'(total)/tests);$finish;end
endmodule
