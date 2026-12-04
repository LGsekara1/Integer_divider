module ascii_to_int64(input logic clk,rst_n,clear,push, input logic [7:0] ch,
 output logic signed [63:0] value, output logic valid);
// Store the accepted line; replay on backspace using a magnitude history.
logic [63:0] mag; logic neg, sign_seen; logic [4:0] digits;
logic [5:0] bad;
logic [63:0] history [0:18];
wire [3:0] digit=ch-8'h30;
assign value=neg ? -mag : mag;
assign valid=(digits!=0 && bad==0);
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
  else if(ch>=8'h30 && ch<=8'h39 && digits<19 && (mag<64'd922337203685477580 || (mag==64'd922337203685477580 && digit<=(neg?8:7)))) begin
   history[digits]<=mag;mag<=(mag<<3)+(mag<<1)+digit;digits<=digits+1'b1;
  end else bad<=1;
 end
end
endmodule
