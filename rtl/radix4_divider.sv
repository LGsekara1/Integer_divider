module radix4_divider #(parameter int OPERAND_WIDTH = 64)(input logic clk,rst_n,start, input logic signed [OPERAND_WIDTH-1:0] dividend,divisor, output logic signed [OPERAND_WIDTH-1:0] quotient,remainder, output logic busy,done);
localparam int ITERATIONS = OPERAND_WIDTH/2;
localparam int COUNT_WIDTH = $clog2(ITERATIONS);
logic [OPERAND_WIDTH-1:0] q,d; logic [OPERAND_WIDTH+1:0] rem; logic [COUNT_WIDTH-1:0] count; logic sq,sr,finish;
logic [OPERAND_WIDTH+1:0] t,n,dd,d3; logic [OPERAND_WIDTH-1:0] qn; logic [1:0] digit;
wire [OPERAND_WIDTH-1:0] dmag=divisor[OPERAND_WIDTH-1] ? -divisor : divisor;
wire [OPERAND_WIDTH+1:0] dmag_extended={2'b0,dmag};
assign dd={2'b0,d};
always_comb begin
 t={rem[OPERAND_WIDTH-1:0],q[OPERAND_WIDTH-1 -: 2]};
 if(t>=d3) begin digit=3; n=t-d3; end
 else if(t>=(dd<<1)) begin digit=2; n=t-(dd<<1); end
 else if(t>=dd) begin digit=1; n=t-dd; end
 else begin digit=0; n=t; end
 qn={q[OPERAND_WIDTH-3:0],digit};
end

wire [OPERAND_WIDTH+1:0] corrected = n;

always_ff @(posedge clk or negedge rst_n) begin
 if(!rst_n) begin busy<=0; done<=0; quotient<=0; remainder<=0; q<=0; d<=0; d3<=0; rem<=0; count<=0; sq<=0; sr<=0; finish<=0; end
 else begin done<=0;
 if(finish) begin
  finish<=0; busy<=0; done<=1;
  quotient<=sq ? -q : q;
  remainder<=sr ? -rem[OPERAND_WIDTH-1:0] : rem[OPERAND_WIDTH-1:0];
 end else if(start && !busy) begin
 if(divisor==0) begin quotient<=0; remainder<=dividend; done<=1; end
 else begin
  q<=dividend[OPERAND_WIDTH-1] ? -dividend : dividend;
  d<=dmag;
  d3<=dmag_extended+(dmag_extended<<1);
  sq<=dividend[OPERAND_WIDTH-1]^divisor[OPERAND_WIDTH-1]; sr<=dividend[OPERAND_WIDTH-1];
  rem<=0; count<=0; busy<=1;
 end
 end else if(busy) begin q<=qn; rem<=n; count<=count+1'b1;
 if(count==COUNT_WIDTH'(ITERATIONS-1)) begin
  // Register the final partial remainder before negating a 128-bit result.
  if (OPERAND_WIDTH > 64) finish<=1;
  else begin
   busy<=0; done<=1; quotient<=sq ? -qn : qn;
   remainder<=sr ? -corrected[OPERAND_WIDTH-1:0] : corrected[OPERAND_WIDTH-1:0];
  end
 end
 end end end
endmodule
