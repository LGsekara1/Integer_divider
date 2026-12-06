module int64_to_ascii #(
 parameter int WIDTH = 64,
 parameter int DIGITS = (WIDTH * 30103 + 99999) / 100000
)(input logic clk,rst_n,start, input logic [WIDTH-1:0] magnitude,
 output logic done, output logic [4*DIGITS-1:0] bcd);
localparam int COUNT_WIDTH = $clog2(WIDTH);
logic [WIDTH-1:0] bits; logic [COUNT_WIDTH-1:0] count; logic active; logic [4*DIGITS-1:0] adjusted;
always_comb begin
 adjusted=bcd;
 for(integer i=0;i<DIGITS;i=i+1) if(bcd[i*4+:4]>=5) adjusted[i*4+:4]=bcd[i*4+:4]+4'd3;
end
always_ff @(posedge clk or negedge rst_n) begin
 if(!rst_n) begin bits<=0;count<=0;active<=0;done<=0;bcd<=0;end
 else begin done<=0;
 if(start && !active) begin bits<=magnitude;bcd<=0;count<=0;active<=1;end
 else if(active) begin bcd<={adjusted[4*DIGITS-2:0],bits[WIDTH-1]};bits<=bits<<1;count<=count+1'b1;
 if(count==COUNT_WIDTH'(WIDTH-1)) begin active<=0;done<=1;end end
 end
end
endmodule
