module uart_divider_top #(parameter ARCH=1,CPB=434)(input logic CLOCK_50,KEY0,UART_RX,output logic UART_TX);
wire clk=CLOCK_50; wire rst_n=KEY0;
wire [7:0] rx_data,tx_data,raw_data; wire raw_valid,rx_pop;wire rx_valid,tx_start,tx_busy,start,busy,done;wire signed [63:0] dividend,divisor,quotient,remainder;
uart_rx #(.CPB(CPB)) rx(.clk(clk),.rst_n(rst_n),.rx(UART_RX),.data(raw_data),.valid(raw_valid));
uart_tx #(.CPB(CPB)) tx(.clk(clk),.rst_n(rst_n),.start(tx_start),.data(tx_data),.tx(UART_TX),.busy(tx_busy));
rx_fifo buffer(.clk(clk),.rst_n(rst_n),.push(raw_valid),.din(raw_data),.pop(rx_pop),.dout(rx_data),.valid(rx_valid));
divider_controller #(.ARCH(ARCH)) ctrl(.*);divider_select #(.ARCH(ARCH)) dut(.*);
endmodule
