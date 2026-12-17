module top #(
    parameter DIVISOR = 50_000_000,
    parameter FILE_NAME = "mem_init.mif",
    parameter ADDR_WIDTH = 6,
    parameter DATA_WIDTH = 16
) (
    input clk,
    input rst_n,
    input [2:0] btn,
    input [8:0] sw,
    output [9:0] led,
    output [27:0] hex
);

    wire slow_clk;
    wire we;
    wire [ADDR_WIDTH-1:0] addr, pc, sp;
    wire [DATA_WIDTH-1:0] data, mem_out, cpu_out;
    wire [3:0] pc_ones, pc_tens, sp_ones, sp_tens;

    clk_div #(.DIVISOR(DIVISOR)) clk_div_inst (
        .clk(clk), .rst_n(rst_n), .out(slow_clk)
    );

    memory #(
        .FILE_NAME(FILE_NAME),
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    ) memory_inst (
        .clk(slow_clk), .we(we), .addr(addr), .data(data), .out(mem_out)
    );

    cpu #(
        .ADDR_WIDTH(ADDR_WIDTH),
        .DATA_WIDTH(DATA_WIDTH)
    ) cpu_inst (
        .clk(slow_clk), .rst_n(rst_n),
        .mem(mem_out),
        .in({{(DATA_WIDTH-4){1'b0}}, sw[3:0]}),
        .we(we), .addr(addr), .data(data),
        .out(cpu_out), .pc(pc), .sp(sp)
    );

    assign led = {5'b00000, cpu_out[4:0]};

    bcd bcd_pc (.in(pc), .ones(pc_ones), .tens(pc_tens));
    bcd bcd_sp (.in(sp), .ones(sp_ones), .tens(sp_tens));

    ssd ssd_pc_ones (.in(pc_ones), .out(hex[6:0]));
    ssd ssd_pc_tens (.in(pc_tens), .out(hex[13:7]));
    ssd ssd_sp_ones (.in(sp_ones), .out(hex[20:14]));
    ssd ssd_sp_tens (.in(sp_tens), .out(hex[27:21]));

endmodule