
/*
 * Copyright (c) 2024 Your Name
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_nampukk_top (
    input  wire [7:0] ui_in,    // Dedicated inputs
    output wire [7:0] uo_out,   // Dedicated outputs
    input  wire [7:0] uio_in,   // IOs: Input path
    output wire [7:0] uio_out,  // IOs: Output path
    output wire [7:0] uio_oe,   // IOs: Enable path (active high: 0=input, 1=output)
    input  wire       ena,      // always 1 when the design is powered, so you can ignore it
    input  wire       clk,      // clock
    input  wire       rst_n     // reset_n - low to reset
);

// All output pins must be assigned. If not used, assign to 0.

assign uo_out = 0;

assign uio_out[7:4] = 0;
assign uio_oe[7:4]  = 0;


wire ignore_uio = uio_in[7:3] > 0 | uio_in[1:0] > 0;
assign uio_oe[0] = 1; assign uio_out[0] = spi_select;
assign uio_oe[1] = 1; assign uio_out[1] = spi_mosi;
assign uio_oe[2] = 0; assign spi_miso   = uio_in[2]; assign uio_out[3] = spi_clk_out;
assign uio_oe[3] = 1; assign uio_out[2] = 0;

wire spi_miso;		//  input
wire spi_select;	// output
wire spi_clk_out;	// output
wire spi_mosi;		// output


wire [15:0] mem_addr;
wire [7:0] mem_data_in;
wire mem_is_write;
wire mem_start;
wire [7:0] mem_data_out;
wire mem_busy;

memio memory (
	.clk(clk),
	.rst_n(rst_n),
	//
	.spi_miso(spi_miso),
	.spi_select(spi_select),
	.spi_clk_out(spi_clk_out),
	.spi_mosi(spi_mosi),
	//
	.addr_in(mem_addr),
	.data_in(mem_data_in),
	.start(mem_start),
	.is_write(mem_is_write),
	.data_out(mem_data_out),
	.busy(mem_busy)
);

processor proc (
    .clk(clk),      // clock
    .rst_n(rst_n),  // reset_n - low to reset
	// memory interface
	.mem_addr(mem_addr),         //
	.mem_data_in(mem_data_in),   //
	.mem_is_write(mem_is_write), //
	.mem_start(mem_start),       //
	.mem_data_out(mem_data_out), //
	.mem_busy(mem_busy),         //
	// debug interface

	.deb_flags(cpu_flags),
	.deb_current_instruction(cpu_inst),
	.deb_state(cpu_state),
	.deb_flag_mask(cpu_flag_mask),
	.deb_any_flag_matches(cpu_any_flag_matches),
	//
	.deb_r0(cpu_r0),
	.deb_r1(cpu_r1),
	.deb_r2(cpu_r2),
	.deb_r3(cpu_r3),
	//
	.deb_re(cpu_re),
	.deb_b1(cpu_b1),
	.deb_b2(cpu_b2),
	.deb_pc(cpu_pc),
	//
	.deb_s1(cpu_s1),
	.deb_s2(cpu_s2),
	.deb_m(cpu_m),
	.deb_m_lo(cpu_m_lo),
	.deb_m_hi(cpu_m_hi),
	.deb_w_lo(cpu_w_lo),
	.deb_w_hi(cpu_w_hi),
	//
	.deb_alpha_lo(cpu_alpha_lo),
	.deb_alpha_hi(cpu_alpha_hi),
	.deb_beta_lo(cpu_beta_lo),
	.deb_beta_hi(cpu_beta_hi),
	.deb_alu_inc(cpu_alu_inc),
	.deb_alu_ctl(cpu_alu_ctl),
	// ALU outputdeb_s
	.deb_alu_res_lo(cpu_alu_res_lo),
	.deb_alu_res_hi(cpu_alu_res_hi),
	.deb_alu_flags(cpu_alu_flags),
	.deb_inst_done(cpu_next_inst),
	.deb_p(cpu_p),
	.deb_rn(cpu_rnext),
	.deb_mn(cpu_mnext),
	.deb_fn(cpu_fnext)
);

wire [3:0]  cpu_flags;
wire [15:0] cpu_inst;
wire [2:0]  cpu_state;
wire        cpu_any_flag_matches;
wire [3:0]  cpu_flag_mask;
wire [7:0]  cpu_r0;
wire [7:0]  cpu_r1;
wire [7:0]  cpu_r2;
wire [7:0]  cpu_r3;
wire [15:0] cpu_re;
wire [15:0] cpu_b1;
wire [15:0] cpu_b2;
wire [15:0] cpu_pc;

wire [7:0]  cpu_s1;
wire [7:0]  cpu_s2;
wire [15:0] cpu_m;
wire [7:0]  cpu_m_lo;
wire [7:0]  cpu_m_hi;
wire [7:0]  cpu_w_lo;
wire [7:0]  cpu_w_hi;
//
wire [7:0] cpu_alpha_lo;
wire [7:0] cpu_alpha_hi;
wire [7:0] cpu_beta_lo;
wire [7:0] cpu_beta_hi;
wire       cpu_alu_inc;
wire [2:0] cpu_alu_ctl;
// ALU
wire [7:0] cpu_alu_res_lo;
wire [7:0] cpu_alu_res_hi;
wire [3:0] cpu_alu_flags;
wire [15:0] cpu_p;
wire       cpu_next_inst;
wire [7:0]  cpu_rnext;
wire [15:0] cpu_mnext;
wire [3:0]  cpu_fnext;

// List all unused inputs to prevent warnings
wire _unused = &{
	cpu_flags,
	cpu_inst,
	cpu_state,
	cpu_any_flag_matches,
	cpu_flag_mask,
	cpu_r0,
	cpu_r1,
	cpu_r2,
	cpu_r3,
	cpu_re,
	cpu_b1,
	cpu_b2,
	cpu_pc,
	cpu_s1,
	cpu_s2,
	cpu_m,
	cpu_m_lo,
	cpu_m_hi,
	cpu_w_lo,
	cpu_w_hi,
	cpu_alpha_lo,
	cpu_alpha_hi,
	cpu_beta_lo,
	cpu_beta_hi,
	cpu_alu_inc,
	cpu_alu_ctl,
	cpu_alu_res_lo,
	cpu_alu_res_hi,
	cpu_alu_flags,
	cpu_p,
	cpu_next_inst,
	cpu_rnext,
	cpu_mnext,
	cpu_fnext,
	//
	ignore_uio,
	ena
};

endmodule
