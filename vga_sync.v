module vga_sync
#(
// 800x600 @ 60Hz 参数定义
parameter H_SYNC  = 11'd128,
parameter H_BACK  = 11'd88,
parameter H_DISP  = 11'd800,
parameter H_FRONT = 11'd40,
parameter H_TOTAL = 11'd1056, //128+88+800+40

parameter V_SYNC  = 11'd4,
parameter V_BACK  = 11'd23,
parameter V_DISP  = 11'd600,
parameter V_FRONT = 11'd1,
parameter V_TOTAL = 11'd628, //4+23+600+1

parameter WIDTH_H = $clog2(H_TOTAL),
parameter WIDTH_V = $clog2(V_TOTAL)
)(
	input clk,
	input rst_n,
	input vga_en,	//使能信号
	output h_sync_sig,
	output v_sync_sig,
	output [WIDTH_H-1:0]x_addr,
	output [WIDTH_V-1:0]y_addr,
	output valid_sig //有效显示区域标志
);

//行扫描计数器
reg [WIDTH_H-1:0]h_cnt;
always@(posedge clk or negedge rst_n)
begin
	if(!rst_n)
		h_cnt <= 0;
	else if(!vga_en)
		h_cnt <= 0;
	else if(h_cnt == H_TOTAL-1)
		h_cnt <= 0;
	else
		h_cnt <= h_cnt + 1'b1;
end

//列扫描计数器
reg [WIDTH_V-1:0]v_cnt;
always@(posedge clk or negedge rst_n)
begin
	if(!rst_n)
		v_cnt <= 0;
	else if(!vga_en)
		v_cnt <= 0;
	else if(h_cnt == H_TOTAL-1)
	begin
		if(v_cnt == V_TOTAL-1)
			v_cnt <= 0;
		else
			v_cnt <= v_cnt + 1'b1;
	end
end

//产生行 列同步信号(低电平有效),表示
assign h_sync_sig = (vga_en && h_cnt < H_SYNC) ? 1'b0 : 1'b1;
assign v_sync_sig = (vga_en && v_cnt < V_SYNC) ? 1'b0 : 1'b1;
                
// 输出有效显示区域标志位
assign valid_sig = (vga_en && h_cnt >= H_SYNC + H_BACK && h_cnt < H_SYNC + H_BACK + H_DISP && v_cnt >= V_SYNC + V_BACK && v_cnt < V_SYNC + V_BACK + V_DISP) ? 1'b1 : 1'b0;

//产生X,Y坐标
assign x_addr = valid_sig ? (h_cnt - (H_SYNC + H_BACK)) : 'd0;
assign y_addr = valid_sig ? (v_cnt - (V_SYNC + V_BACK)) : 'd0;

endmodule