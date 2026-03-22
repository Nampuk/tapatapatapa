module single_instructions_tb();

function [15:0] ialu(input [1:0] dst, input [1:0] src1, input [1:0] src2, input [2:0] ctl, input inc);
	// ialu = { 2'b00, dst, 2'b00, src1, 2'b00, src2, ctl, inc };
	ialu[15:14] = 0;
	ialu[13:12] = dst;
	ialu[11:10] = 3;
	ialu[9:8] = src1;
	ialu[7:6] = 0;
	ialu[5:4] = src2;
	ialu[3:1] = ctl;
	ialu[0] = inc;
endfunction

function [15:0] ireg(input [1:0] dst, input m, input [1:0] src1, input [7:0] word);
	ireg[15] = 0;
	ireg[14] = 1;
	ireg[13:12] = dst;
	ireg[11] = 0;
	ireg[10] = m;
	ireg[9:8] = src1;
	ireg[7:0] = word;
endfunction

function [15:0] imem(input [1:0] dst, input w, input [1:0] src1, input [7:0] word);
	imem[15] = 0;
	imem[14] = 1;
	imem[13:12] = dst;
	imem[11] = 1;
	imem[10] = w;
	imem[9:8] = src1;
	imem[7:0] = word;
endfunction

function [15:0] ijmp(input [1:0] dst, input [3:0] mask, input [7:0] word);
	ijmp[15] = 1;
	ijmp[14] = 1;
	ijmp[13:12] = dst;
	ijmp[11:8] = mask;
	ijmp[7:0] = word;
endfunction

// ialu(dst, src1, src2, ctl, inc);
// ireg(dst, m, src1, word);
// imem(dst, w, src1, word);
// ijmp(dst, mask, word);
// AND OR ADD SUB XOR NOT SHL SHR
// LT EQ GT CF

localparam
	AND = 3'b000,
	 OR = 3'b001,
	ADD = 3'b010,
	SUB = 3'b011,
	XOR = 3'b100,
	NOT = 3'b101,
	SHL = 3'b110,
	SHR = 3'b111;
localparam
	LT = 2'd0,
	EQ = 2'd1,
	GT = 2'd2,
	CF = 2'd3;
localparam
	STATE_IDLE     = 3'd0,
	STATE_FETCH_LO = 3'd1,
	STATE_WAIT_LO  = 3'd2,
	STATE_FETCH_HI = 3'd3,
	STATE_WAIT_HI  = 3'd4,
	STATE_EXEC     = 3'd5,
	STATE_WAIT_MEM = 3'd6,
	STATE_WRAPUP   = 3'd7;
//
localparam
	R0 = 2'd0,  // r0
	R1 = 2'd1,  // r1
	R2 = 2'd2,  // r2
	R3 = 2'd3,  // r3
	Re  = 2'd0, // r0
	B1 = 2'd1, // b1
	B2 = 2'd2, // b2
	PC = 2'd3, // b3
	W = 1'b1,   // write
	R = 1'b0,   // read
	GR = 1'b0,  // general purpose register
	MR = 1'b1;  // memory register

reg clk;
reg rst_n;

// ============================================================
// MEMORY MOCK
// ============================================================
reg [7:0] memory [16'hffff:0];
reg [15:0] mem_addr_in;
reg [7:0]  mem_data_in;
reg        mem_write;
reg [2:0]  mem_state;
wire [15:0] addr_in;
wire [7:0]  data_in;
wire        is_write;
wire        start;
reg [7:0]  data_out;
reg        busy;
always @(posedge clk) begin
	if (mem_state == 0) begin
		if (start) begin
			mem_addr_in <= addr_in;
			mem_write <= is_write;
			mem_data_in <= data_in;
			mem_state <= mem_state+1;
			busy <= 1;
		end
	end else if (mem_state != 3'b111) begin
		mem_state <= mem_state+1;
	end else begin
		mem_state <= 0;
		busy <= 0;
		if (mem_write) begin
			memory[mem_addr_in] <= mem_data_in;
			$display("writing mem[%h] := %h", mem_addr_in, mem_data_in);
			// memory[mem_addr_in[15:1]][(8 * mem_addr_in[0]) +: 8] <= mem_data_in;
		end else begin
			data_out <= memory[mem_addr_in];
			$display("reading mem[%h] = %h", mem_addr_in, memory[mem_addr_in]);
			// data_out <= memory[mem_addr_in[15:1]][(8 * mem_addr_in[0]) +: 8];
		end
	end
end

// always @(mem_state) begin
// 	$display("mem state: %d", mem_state);
// end

// ============================================================
// PROCESSOR
// ============================================================
wire [3:0]  cpu_flags;
wire [15:0] cpu_inst;
wire [2:0]  cpu_state;
wire [3:0]  cpu_flag_mask;
wire        cpu_any_flag_matches;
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
wire [15:0] cpu_w; assign cpu_w[7:0] = cpu_w_lo; assign cpu_w[15:8] = cpu_w_hi;
wire [15:0] cpu_alpha; assign cpu_alpha[7:0] = cpu_alpha_lo; assign cpu_alpha[15:8] = cpu_alpha_hi;
wire [15:0] cpu_beta; assign cpu_beta[7:0] = cpu_beta_lo; assign cpu_beta[15:8] = cpu_beta_hi;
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
wire [15:0] cpu_alu_res; assign cpu_alu_res[7:0] = cpu_alu_res_lo; assign cpu_alu_res[15:8] = cpu_alu_res_hi;
wire [3:0] cpu_alu_flags;
wire [15:0] cpu_p;
wire       cpu_next_inst;
wire [7:0]  cpu_rnext;
wire [15:0] cpu_mnext;
wire [3:0]  cpu_fnext;

processor proc (
    .clk(clk),      // clock
    .rst_n(rst_n),  // reset_n - low to reset
	// memory interface
	.mem_addr(addr_in),      //
	.mem_data_in(data_in),   //
	.mem_is_write(is_write), //
	.mem_start(start),       //
	.mem_data_out(data_out), //
	.mem_busy(busy),         //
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

// ============================================================
// TESTBENCH
// ============================================================
initial begin
	clk = 0;
	forever begin
		#1 clk = ~clk;
	end
end

initial begin
	#20_000;
	$finish();
end

// logic [15:0]
wire [15:0] pc_inst = {memory[cpu_pc+1], memory[cpu_pc]};
always @(cpu_state) begin
	$display("[%h]@%d I=%h state=%d reg=[%h %h %h %h] m=[%h %h %h %h] | s1=%h s2=%h m=%h w=%h | a=%h b=%h [%b] +%d | p=%h (%b) adr=%h wd=%h wr=%b ws=%b(%b) rd=%h | r'=%h m'=%h f'=%b",
		pc_inst, cpu_pc, cpu_inst, cpu_state, cpu_r0, cpu_r1, cpu_r2, cpu_r3, cpu_re, cpu_b1, cpu_b2, cpu_pc,
		cpu_s1, cpu_s2, cpu_m, cpu_w,
		cpu_alpha, cpu_beta, cpu_alu_ctl, cpu_alu_inc,
		cpu_p, cpu_alu_flags, addr_in, data_in, is_write, start, busy, data_out,
		cpu_rnext, cpu_mnext, cpu_fnext
	);
	if (cpu_state == 5 && (pc_inst != cpu_inst)) begin
		$display("ERROR: OPCODE VIOLATION");
	end
end

always @(posedge clk) begin
	if (cpu_next_inst) begin
		$display("================================================================================================================================================================");
	end // ========================================
end

// wire is_

logic [7:0] x = 8'b1010;
logic [7:0] y = 8'b1001;
logic [7:0] x_xor_y = x ^ y;
logic [7:0] orr = x_xor_y | 8'h80;
logic [15:0] base = 16'hfe80;
logic [15:0] xp = base-4;
logic [15:0] yp = base+4;

initial begin
	rst_n = 1;

	{memory[ 1], memory[ 0]} = ireg(R2, GR,  0, 'h80);   // r2 = 80
	{memory[ 3], memory[ 2]} = ireg(R3, GR,  0, 'hfe);   // r3 = fe
	{memory[ 5], memory[ 4]} = imem(R0,  R, Re, 'h04);   // r0 <- [Re + 4] (y = 9)
	{memory[ 7], memory[ 6]} = imem(R1,  R, Re, 'hfc);   // r1 <- [Re - 4] (x = a)
	{memory[ 9], memory[ 8]} = ireg(B1, MR, Re, 'h04);   // b1 = Re + 4 = fe84
	{memory[11], memory[10]} = ialu(R3, R0, R1, XOR, 0); // r3 = r0 ^ r1
	{memory[13], memory[12]} = ialu(R1, R2, R3,  OR, 0); // r1 = r2 | r3
	{memory[15], memory[14]} = ialu(R0, R0, R0, XOR, 0); // r0 = 0
	{memory[19], memory[18]} = imem(R2,  W, B1, 'h00);   // r2 -> [b1 + 0]
	{memory[21], memory[20]} = ireg(Re, MR, B1, 'h00);   // re = b1

	memory[xp] = 8'b1010; // 10 a
	memory[yp] = 8'b1001; //  9 9

	// 83

	$display("I=%h x=%h y=%h", {memory[1], memory[0]}, x, y);
	while (cpu_pc < 22) begin
		#1;
	end
	$display("x=%b y=%b z=%b or=%b mx=%b my=%b", x, y, x_xor_y, orr, memory[xp], memory[yp]);
	$finish(0);
end

endmodule
