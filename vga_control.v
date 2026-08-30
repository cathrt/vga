module vga_control
#(
	parameter H_TOTAL,
	parameter V_TOTAL,
	parameter WIDTH_H = $clog2(H_TOTAL),
	parameter WIDTH_V = $clog2(V_TOTAL),
	
	parameter IMGAE_H = 11'd64,
    parameter IMAGE_V = 11'd64,
    parameter X_START = 11'd368,
    parameter Y_START = 11'd268
)(
	input 		clk,
	input 		rst_n,
	input 		[WIDTH_H-1:0]x_addr,
	input 		[WIDTH_V-1:0]y_addr,
	input 		valid_sig,
	output reg  [2:0]vga_rgb,//[2]red,[1]green,[0]blue
	output 		[11:0]ram_addr,
	input 		[2:0]ram_data
);

//基准色
localparam BLACK   = 3'b000;
localparam BLUE    = 3'b001;
localparam GREEN   = 3'b010;
localparam CYAN    = 3'b011;
localparam RED     = 3'b100;
localparam MAGENTA = 3'b101;
localparam YELLOW  = 3'b110;
localparam WHITE   = 3'b111;

// 判断当前扫描点是否落在这个 64x64 的矩形框内
wire valid_area;
assign  valid_area = (x_addr >= X_START) && (x_addr < X_START + IMGAE_H) && (y_addr >= Y_START) && (y_addr < Y_START + IMAGE_V);
//地址转换器
reg [5:0]ram_x_addr;
reg [5:0]ram_y_addr;
always@(*)
begin
	if(valid_area)//在区域内使能地址，让其代表的数据传进显示屏
	begin
		ram_x_addr = x_addr - X_START; 
      ram_y_addr = y_addr - Y_START;
	end
	else//不再区域内，地址强制为0，不显示任何图像
	begin
		ram_x_addr = 6'd0;
		ram_y_addr = 6'd0;
	end
end	
//将x,y地址拼接		
assign ram_addr = {ram_y_addr,ram_x_addr};	

// ROM 读取地址并选择数据输出 会延迟一拍
reg rom_delay;
always@(posedge clk or negedge rst_n) begin
    if(!rst_n)
        rom_delay <= 1'b0;
    else
        rom_delay <= valid_sig;
end

//上色模块 同步ROM发送出来的数据
always@(posedge clk or negedge rst_n) 
begin
    if(!rst_n)
        vga_rgb <= BLACK;
	else if(valid_sig) 
	begin
        // 在图像区域内，先打一拍等待ROM选好数据
        if(rom_delay) 
		begin
		    vga_rgb <= ram_data; //RAM 读出什么颜色，直接透传
        end
        // 在图像区域外，画大背景
        else 
		begin
            vga_rgb <= BLUE;      // 屏幕大背景是蓝色
        end
	end
	else begin
		vga_rgb <= BLACK;         // 消隐区强制纯黑
    end
end
endmodule