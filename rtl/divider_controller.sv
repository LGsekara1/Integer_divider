module divider_controller #(
 parameter ARCH=1,
 parameter int OPERAND_WIDTH = 64,
 parameter int MAX_OPERAND_WIDTH = 128
) (
 input logic clk,rst_n,
 input logic [7:0] rx_data,
 input logic rx_valid,
 output logic rx_pop,
 output logic [7:0] tx_data,
 output logic tx_start,
 input logic tx_busy,
 output logic start,
 output logic signed [MAX_OPERAND_WIDTH-1:0] dividend,divisor,
 input logic signed [MAX_OPERAND_WIDTH-1:0] quotient,remainder,
 input logic done
);
// A 32-bit cycle count times 20 ns fits in 37 bits.
localparam int FORMAT_WIDTH = MAX_OPERAND_WIDTH > 37 ? MAX_OPERAND_WIDTH : 37;
localparam int FORMAT_DIGITS = (FORMAT_WIDTH * 30103 + 99999) / 100000;
localparam int DIGIT_INDEX_WIDTH = $clog2(FORMAT_DIGITS);
localparam logic signed [MAX_OPERAND_WIDTH-1:0] NEG_ONE = '1;
generate
 if ((OPERAND_WIDTH != 8 && OPERAND_WIDTH != 16 && OPERAND_WIDTH != 32 &&
      OPERAND_WIDTH != 64 && OPERAND_WIDTH != 128) ||
     OPERAND_WIDTH > MAX_OPERAND_WIDTH) begin : g_bad_reset_width
  ERROR_OPERAND_WIDTH_must_be_supported_by_MAX_OPERAND_WIDTH invalid_width();
 end
endgenerate

typedef enum logic [4:0] {BOOT,ARCHNUM,ARCHSEP,ARCHNAME,INTRO,PROMPT,INPUT_LINE,ECHO,INVALID,LAUNCH,WAIT_CORE,STATUS,Q_LABEL,R_LABEL,C_LABEL,T_LABEL,Q_NUM,R_NUM,C_NUM,T_NUM,NUM_START,NUM_WAIT,NUM_SEND,FINISH,MSG_SEND,TX_ACCEPT,TX_WAIT} st_t;
st_t state,after_msg,after_tx,after_num;
logic [4:0] msg; logic [6:0] idx; wire [7:0] rom_ch;wire rom_last;
logic operand,skip_lf;logic [31:0] cycles;logic [FORMAT_WIDTH-1:0] magnitude;logic negative,printed;logic [DIGIT_INDEX_WIDTH-1:0] digit_idx;
logic parser_clear,parser_push,fmt_start;
wire signed [MAX_OPERAND_WIDTH-1:0] parsed;
wire parsed_valid,parser_empty,fmt_done;
wire [4*FORMAT_DIGITS-1:0] bcd;
logic [7:0] echo_byte;

typedef enum logic [1:0] {OPERAND_LINE, WIDTH_LINE, STATUS_LINE} line_kind_t;
line_kind_t line_kind;
logic [7:0] active_width, requested_width;
logic [11:0] width_bcd;
logic [1:0] width_digit_count;
logic [5:0] leading_spaces, trailing_spaces, command_bad;
wire line_end = rx_data==13 || rx_data==10;
wire erase = rx_data==8 || rx_data==127;
wire space = rx_data==" " || rx_data==9;
wire command_position = line_kind==OPERAND_LINE && parser_empty;
wire width_prefix = command_position && (rx_data=="W" || rx_data=="w");
wire status_prefix = command_position && rx_data=="?";
wire signed [MAX_OPERAND_WIDTH-1:0] min_operand = NEG_ONE << (active_width-8'd1);
wire signed [MAX_OPERAND_WIDTH-1:0] max_operand = ~min_operand;
wire signed_overflow = dividend==min_operand && divisor==NEG_ONE;
wire signed [MAX_OPERAND_WIDTH-1:0] display_quotient = signed_overflow ? min_operand : quotient;

always_comb begin
 case (width_bcd)
  12'h008: requested_width = 8;
  12'h016: requested_width = 16;
  12'h032: requested_width = 32;
  12'h064: requested_width = 64;
  12'h128: requested_width = 128;
  default: requested_width = 0;
 endcase
end

message_rom rom(msg,idx,active_width,rom_ch,rom_last);
ascii_to_int64 #(.OPERAND_WIDTH(MAX_OPERAND_WIDTH)) parser(clk,rst_n,parser_clear,parser_push,rx_data,parsed,parsed_valid,parser_empty);
int64_to_ascii #(.WIDTH(FORMAT_WIDTH), .DIGITS(FORMAT_DIGITS)) formatter(clk,rst_n,fmt_start,magnitude,fmt_done,bcd);
assign rx_pop=(state==INPUT_LINE && rx_valid);
assign parser_push=rx_pop && !line_end && line_kind==OPERAND_LINE && !width_prefix && !status_prefix;
assign parser_clear=(state==PROMPT);
assign fmt_start=(state==NUM_START);

// Track only the command argument. The decimal parser owns operand editing.
always_ff @(posedge clk or negedge rst_n) begin
 if (!rst_n) begin
  line_kind<=OPERAND_LINE;
  width_bcd<=0;
  width_digit_count<=0;
  leading_spaces<=0;
  trailing_spaces<=0;
  command_bad<=0;
 end else if (parser_clear) begin
  line_kind<=OPERAND_LINE;
  width_bcd<=0;
  width_digit_count<=0;
  leading_spaces<=0;
  trailing_spaces<=0;
  command_bad<=0;
 end else if (rx_pop && !line_end) begin
  if (width_prefix) line_kind<=WIDTH_LINE;
  else if (status_prefix) line_kind<=STATUS_LINE;
  else if (line_kind!=OPERAND_LINE) begin
   if (erase) begin
    if (command_bad!=0) command_bad<=command_bad-1'b1;
    else if (trailing_spaces!=0) trailing_spaces<=trailing_spaces-1'b1;
    else if (width_digit_count!=0) begin
     width_bcd<=width_bcd>>4;
     width_digit_count<=width_digit_count-1'b1;
    end else if (leading_spaces!=0) leading_spaces<=leading_spaces-1'b1;
    else line_kind<=OPERAND_LINE;
   end else if (command_bad!=0 || line_kind==STATUS_LINE) begin
    if (command_bad!=63) command_bad<=command_bad+1'b1;
   end else if (space) begin
    if (width_digit_count==0) begin
     if (leading_spaces!=63) leading_spaces<=leading_spaces+1'b1;
    end else if (trailing_spaces!=63) trailing_spaces<=trailing_spaces+1'b1;
   end else if (rx_data>="0" && rx_data<="9" && trailing_spaces==0 && width_digit_count<3) begin
    width_bcd<={width_bcd[7:0],rx_data[3:0]};
    width_digit_count<=width_digit_count+1'b1;
   end else command_bad<=1;
  end
 end
end

// TX handshake waits for busy assertion and deassertion before next byte.
task automatic message(input logic [4:0] m,input st_t next_state);
 begin msg<=m;idx<=0;after_msg<=next_state;state<=MSG_SEND;end
endtask
task automatic emit(input logic [7:0] c,input st_t next_state);
 begin tx_data<=c;tx_start<=1;after_tx<=next_state;state<=TX_ACCEPT;end
endtask
task automatic format_number(input logic signed [FORMAT_WIDTH-1:0] n,input logic signbit,input st_t next_state);
 begin magnitude<=signbit?-n:n;negative<=signbit;after_num<=next_state;state<=NUM_START;end
endtask
always_ff @(posedge clk or negedge rst_n) begin
 if(!rst_n) begin state<=BOOT;after_msg<=BOOT;after_tx<=BOOT;after_num<=BOOT;msg<=0;idx<=0;operand<=0;skip_lf<=0;cycles<=0;magnitude<=0;negative<=0;printed<=0;digit_idx<=0;echo_byte<=0;tx_data<=0;tx_start<=0;start<=0;dividend<=0;divisor<=0;active_width<=8'(OPERAND_WIDTH);end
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
  else if(line_end) begin
   skip_lf<=rx_data==13;
   if(line_kind==WIDTH_LINE) begin
    if(command_bad==0 && requested_width!=0 && requested_width<=8'(MAX_OPERAND_WIDTH)) begin
     active_width<=requested_width;
     operand<=0;
     message(21,PROMPT);
    end else message(22,PROMPT);
   end else if(line_kind==STATUS_LINE) begin
    if(command_bad==0) state<=BOOT;
    else message(22,PROMPT);
   end else if(!parsed_valid || parsed<min_operand || parsed>max_operand) message(5,PROMPT);
   else if(!operand) begin dividend<=parsed;operand<=1;message(13,PROMPT);end
   else begin divisor<=parsed;message(13,LAUNCH);end
  end else begin
   skip_lf<=0;
   if(erase) message(20,INPUT_LINE);
   else begin echo_byte<=rx_data;state<=ECHO;end
  end
 end
 ECHO: emit(echo_byte,INPUT_LINE);
 LAUNCH: begin start<=1;cycles<=0;state<=WAIT_CORE;end
 WAIT_CORE: if(done) state<=STATUS;else cycles<=cycles+1'b1;
 STATUS: if(divisor==0) message(10,Q_LABEL);else if(signed_overflow) message(11,Q_LABEL);else state<=Q_LABEL;
 Q_LABEL: message(6,Q_NUM);
 R_LABEL: message(7,R_NUM);
 C_LABEL: message(8,C_NUM);
 T_LABEL: message(9,T_NUM);
 Q_NUM: format_number(display_quotient,display_quotient[MAX_OPERAND_WIDTH-1],R_LABEL);
 R_NUM: format_number(remainder,remainder[MAX_OPERAND_WIDTH-1],C_LABEL);
 C_NUM: format_number(FORMAT_WIDTH'(cycles),1'b0,T_LABEL);
 T_NUM: format_number((FORMAT_WIDTH'(cycles)<<4)+(FORMAT_WIDTH'(cycles)<<2),1'b0,FINISH);
 NUM_START: begin digit_idx<=DIGIT_INDEX_WIDTH'(FORMAT_DIGITS-1);printed<=0;state<=NUM_WAIT;end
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
