module uart_divider_top #(
    parameter ARCH=1, CPB=434,
    parameter int OPERAND_WIDTH = 64,
    parameter int MAX_OPERAND_WIDTH = 128
) (input logic CLOCK_50,KEY0,UART_RX,output logic UART_TX);
wire clk=CLOCK_50; wire rst_n=KEY0;
wire [7:0] rx_data,tx_data,raw_data; wire raw_valid,rx_pop;wire rx_valid,tx_start,tx_busy,start,busy,done;
wire signed [MAX_OPERAND_WIDTH-1:0] dividend,divisor,quotient,remainder;
uart_rx #(.CPB(CPB)) rx(.clk(clk),.rst_n(rst_n),.rx(UART_RX),.data(raw_data),.valid(raw_valid));
uart_tx #(.CPB(CPB)) tx(.clk(clk),.rst_n(rst_n),.start(tx_start),.data(tx_data),.tx(UART_TX),.busy(tx_busy));
rx_fifo buffer(.clk(clk),.rst_n(rst_n),.push(raw_valid),.din(raw_data),.pop(rx_pop),.dout(rx_data),.valid(rx_valid));
divider_controller #(.ARCH(ARCH), .OPERAND_WIDTH(OPERAND_WIDTH), .MAX_OPERAND_WIDTH(MAX_OPERAND_WIDTH)) ctrl(.*);
divider_select #(.ARCH(ARCH), .OPERAND_WIDTH(MAX_OPERAND_WIDTH)) dut(.*);
endmodule
