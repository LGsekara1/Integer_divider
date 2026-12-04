module rx_fifo(input logic clk,rst_n,push,input logic [7:0] din,input logic pop,output logic [7:0] dout,output logic valid);
logic [7:0] mem[0:63];logic [5:0] rd,wr;logic [6:0] used;
wire take=pop && valid;wire put=push && (used<64 || take);
assign valid=used!=0;assign dout=mem[rd];
always_ff @(posedge clk or negedge rst_n) begin
 if(!rst_n) begin rd<=0;wr<=0;used<=0;end
 else begin
 if(put) begin mem[wr]<=din;wr<=wr+1'b1;end
 if(take) rd<=rd+1'b1;
 case({put,take}) 2'b10:used<=used+1'b1;2'b01:used<=used-1'b1;default:;endcase
 end
end
endmodule
