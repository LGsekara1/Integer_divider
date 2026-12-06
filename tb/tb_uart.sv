`timescale 1ns/1ps
module tb_uart;
parameter ARCH=1;
parameter int OPERAND_WIDTH = 64;
parameter int MAX_OPERAND_WIDTH = 128;
typedef logic signed [MAX_OPERAND_WIDTH:0] wide_operand_t;
localparam wide_operand_t OUT_OF_RANGE = wide_operand_t'(1) << (OPERAND_WIDTH-1);
localparam CPB=16;logic CLOCK_50=0;always #10 CLOCK_50=~CLOCK_50;
logic KEY0=0,UART_RX=1;wire UART_TX;wire [7:0] data;wire valid;
uart_divider_top #(.ARCH(ARCH),.CPB(CPB), .OPERAND_WIDTH(OPERAND_WIDTH), .MAX_OPERAND_WIDTH(MAX_OPERAND_WIDTH)) dut(.*);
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
task automatic reject(input string value);begin
 expect_text("Enter dividend A: ");@(posedge CLOCK_50);transcript="";line(value);
 expect_text("Invalid input or range");
end endtask
task automatic command(input string text_value, reply, prompt = "Enter dividend A: ");begin
 expect_text(prompt);@(posedge CLOCK_50);transcript="";line(text_value);
 expect_text(reply);
end endtask
task automatic check_width(input int width);
 wide_operand_t bound;
 string minimum;
 begin
  bound = wide_operand_t'(1) << (width-1);
  minimum = $sformatf("%0d", -bound);
  command($sformatf("W %0d", width), {$sformatf("Width: %0d", width),8'h0d});
  reject($sformatf("%0d", bound));
  reject($sformatf("%0d", -bound-1));
  transaction($sformatf("%0d", bound-1),"1",$sformatf("%0d", bound-1),"0");
  transaction(minimum,"-1",minimum,"0");expect_text("Signed overflow");
 end
endtask
initial begin
 string minimum;
 minimum = $sformatf("%0d", -OUT_OF_RANGE);
 repeat(4) @(negedge CLOCK_50);KEY0=1;
 expect_text($sformatf("%0d-BIT SIGNED INTEGER DIVIDER", OPERAND_WIDTH));
 reject($sformatf("%0d", OUT_OF_RANGE));
 reject($sformatf("%0d", -OUT_OF_RANGE-1));
 transaction("-100","7","-14","-2");
 transaction(minimum,"1",minimum,"0");
 transaction(minimum,"-1",minimum,"0");expect_text("Signed overflow");
 transaction("7","0","0","7");expect_text("Division by zero");
 for (int width=8; width<=MAX_OPERAND_WIDTH; width*=2) check_width(width);
 command({"w",8'h09,"8 ",8'h09}, "Width: 8");
 command("W 1 6", "ERR");
 command("W 256", "ERR");
 if (MAX_OPERAND_WIDTH<128) command("W 128", "ERR");
 command("?", "8-BIT SIGNED INTEGER DIVIDER");
 reject("128");
 command("w16", "Width: 16");
 transaction("128","3","42","2");
 // Changing width at the divisor prompt starts a fresh transaction.
 expect_text("Enter dividend A: ");@(posedge CLOCK_50);transcript="";line("300");
 command("W 8", "Width: 8", "Enter divisor B: ");
 transaction("-127","3","-42","-1");
 command({"W 9",8'h08,"8"}, "Width: 8");
 expect_text("Enter dividend A: ");@(negedge CLOCK_50);KEY0=0;transcript="";
 repeat(4) @(negedge CLOCK_50);KEY0=1;
 expect_text($sformatf("%0d-BIT SIGNED INTEGER DIVIDER", OPERAND_WIDTH));
 $display("UART PASS ARCH=%0d reset_width=%0d max_width=%0d",ARCH,OPERAND_WIDTH,MAX_OPERAND_WIDTH);$finish;end
initial begin #20000000;$fatal(1,"UART timeout ARCH=%0d width=%0d",ARCH,OPERAND_WIDTH);end
endmodule
