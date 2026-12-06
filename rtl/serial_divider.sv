module serial_divider #(parameter int OPERAND_WIDTH = 64)(input logic clk,rst_n,start, input logic signed [OPERAND_WIDTH-1:0] dividend,divisor, output logic signed [OPERAND_WIDTH-1:0] quotient,remainder, output logic busy,done);
localparam int COUNT_WIDTH = $clog2(OPERAND_WIDTH+1);
logic [OPERAND_WIDTH-1:0] q,d; logic [OPERAND_WIDTH:0] rem,trial,sub,ds; logic borrow,sq,sr; logic [COUNT_WIDTH-1:0] bitno,roundno; logic [1:0] state;
wire diff=trial[0]^ds[0]^borrow;
wire bout=(~trial[0] & (ds[0]|borrow)) | (ds[0]&borrow);
wire [OPERAND_WIDTH:0] shifted={rem[OPERAND_WIDTH-1:0],q[OPERAND_WIDTH-1]};
wire [OPERAND_WIDTH:0] result={diff,sub[OPERAND_WIDTH:1]};
wire [OPERAND_WIDTH-1:0] qnext={q[OPERAND_WIDTH-2:0],!bout};
wire [OPERAND_WIDTH:0] rnext=bout ? shifted : result;
always_ff @(posedge clk or negedge rst_n) begin
 if(!rst_n) begin busy<=0;done<=0;quotient<=0;remainder<=0;q<=0;d<=0;rem<=0;trial<=0;sub<=0;ds<=0;borrow<=0;sq<=0;sr<=0;bitno<=0;roundno<=0;state<=0;end
 else begin done<=0;
 case(state)
 0: if(start) begin if(divisor==0) begin quotient<=0;remainder<=dividend;done<=1;end else begin q<=dividend[OPERAND_WIDTH-1]?-dividend:dividend;d<=divisor[OPERAND_WIDTH-1]?-divisor:divisor;sq<=dividend[OPERAND_WIDTH-1]^divisor[OPERAND_WIDTH-1];sr<=dividend[OPERAND_WIDTH-1];rem<=0;roundno<=0;busy<=1;state<=1;end end
 1: begin trial<=shifted;ds<={1'b0,d};sub<=0;borrow<=0;bitno<=0;state<=2;end
 2: begin trial<=trial>>1;ds<=ds>>1;sub<=result;borrow<=bout;bitno<=bitno+1'b1;
 if(bitno==COUNT_WIDTH'(OPERAND_WIDTH)) begin q<=qnext;rem<=rnext;roundno<=roundno+1'b1;state<=1;
 if(roundno==COUNT_WIDTH'(OPERAND_WIDTH-1)) begin quotient<=sq?-qnext:qnext;remainder<=sr?-rnext[OPERAND_WIDTH-1:0]:rnext[OPERAND_WIDTH-1:0];busy<=0;done<=1;state<=0;end end end
 default: state<=0;
 endcase end end
endmodule
