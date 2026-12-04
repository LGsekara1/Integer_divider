`timescale 1ns/1ps
module tb_uart;
parameter ARCH=1;localparam CPB=16;logic CLOCK_50=0;always #10 CLOCK_50=~CLOCK_50;
logic KEY0=0,UART_RX=1;wire UART_TX;wire [7:0] data;wire valid;
uart_divider_top #(.ARCH(ARCH),.CPB(CPB)) dut(.*);
uart_rx #(.CPB(CPB)) monitor(.clk(CLOCK_50),.rst_n(KEY0),.rx(UART_TX),.data(data),.valid(valid));
string transcript="";
always @(negedge CLOCK_50) if(valid) begin transcript={transcript,data};$write("%c",data);end
function automatic bit contains(input string needle);integer i;begin contains=0;for(i=0;i+needle.len()<=transcript.len();i=i+1) if(transcript.substr(i,i+needle.len()-1)==needle) contains=1;end endfunction
task automatic expect_text(input string needle);begin while(!contains(needle)) @(negedge CLOCK_50);end endtask
task automatic send(input logic [7:0] b);begin @(negedge CLOCK_50);UART_RX=0;repeat(CPB) @(negedge CLOCK_50);for(integer j=0;j<8;j=j+1) begin UART_RX=b[j];repeat(CPB) @(negedge CLOCK_50);end UART_RX=1;repeat(CPB) @(negedge CLOCK_50);end endtask
task automatic line(input string s);begin for(integer i=0;i<s.len();i=i+1) send(s[i]);send(13);send(10);end endtask
task automatic transaction(input string a,b,q,r);begin
 expect_text("Enter dividend A: ");@(posedge CLOCK_50);transcript="";line(a);
 expect_text("Enter divisor B: ");@(posedge CLOCK_50);transcript="";line(b);
 expect_text({"Quotient: ",q,8'h0d});expect_text({"Remainder: ",r,8'h0d});expect_text("Clock cycles: ");expect_text("Latency (ns): ");
end endtask
initial begin repeat(4) @(negedge CLOCK_50);KEY0=1;
 expect_text("64-BIT SIGNED INTEGER DIVIDER");expect_text("Enter dividend A: ");@(posedge CLOCK_50);transcript="";line("9223372036854775808");expect_text("Invalid input or range");
 transaction("-100","7","-14","-2");
 transaction("-9223372036854775808","1","-9223372036854775808","0");
 transaction("7","0","0","7");expect_text("Division by zero");
 $display("UART PASS ARCH=%0d",ARCH);$finish;end
initial begin #20000000;$fatal(1,"UART timeout ARCH=%0d",ARCH);end
endmodule
