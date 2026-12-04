module divider_select #(parameter ARCH=1)(input logic clk,rst_n,start,input logic signed [63:0] dividend,divisor,output logic signed [63:0] quotient,remainder,output logic busy,done);
generate
if(ARCH==1) begin : a1 radix4_divider core(.*); end
if(ARCH==2) begin : a2 newton_raphson_divider core(.*); end
if(ARCH==3) begin : a3 reciprocal_lut_divider core(.*); end
if(ARCH==4) begin : a4 restoring_divider core(.*); end
if(ARCH==5) begin : a5 non_restoring_divider core(.*); end
if(ARCH==6) begin : a6 serial_divider core(.*); end
endgenerate endmodule
