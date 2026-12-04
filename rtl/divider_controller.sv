module divider_controller #(parameter ARCH=1)(input logic clk,rst_n,input logic [7:0] rx_data,input logic rx_valid,output logic rx_pop,output logic [7:0] tx_data,output logic tx_start,input logic tx_busy,output logic start,output logic signed [63:0] dividend,divisor,input logic signed [63:0] quotient,remainder,input logic done);
typedef enum logic [4:0] {BOOT,ARCHNUM,ARCHSEP,ARCHNAME,INTRO,PROMPT,INPUT_LINE,ECHO,INVALID,LAUNCH,WAIT_CORE,STATUS,Q_LABEL,R_LABEL,C_LABEL,T_LABEL,Q_NUM,R_NUM,C_NUM,T_NUM,NUM_START,NUM_WAIT,NUM_SEND,FINISH,MSG_SEND,TX_ACCEPT,TX_WAIT} st_t;
st_t state,after_msg,after_tx,after_num;
logic [4:0] msg; logic [6:0] idx; wire [7:0] rom_ch;wire rom_last;
logic operand,skip_lf;logic [31:0] cycles;logic [63:0] number;logic negative,printed;logic [4:0] digit_idx;
logic parser_clear,parser_push,fmt_start;wire signed [63:0] parsed;wire parsed_valid,fmt_done;wire [79:0] bcd;
logic [7:0] echo_byte;
message_rom rom(msg,idx,rom_ch,rom_last);
ascii_to_int64 parser(clk,rst_n,parser_clear,parser_push,rx_data,parsed,parsed_valid);
int64_to_ascii formatter(clk,rst_n,fmt_start,number,fmt_done,bcd);
assign rx_pop=(state==INPUT_LINE && rx_valid);
assign parser_push=(state==INPUT_LINE && rx_valid && rx_data!=13 && rx_data!=10);
assign parser_clear=(state==PROMPT);
assign fmt_start=(state==NUM_START);
// TX handshake waits for busy assertion and deassertion before next byte.
task automatic message(input logic [4:0] m,input st_t next_state);
 begin msg<=m;idx<=0;after_msg<=next_state;state<=MSG_SEND;end
endtask
task automatic emit(input logic [7:0] c,input st_t next_state);
 begin tx_data<=c;tx_start<=1;after_tx<=next_state;state<=TX_ACCEPT;end
endtask
task automatic format_number(input logic [63:0] n,input logic signbit,input st_t next_state);
 begin number<=signbit?-n:n;negative<=signbit;after_num<=next_state;state<=NUM_START;end
endtask
always_ff @(posedge clk or negedge rst_n) begin
 if(!rst_n) begin state<=BOOT;after_msg<=BOOT;after_tx<=BOOT;after_num<=BOOT;msg<=0;idx<=0;operand<=0;skip_lf<=0;cycles<=0;number<=0;negative<=0;printed<=0;digit_idx<=0;echo_byte<=0;tx_data<=0;tx_start<=0;start<=0;dividend<=0;divisor<=0;end
 else begin tx_start<=0;start<=0;
 // Suppress LF in a CRLF pair even while a prompt is being transmitted.
 if(rx_pop && rx_data==10 && skip_lf) skip_lf<=0;
 case(state)
 BOOT: message(0,ARCHNUM);
 ARCHNUM: emit(8'h30+ARCH,ARCHSEP);
 ARCHSEP: message(1,ARCHNAME);
 ARCHNAME: message(14+ARCH-1,INTRO);
 INTRO: message(2,PROMPT);
 PROMPT: if(operand) message(4,INPUT_LINE);else message(3,INPUT_LINE);
 INPUT_LINE: if(rx_valid) begin
  if(rx_data==10 && skip_lf) begin end
  else if(rx_data==13 || rx_data==10) begin
   skip_lf<=rx_data==13;
   if(!parsed_valid) message(5,PROMPT);
   else if(!operand) begin dividend<=parsed;operand<=1;message(13,PROMPT);end
   else begin divisor<=parsed;message(13,LAUNCH);end
  end else begin
   skip_lf<=0;
   if(rx_data==8 || rx_data==127) message(20,INPUT_LINE);
   else begin echo_byte<=rx_data;state<=ECHO;end
  end
 end
 ECHO: emit(echo_byte,INPUT_LINE);
 LAUNCH: begin start<=1;cycles<=0;state<=WAIT_CORE;end
 WAIT_CORE: if(done) state<=STATUS;else cycles<=cycles+1'b1;
 STATUS: if(divisor==0) message(10,Q_LABEL);else if(dividend==64'h8000000000000000 && divisor==64'hffffffffffffffff) message(11,Q_LABEL);else state<=Q_LABEL;
 Q_LABEL: message(6,Q_NUM);
 R_LABEL: message(7,R_NUM);
 C_LABEL: message(8,C_NUM);
 T_LABEL: message(9,T_NUM);
 Q_NUM: format_number(quotient,quotient[63],R_LABEL);
 R_NUM: format_number(remainder,remainder[63],C_LABEL);
 C_NUM: format_number({32'b0,cycles},1'b0,T_LABEL);
 T_NUM: format_number(({32'b0,cycles}<<4)+({32'b0,cycles}<<2),1'b0,FINISH);
 NUM_START: begin digit_idx<=19;printed<=0;state<=NUM_WAIT;end
 NUM_WAIT: if(fmt_done) begin if(negative) emit(8'h2d,NUM_SEND);else state<=NUM_SEND;end
 NUM_SEND: begin
  if(bcd[digit_idx*4+:4]!=0 || printed || digit_idx==0) begin
   printed<=1;emit(8'h30+bcd[digit_idx*4+:4],digit_idx==0?after_num:NUM_SEND);
  end
  if(digit_idx!=0) digit_idx<=digit_idx-1'b1;
 end
 FINISH: begin operand<=0;message(12,PROMPT);end
 MSG_SEND: begin emit(rom_ch,rom_last?after_msg:MSG_SEND);if(!rom_last) idx<=idx+1'b1;end
 TX_ACCEPT: if(tx_busy) state<=TX_WAIT;
 TX_WAIT: if(!tx_busy) state<=after_tx;
 default: state<=BOOT;
 endcase
 end
end
endmodule
