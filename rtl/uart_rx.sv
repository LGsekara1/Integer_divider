module uart_rx #(parameter CPB=434)(input logic clk,rst_n,rx,output logic [7:0] data,output logic valid);
logic s1,s2; logic [$clog2(CPB)-1:0] count; logic [3:0] bitno; logic active; logic [7:0] shift;
always_ff @(posedge clk or negedge rst_n) begin
 if(!rst_n) begin s1<=1;s2<=1;count<=0;bitno<=0;active<=0;shift<=0;data<=0;valid<=0;end
 else begin s1<=rx;s2<=s1;valid<=0;
 if(!active) begin if(!s2) begin active<=1;count<=CPB/2-1;bitno<=0;end end
 else if(count!=0) count<=count-1;
 else begin count<=CPB-1;
 if(bitno==0) begin if(s2) active<=0;else bitno<=1;end
 else if(bitno<=8) begin shift<={s2,shift[7:1]};bitno<=bitno+1'b1;end
 else begin active<=0;if(s2) begin data<=shift;valid<=1;end end
 end end end
endmodule
