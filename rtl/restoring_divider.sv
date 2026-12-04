module restoring_divider(input logic clk,rst_n,start, input logic signed [63:0] dividend,divisor, output logic signed [63:0] quotient,remainder, output logic busy,done);
logic [63:0] q,d; logic [65:0] rem; logic [6:0] count; logic sq,sr;
logic [65:0] t,n,dd; logic [63:0] qn; logic [1:0] digit;
assign dd={2'b0,d};
always_comb begin
 t={rem[64:0],q[63]};
 if(t>=dd) begin n=t-dd; qn={q[62:0],1'b1}; end else begin n=t; qn={q[62:0],1'b0}; end
end
wire [65:0] corrected = n;
always_ff @(posedge clk or negedge rst_n) begin
 if(!rst_n) begin busy<=0; done<=0; quotient<=0; remainder<=0; q<=0; d<=0; rem<=0; count<=0; sq<=0; sr<=0; end
 else begin done<=0;
 if(start && !busy) begin
 if(divisor==0) begin quotient<=0; remainder<=dividend; done<=1; end
 else begin q<=dividend[63] ? -dividend : dividend; d<=divisor[63] ? -divisor : divisor; sq<=dividend[63]^divisor[63]; sr<=dividend[63]; rem<=0; count<=0; busy<=1; end
 end else if(busy) begin q<=qn; rem<=n; count<=count+1'b1;
 if(count==63) begin busy<=0; done<=1; quotient<=sq ? -qn : qn; remainder<=sr ? -corrected[63:0] : corrected[63:0]; end
 end end end
endmodule
