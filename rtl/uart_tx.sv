module uart_tx #(parameter CPB=434)(input logic clk,rst_n,start,input logic [7:0] data,output logic tx,busy);
logic [9:0] shift; logic [$clog2(CPB)-1:0] count; logic [3:0] bitno;
assign tx=busy?shift[0]:1'b1;
always_ff @(posedge clk or negedge rst_n) begin
 if(!rst_n) begin shift<=10'h3ff;count<=0;bitno<=0;busy<=0;end
 else if(!busy) begin if(start) begin shift<={1'b1,data,1'b0};count<=CPB-1;bitno<=0;busy<=1;end end
 else if(count!=0) count<=count-1;
 else begin count<=CPB-1;shift<={1'b1,shift[9:1]};bitno<=bitno+1'b1;if(bitno==9) busy<=0;end
end
endmodule
