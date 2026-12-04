module int64_to_ascii(input logic clk,rst_n,start, input logic [63:0] magnitude,
 output logic done, output logic [79:0] bcd);
logic [63:0] bits; logic [6:0] count; logic active; logic [79:0] adjusted;
always_comb begin
 adjusted=bcd;
 for(integer i=0;i<20;i=i+1) if(bcd[i*4+:4]>=5) adjusted[i*4+:4]=bcd[i*4+:4]+4'd3;
end
always_ff @(posedge clk or negedge rst_n) begin
 if(!rst_n) begin bits<=0;count<=0;active<=0;done<=0;bcd<=0;end
 else begin done<=0;
 if(start && !active) begin bits<=magnitude;bcd<=0;count<=0;active<=1;end
 else if(active) begin bcd<={adjusted[78:0],bits[63]};bits<=bits<<1;count<=count+1'b1;
 if(count==63) begin active<=0;done<=1;end end
 end
end
endmodule
