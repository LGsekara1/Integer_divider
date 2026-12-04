module serial_divider(input logic clk,rst_n,start, input logic signed [63:0] dividend,divisor, output logic signed [63:0] quotient,remainder, output logic busy,done);
logic [63:0] q,d; logic [64:0] rem,trial,sub,ds; logic borrow,sq,sr; logic [6:0] bitno,roundno; logic [1:0] state;
wire diff=trial[0]^ds[0]^borrow;
wire bout=(~trial[0] & (ds[0]|borrow)) | (ds[0]&borrow);
wire [64:0] shifted={rem[63:0],q[63]};
wire [64:0] result={diff,sub[64:1]};
wire [63:0] qnext={q[62:0],!bout};
wire [64:0] rnext=bout ? shifted : result;
always_ff @(posedge clk or negedge rst_n) begin
 if(!rst_n) begin busy<=0;done<=0;quotient<=0;remainder<=0;q<=0;d<=0;rem<=0;trial<=0;sub<=0;ds<=0;borrow<=0;sq<=0;sr<=0;bitno<=0;roundno<=0;state<=0;end
 else begin done<=0;
 case(state)
 0: if(start) begin if(divisor==0) begin quotient<=0;remainder<=dividend;done<=1;end else begin q<=dividend[63]?-dividend:dividend;d<=divisor[63]?-divisor:divisor;sq<=dividend[63]^divisor[63];sr<=dividend[63];rem<=0;roundno<=0;busy<=1;state<=1;end end
 1: begin trial<=shifted;ds<={1'b0,d};sub<=0;borrow<=0;bitno<=0;state<=2;end
 2: begin trial<=trial>>1;ds<=ds>>1;sub<=result;borrow<=bout;bitno<=bitno+1'b1;
 if(bitno==64) begin q<=qnext;rem<=rnext;roundno<=roundno+1'b1;state<=1;
 if(roundno==63) begin quotient<=sq?-qnext:qnext;remainder<=sr?-rnext[63:0]:rnext[63:0];busy<=0;done<=1;state<=0;end end end
 default: state<=0;
 endcase end end
endmodule
