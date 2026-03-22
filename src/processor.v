
module processor (
    input         clk,      // clock
    input         rst_n,    // reset_n - low to reset
	// memory interface
	output [15:0] mem_addr,    //
	output [7:0]  mem_data_in, //
	output        mem_is_write,//
	output        mem_start,   //
	input  [7:0]  mem_data_out,//
	input         mem_busy,    //
	// debug interface

	output [3:0]  deb_flags,
	output [15:0] deb_current_instruction,
	output [2:0]  deb_state,
	output [3:0]  deb_flag_mask,
	output        deb_any_flag_matches,
	//
	output [7:0]  deb_r0,
	output [7:0]  deb_r1,
	output [7:0]  deb_r2,
	output [7:0]  deb_r3,
	//
	output [15:0] deb_re,
	output [15:0] deb_b1,
	output [15:0] deb_b2,
	output [15:0] deb_pc,
	//
	output [7:0]  deb_s1,
	output [7:0]  deb_s2,
	output [15:0] deb_m,
	output [7:0]  deb_m_lo,
	output [7:0]  deb_m_hi,
	output [7:0]  deb_w_lo,
	output [7:0]  deb_w_hi,
	//
	output [7:0] deb_alpha_lo,
	output [7:0] deb_alpha_hi,
	output [7:0] deb_beta_lo,
	output [7:0] deb_beta_hi,
	output       deb_alu_inc,
	output [2:0] deb_alu_ctl,
	// ALU output
	output [7:0] deb_alu_res_lo,
	output [7:0] deb_alu_res_hi,
	output [3:0] deb_alu_flags,
	output       deb_inst_done,
	output [15:0] deb_p,
	output  [7:0] deb_rn,
	output [15:0] deb_mn,
	output  [3:0] deb_fn
);


parameter
	WORD_WITH = 8,
	MSB = WORD_WITH-1;
localparam INSTRUCTION_WIDTH = 16;

localparam
	ADD = 3'b010,
	flag_lt    = 2'd0,
	flag_eq    = 2'd1,
	flag_gt    = 2'd2,
	flag_carry = 2'd3;

wire _unused = &{MSB[0], flag_lt, flag_eq, flag_gt, flag_carry, INSTRUCTION_WIDTH[0]};

// ============================================================
// REGISTERS (internal)
// ============================================================
reg [3:0] flags;
reg [15: 0] current_instruction;

logic [2:0] state;

reg [7:0] r0;
reg [7:0] r1;
reg [7:0] r2;
reg [7:0] r3;

wire [15:0] re; assign re[15:8] = r3; assign re[7:0] = r2;
reg [15:0] b1;
reg [15:0] b2;
reg [15:0] pc;



// ============================================================
// WIRES
// ============================================================
// Instruction decode
wire [1:0] i_mode_outer;
wire [1:0] i_mode_inner;
wire [2:0] i_alu_ctl;
wire       i_alu_carry;
wire [1:0] i_dst;
wire [1:0] i_src_1;
wire [1:0] i_src_2;
wire [7:0] i_word;
wire [3:0] i_flag_mask;
// mode selectors
wire mode_ALU;
wire mode_REG;
wire mode_MEM;
wire mode_JMP;

wire mode_M;
wire mode_W;

wire any_flag_matches = (flags & i_flag_mask) != 0;
wire alu_write_dst   = i_mode_inner[0];
wire alu_write_flags = i_mode_inner[1];

// Selectors
wire [7:0] sdst;
wire [7:0] s1;
wire [7:0] s2;
wire [15:0] m;
wire [7:0] m_lo;
wire [7:0] m_hi;
wire [7:0] w_lo;
wire [7:0] w_hi;

// ALU inputs
wire [7:0] alpha_lo;
wire [7:0] alpha_hi;
wire [7:0] beta_lo;
wire [7:0] beta_hi;
wire alu_inc;
wire [2:0] alu_ctl;
// ALU outputs
wire [7:0] alu_res_lo;
wire [7:0] alu_res_hi;
wire [3:0] alu_flags;

// MEM inputs
wire [15:0] p;
wire [7:0] mem_wdata; // is s1, which does not depend on state
wire mem_op_write;
logic [15:0] mem_op_addr;
logic mem_op_start;
// MEM outputs
wire [7:0] mem_rdata;

// operation results
wire [7:0]  rnext;
wire [15:0] mnext;
wire [3:0]  fnext;

// ============================================================
// WIRING
// ============================================================
idecoder decoder_inst (
	.instruction(current_instruction),
	.mode_outer(i_mode_outer),
	.mode_inner(i_mode_inner),
	.ctl_alu(i_alu_ctl),
	.ctl_carry(i_alu_carry),
	.dst(i_dst),
	.src_1(i_src_1),
	.src_2(i_src_2),
	.word(i_word),
	.flag_mask(i_flag_mask)
);

alu_ext alu (
	.ctl(alu_ctl),
	.increment(alu_inc),
	.a_lo(alpha_lo),
	.b_lo(beta_lo),
	.a_hi(alpha_hi),
	.b_hi(beta_hi),
	.res_lo(alu_res_lo),
	.res_hi(alu_res_hi),
	.flags(alu_flags)
);

assign mode_ALU = i_mode_outer == 2'b00;
assign mode_REG = i_mode_outer == 2'b01 & ~i_mode_inner[1];
assign mode_MEM = i_mode_outer == 2'b01 &  i_mode_inner[1];
assign mode_JMP = i_mode_outer == 2'b11;

assign mode_M = i_mode_inner[0];
assign mode_W = i_mode_inner[0];

assign sdst = select_gp_reg(i_dst);
assign s1 = select_gp_reg(i_src_1);
assign s2 = select_gp_reg(i_src_2);

assign m = select_mem_reg(mode_JMP ? i_dst : i_src_1); // will chose pc on any state but EXEC
assign m_lo = m[7:0];
assign m_hi = m[15:8];
assign w_lo = select_w_lo();
assign w_hi = w_lo[7] ? 8'hff : 8'd0;  //(w_lo[7] & state == STATE_EXEC) ? 8'hff : 8'd0;

assign alpha_lo = (state == STATE_EXEC) ? (mode_ALU | (mode_REG & ~mode_M) ? s1 : m_lo) : m_lo;
assign alpha_hi = m_hi;
assign beta_lo = (mode_ALU & state == STATE_EXEC) ? s2 : w_lo;
assign beta_hi  = w_hi;
assign alu_inc = (i_alu_carry & flags[flag_carry] & mode_ALU & (state == STATE_EXEC)) | (state == STATE_FETCH_HI);
assign alu_ctl = ((state == STATE_EXEC) & mode_ALU) ? i_alu_ctl : ADD;

assign p[7:0]  = alu_res_lo;
assign p[15:8] = alu_res_hi;
assign mem_addr = mem_op_addr;
assign mem_wdata = sdst;
assign mem_data_in = mem_wdata;
assign mem_op_write = mode_W;
assign mem_is_write = mode_MEM & mem_op_write & (state == STATE_EXEC);
assign mem_start = mem_op_start;
assign mem_rdata = mem_data_out;

assign rnext = alu_res_lo;
assign mnext[7:0] = alu_res_lo;
assign mnext[15:8] = alu_res_hi;
assign fnext = alu_flags;

assign deb_flags = flags;
assign deb_current_instruction = current_instruction;
assign deb_state = state;
assign deb_flag_mask = i_flag_mask;
assign deb_any_flag_matches = any_flag_matches;

assign deb_r0 = r0;
assign deb_r1 = r1;
assign deb_r2 = r2;
assign deb_r3 = r3;

assign deb_re = re;
assign deb_b1 = b1;
assign deb_b2 = b2;
assign deb_pc = pc;

assign deb_s1 = s1;
assign deb_s2 = s1;
assign deb_m = m;
assign deb_m_lo = m_lo;
assign deb_m_hi = m_hi;
assign deb_w_lo = w_lo;
assign deb_w_hi = w_hi;
assign deb_alpha_lo = alpha_lo;
assign deb_alpha_hi = alpha_hi;
assign deb_beta_lo = beta_lo;
assign deb_beta_hi = beta_hi;
assign deb_alu_inc = alu_inc;
assign deb_alu_ctl = alu_ctl;
assign deb_alu_res_lo = alu_res_lo;
assign deb_alu_res_hi = alu_res_hi;
assign deb_alu_flags = alu_flags;
assign deb_p = p;
assign deb_inst_done = state == STATE_WRAPUP;

assign deb_fn = fnext;
assign deb_mn = mnext;
assign deb_rn = rnext;

// ============================================================
// HELPER FUNCTIONS
// ============================================================
function [7:0] select_gp_reg(input [1:0] sel);
	case (sel)
		0: select_gp_reg = r0;
		1: select_gp_reg = r1;
		2: select_gp_reg = r2;
		3: select_gp_reg = r3;
	endcase
endfunction

function [15:0] select_mem_reg(input [1:0] sel);
	case (state)
		STATE_EXEC:
			case (sel)
				0: begin
					select_mem_reg[7:0]  = r2;
					select_mem_reg[15:8] = r3;
				end
				1: select_mem_reg = b1;
				2: select_mem_reg = b2;
				3: select_mem_reg = pc;
			endcase
		default: select_mem_reg = pc;
	endcase


endfunction

function [7:0] select_w_lo();
	case (state)
		STATE_EXEC:		select_w_lo = i_word;
		// STATE_FETCH_HI: select_w_lo = 8'd2;
		STATE_WRAPUP: select_w_lo = 8'd2;
		default:		select_w_lo = 8'd0;
	endcase
endfunction

// ============================================================
// STATE MACHINE AND ASSIGNMENTS
// ============================================================
localparam
	STATE_IDLE     = 3'd0,
	STATE_FETCH_LO = 3'd1,
	STATE_WAIT_LO  = 3'd2,
	STATE_FETCH_HI = 3'd3,
	STATE_WAIT_HI  = 3'd4,
	STATE_EXEC     = 3'd5,
	STATE_WAIT_MEM = 3'd6,
	STATE_WRAPUP   = 3'd7;
always @(posedge clk) begin
	if (!rst_n) begin
		// control logic
		flags <= '0;
		current_instruction <= '0;
		state <= STATE_IDLE;
		// memory interface
		mem_op_addr <= 0;
		mem_op_start <= 0;
		// registers
		r0 <= 0;
		r1 <= 0;
		r2 <= 0;
		r3 <= 0;
		b1 <= 0;
		b2 <= 0;
		pc <= 0;
	end else begin
	case (state)
		STATE_IDLE: begin
			state <= STATE_FETCH_LO;
		end
		STATE_FETCH_LO: begin
			mem_op_addr <= p;
			if (mem_op_start) begin
				state <= STATE_WAIT_LO;
				mem_op_start <= 0;
			end else begin
				mem_op_start <= 1;
			end
		end
		STATE_WAIT_LO: begin
			// mem_op_start <= 0;
			if (mem_busy) begin
				state <= STATE_WAIT_LO;
			end else begin
				current_instruction[7:0] <= mem_data_out;
				state <= STATE_FETCH_HI;
			end
		end
		STATE_FETCH_HI: begin
			mem_op_addr <= p;
			if (mem_op_start) begin
				state <= STATE_WAIT_HI;
				mem_op_start <= 0;
			end else begin
				mem_op_start <= 1;
			end
		end
		STATE_WAIT_HI: begin
			// mem_op_start <= 0;
			if (mem_busy) begin
				state <= STATE_WAIT_HI;
			end else begin
				current_instruction[15:8] <= mem_data_out;
				state <= STATE_EXEC;
			end
		end
		STATE_EXEC: begin
			if (mode_ALU || (mode_REG & ~mode_M)) begin
				if (~mode_ALU | alu_write_dst) begin
					case (i_dst)
						0: r0 <= rnext;
						1: r1 <= rnext;
						2: r2 <= rnext;
						3: r3 <= rnext;
					endcase
				end
				if (mode_ALU & alu_write_flags) begin
					flags <= fnext;
				end
			end else if (mode_REG & mode_M) begin
				case (i_dst)
					0: begin
						r2 <= mnext[7:0];
						r3 <= mnext[15:8];
					end
					1: b1 <= mnext;
					2: b2 <= mnext;
					3: pc <= mnext;
				endcase
			end else if (mode_JMP & any_flag_matches) begin
				pc <= mnext;
			end else if (mode_MEM) begin
				mem_op_addr <= p;
				if (mem_op_start) begin
					state <= STATE_WAIT_MEM;
					mem_op_start <= 0;
				end else begin
					mem_op_start <= 1;
				end
			end
			if (mode_MEM) begin
			end else begin
				state <= STATE_WRAPUP;
			end
		end
		STATE_WAIT_MEM: begin
			mem_op_start <= 0;
			if (!mem_busy) begin
				state <= STATE_WRAPUP;
			end
		end
		STATE_WRAPUP: begin
			state <= STATE_FETCH_LO;
			if (!mode_JMP | ~any_flag_matches) begin
				pc <= mnext;
			end
			if (mode_MEM & ~mode_W) begin
				case (i_dst)
					0: r0 <= mem_rdata;
					1: r1 <= mem_rdata;
					2: r2 <= mem_rdata;
					3: r3 <= mem_rdata;
				endcase
			end
		end
	endcase
	end
end

endmodule
