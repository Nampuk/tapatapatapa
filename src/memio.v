
module memio (
	input clk,
	input rst_n,

	// External SPI interface
	input  spi_miso,
    output spi_select,
    output spi_clk_out,
    output spi_mosi,

	///
	input  [15:0] addr_in,
	input  [7:0]  data_in,
	input         is_write,
	input         start,
	output [7:0]  data_out,
	output        busy
);

spi_ram_controller #(.DATA_WIDTH_BYTES(1), .ADDR_BITS(16)) spi_controller (
	.clk(clk),
	.rstn(rst_n),
	//
	.spi_miso(spi_miso),
	.spi_select(spi_select),
	.spi_clk_out(spi_clk_out),
	.spi_mosi(spi_mosi),
	//
	.addr_in(addr_in),
	.data_in(data_in),
	.start_read(~is_write & start),
	.start_write(is_write & start),
	.data_out(data_out),
	.busy(busy)
);

endmodule
