module divider_select #(parameter ARCH=1, parameter int OPERAND_WIDTH = 64)(input logic clk,rst_n,start,input logic signed [OPERAND_WIDTH-1:0] dividend,divisor,output logic signed [OPERAND_WIDTH-1:0] quotient,remainder,output logic busy,done);
generate
if (OPERAND_WIDTH != 8 && OPERAND_WIDTH != 16 && OPERAND_WIDTH != 32 &&
    OPERAND_WIDTH != 64 && OPERAND_WIDTH != 128) begin : g_bad_width
    ERROR_OPERAND_WIDTH_must_be_8_16_32_64_or_128 invalid_width();
end
if(ARCH==1) begin : a1 radix4_divider #(.OPERAND_WIDTH(OPERAND_WIDTH)) core(.*); end
if(ARCH==2) begin : a2 newton_raphson_divider #(.OPERAND_WIDTH(OPERAND_WIDTH)) core(.*); end
if(ARCH==3) begin : a3 reciprocal_lut_divider #(.OPERAND_WIDTH(OPERAND_WIDTH)) core(.*); end
if(ARCH==4) begin : a4 restoring_divider #(.OPERAND_WIDTH(OPERAND_WIDTH)) core(.*); end
if(ARCH==5) begin : a5 non_restoring_divider #(.OPERAND_WIDTH(OPERAND_WIDTH)) core(.*); end
if(ARCH==6) begin : a6 serial_divider #(.OPERAND_WIDTH(OPERAND_WIDTH)) core(.*); end
endgenerate endmodule
