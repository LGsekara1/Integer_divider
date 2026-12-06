module non_restoring_divider #(parameter int OPERAND_WIDTH = 64)(input logic clk,rst_n,start, input logic signed [OPERAND_WIDTH-1:0] dividend,divisor, output logic signed [OPERAND_WIDTH-1:0] quotient,remainder, output logic busy,done);
localparam int ITERATIONS = OPERAND_WIDTH;
localparam int COUNT_WIDTH = $clog2(ITERATIONS);
logic [OPERAND_WIDTH-1:0] q,d; logic [OPERAND_WIDTH+1:0] rem; logic [COUNT_WIDTH-1:0] count; logic sq,sr;
logic [OPERAND_WIDTH+1:0] t,n,dd; logic [OPERAND_WIDTH-1:0] qn;
assign dd={2'b0,d};
always_comb begin
 t={rem[OPERAND_WIDTH:0],q[OPERAND_WIDTH-1]};
 n=rem[OPERAND_WIDTH+1] ? t+dd : t-dd;
 qn={q[OPERAND_WIDTH-2:0],!n[OPERAND_WIDTH+1]};
end
wire [OPERAND_WIDTH+1:0] corrected = n[OPERAND_WIDTH+1] ? n+dd : n;
always_ff @(posedge clk or negedge rst_n) begin
 if(!rst_n) begin busy<=0; done<=0; quotient<=0; remainder<=0; q<=0; d<=0; rem<=0; count<=0; sq<=0; sr<=0; end
 else begin done<=0;
 if(start && !busy) begin
 if(divisor==0) begin quotient<=0; remainder<=dividend; done<=1; end
 else begin q<=dividend[OPERAND_WIDTH-1] ? -dividend : dividend; d<=divisor[OPERAND_WIDTH-1] ? -divisor : divisor; sq<=dividend[OPERAND_WIDTH-1]^divisor[OPERAND_WIDTH-1]; sr<=dividend[OPERAND_WIDTH-1]; rem<=0; count<=0; busy<=1; end
 end else if(busy) begin q<=qn; rem<=n; count<=count+1'b1;
 if(count==COUNT_WIDTH'(ITERATIONS-1)) begin busy<=0; done<=1; quotient<=sq ? -qn : qn; remainder<=sr ? -corrected[OPERAND_WIDTH-1:0] : corrected[OPERAND_WIDTH-1:0]; end
 end end end
endmodule
