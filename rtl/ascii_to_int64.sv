module ascii_to_int64 #(parameter int OPERAND_WIDTH = 64)(input logic clk,rst_n,clear,push, input logic [7:0] ch,
 output logic signed [OPERAND_WIDTH-1:0] value, output logic valid, empty);
// Store the accepted line; replay on backspace using a magnitude history.
localparam int MAX_DIGITS = (OPERAND_WIDTH * 30103 + 99999) / 100000;
localparam int DIGIT_COUNT_WIDTH = $clog2(MAX_DIGITS+1);
localparam logic [OPERAND_WIDTH-1:0] NEG_LIMIT = {1'b1, {(OPERAND_WIDTH-1){1'b0}}};
localparam logic [OPERAND_WIDTH-1:0] POS_LIMIT = NEG_LIMIT - 1'b1;
localparam logic [OPERAND_WIDTH-1:0] POS_TENS = POS_LIMIT / 10;
localparam logic [OPERAND_WIDTH-1:0] NEG_TENS = NEG_LIMIT / 10;
localparam logic [3:0] POS_ONES = 4'(POS_LIMIT % 10);
localparam logic [3:0] NEG_ONES = 4'(NEG_LIMIT % 10);
logic [OPERAND_WIDTH-1:0] mag;
logic neg, sign_seen;
logic [DIGIT_COUNT_WIDTH-1:0] digits;
logic [5:0] bad;
logic [OPERAND_WIDTH-1:0] history [0:MAX_DIGITS-1];
wire [3:0] digit=ch[3:0];
wire [OPERAND_WIDTH-1:0] limit_tens = neg ? NEG_TENS : POS_TENS;
wire [3:0] limit_ones = neg ? NEG_ONES : POS_ONES;
assign value=neg ? -mag : mag;
assign valid=(digits!=0 && bad==0);
assign empty=(digits==0 && bad==0 && !sign_seen);
always_ff @(posedge clk or negedge rst_n) begin
 if(!rst_n) begin mag<=0;neg<=0;sign_seen<=0;digits<=0;bad<=0;end
 else if(clear) begin mag<=0;neg<=0;sign_seen<=0;digits<=0;bad<=0;end
 else if(push) begin
  if(ch==8'h08 || ch==8'h7f) begin
   if(bad!=0) bad<=bad-1'b1;
   else if(digits!=0) begin mag<=history[digits-1];digits<=digits-1'b1;end
   else begin neg<=0;sign_seen<=0;end
  end else if(bad!=0) begin if(bad!=63) bad<=bad+1'b1;end
  else if((ch==8'h2d || ch==8'h2b) && digits==0 && !sign_seen) begin neg<=ch==8'h2d;sign_seen<=1;end
  else if(ch>=8'h30 && ch<=8'h39 && digits<DIGIT_COUNT_WIDTH'(MAX_DIGITS) &&
          (mag<limit_tens || (mag==limit_tens && digit<=limit_ones))) begin
   history[digits]<=mag;mag<=(mag<<3)+(mag<<1)+digit;digits<=digits+1'b1;
  end else bad<=1;
 end
end
endmodule
