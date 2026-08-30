module vga_wrapper
(
	input clk,
	input rst_n,
	//VGA物理引脚
	output h_sync_sig,
	output v_sync_sig,
	output [2:0]vga_rgb,	//[2]red,[1]green,[0]blue
	//RAM写端口
	input [11:0]w_addr,	//写入的电平状态的地址
	input [2:0]w_data,	//[2]red,[1]green,[0]blue
	input w_en,			//写使能
	input w_clk			//上一个模块的时钟
);
//采用800x600@60HZ的显示标准

//行参数
localparam H_SYNC  = 11'd128;
localparam H_BACK  = 11'd88;
localparam H_DISP  = 11'd800;
localparam H_FRONT = 11'd40;
localparam H_TOTAL = 11'd1056; //128+88+800+40
//列参数
localparam V_SYNC  = 11'd4;
localparam V_BACK  = 11'd23;
localparam V_DISP  = 11'd600;
localparam V_FRONT = 11'd1;
localparam V_TOTAL = 11'd628; //4+23+600+1
//X,Y 坐标位宽
localparam WIDTH_H = $clog2(H_TOTAL);
localparam WIDTH_V = $clog2(V_TOTAL);

// 图像的物理属性与在 800x600 屏幕上的居中显示坐标
// 居中计算：X = (800-64)/2 = 368; Y = (600-64)/2 = 268
localparam IMGAE_H = 11'd64;	//图像宽度/行
localparam IMAGE_V = 11'd64;	//图像高度/列
localparam X_START = 11'd368;	//图像开始的x坐标
localparam Y_START = 11'd268;	//开始的y坐标

//1056*628*60=40MHZ（估算）
wire vga_clk;
PLL U1
(
	.inclk0(clk),  
	.c0(vga_clk)
);

/*
同步模块
职责：纯粹的计数逻辑。
	负责产生显示屏的HSYNC线、VSYNC线，并向外输出当前正在扫描的坐标(x, y)以及一个有效显示标志位。
*/
wire [WIDTH_H-1:0]x_addr;
wire [WIDTH_V-1:0]y_addr;
wire valid_sig;
vga_sync
#(
	.H_SYNC  (H_SYNC),
    .H_BACK  (H_BACK),
    .H_DISP  (H_DISP),
    .H_FRONT (H_FRONT),
    .H_TOTAL (H_TOTAL),
    
    .V_SYNC  (V_SYNC),
    .V_BACK  (V_BACK),
    .V_DISP  (V_DISP),
    .V_FRONT (V_FRONT),
    .V_TOTAL (V_TOTAL)
) U2 (
	.clk(vga_clk),
	.rst_n(rst_n),
	.vga_en(1'b1),	//该程序中，我们一直开启VGA
    .x_addr(x_addr),
    .y_addr(y_addr),
    .valid_sig(valid_sig),
	.h_sync_sig(h_sync_sig),
	.v_sync_sig(v_sync_sig)
);

/*
信息处理模块
职责：地址转换器 + 颜色转换器
	  把vga_sync传来的(x,y)坐标,转换为ROM图像的地址ram_addr
	  并将从RAM中读出的数据ram_data转化为RGB信号输出
*/
vga_control
#(
	.IMGAE_H(IMGAE_H),
	.IMAGE_V(IMAGE_V),
	.H_TOTAL (H_TOTAL),
    .V_TOTAL (V_TOTAL)
) U3 (
	.clk(vga_clk),
	.rst_n(rst_n),
	.x_addr(x_addr),
	.y_addr(y_addr),
	.valid_sig(valid_sig),
	.ram_addr(ram_addr),
	.ram_data(ram_data),
	.vga_rgb(vga_rgb)
);

//64*64=4096，即地址要表示0~4095所有的像素，需要12位
wire [11:0]ram_addr;
//每一个像素的状态，1为亮，0为灭
wire [2:0]ram_data;
RAM U4
(
	//写端口 (归你的外部逻辑控制)
    .wrclock(w_clk), 
    .wren(w_en), 
    .wraddress(w_addr), 
    .data(w_data),    
    //读端口 (归 VGA 底层无情地扫描)
    .rdclock(vga_clk), 
    .rdaddress(ram_addr ), 
    .q(ram_data )
);

endmodule